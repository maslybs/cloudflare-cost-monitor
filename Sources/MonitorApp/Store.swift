import AppKit
import Foundation
import MonitorCore
import SwiftUI
import UserNotifications

@MainActor final class Store: ObservableObject {
  @Published var language =
    AppLanguage(rawValue: UserDefaults.standard.string(forKey: "interfaceLanguage") ?? "")
    ?? .english
  {
    didSet { defaults.set(language.rawValue, forKey: "interfaceLanguage") }
  }
  func tr(_ key: String, _ arguments: String...) -> String { tr(key, arguments: arguments) }
  func tr(_ key: String, arguments: [String]) -> String {
    Localization.text(key, language: language, arguments: arguments)
  }
  func errorText(_ error: Error) -> String {
    (error as? APIError)?.localized(language: language) ?? error.localizedDescription
  }
  @Published var prefs: Preferences
  @Published var history = ActivityHistory()
  @Published var workers: Usage?
  @Published var gateway: Usage?
  @Published var workerFailure: Error?
  var workerError: String? { workerFailure.map(errorText) }
  @Published var gatewayFailure: Error?
  var gatewayError: String? { gatewayFailure.map(errorText) }
  @Published var busy = false
  @Published var connected = false
  @Published var events: [AlertEvent] = []
  @Published var tab = "Overview"
  @Published var notificationStatus = "Not requested"
  var onAlert: (() -> Void)?
  private var timer: Timer?, task: Task<Void, Never>?, wake: NSObjectProtocol?
  private var generation = UUID(), delivered = Set<String>()
  private let defaults = UserDefaults.standard
  private var token: String?
  private struct Saved: Codable {
    var workers: Usage?, gateway: Usage?
    var history: ActivityHistory?
  }
  init() {
    prefs =
      defaults.data(forKey: "preferences").flatMap {
        try? JSONDecoder().decode(Preferences.self, from: $0)
      } ?? Preferences()
    token = prefs.valid ? Keychain.read(prefs.account) : nil
    connected = token != nil
    delivered = Set(defaults.stringArray(forKey: "alerts." + prefs.account) ?? [])
    restore()
    if !connected { tab = "Settings" }
    schedule()
    wake = NSWorkspace.shared.notificationCenter.addObserver(
      forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
    ) { [weak self] _ in Task { @MainActor in self?.refresh() } }
  }
  private var file: URL? {
    guard prefs.valid else { return nil }
    return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
      .appendingPathComponent("CloudflareCostMonitor", isDirectory: true).appendingPathComponent(
        prefs.account + ".json")
  }
  private func restore() {
    guard let file = file else { return }
    // Import the previous product-name directory once; do not discard history.
    if !FileManager.default.fileExists(atPath: file.path) {
      let legacy = file.deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("OneAICostMonitor", isDirectory: true)
        .appendingPathComponent(file.lastPathComponent)
      if FileManager.default.fileExists(atPath: legacy.path) {
        try? FileManager.default.createDirectory(
          at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? FileManager.default.copyItem(at: legacy, to: file)
      }
    }
    guard let d = try? Data(contentsOf: file),
      let s = try? JSONDecoder().decode(Saved.self, from: d)
    else { return }
    workers = s.workers
    gateway = s.gateway
    history = s.history ?? ActivityHistory()
    if let workers = workers { history.ingest(workers) }
    if let gateway = gateway { history.ingest(gateway) }
  }
  private func persist() {
    guard let file = file,
      let d = try? JSONEncoder().encode(Saved(workers: workers, gateway: gateway, history: history))
    else { return }
    try? FileManager.default.createDirectory(
      at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
    try? d.write(to: file, options: .atomic)
  }
  func apply(_ p: Preferences, _ newToken: String) throws {
    guard p.valid else { throw APIError.invalid }
    let accountChanged = p.account != prefs.account
    let changed = accountChanged || p.projectKey != prefs.projectKey
    let value = newToken.trimmingCharacters(in: .whitespacesAndNewlines)
    if !value.isEmpty { try Keychain.save(value, p.account) }
    guard let t = Keychain.read(p.account) else { throw APIError.invalid }
    generation = UUID()
    task?.cancel()
    task = nil
    busy = false
    prefs = p
    token = t
    connected = true
    defaults.set(try JSONEncoder().encode(p), forKey: "preferences")
    if changed {
      workers = nil
      gateway = nil
      workerFailure = nil
      gatewayFailure = nil
      events = []
      delivered = Set(defaults.stringArray(forKey: "alerts." + p.account) ?? [])
      if accountChanged {
        history = ActivityHistory()
        restore()
      }
    }
    schedule()
    refresh()
  }
  func disconnect() {
    generation = UUID()
    task?.cancel()
    task = nil
    busy = false
    Keychain.delete(prefs.account)
    token = nil
    history = ActivityHistory()
    connected = false
    workers = nil
    gateway = nil
    workerFailure = nil
    gatewayFailure = nil
    events = []
    if let file = file {
      try? FileManager.default.removeItem(at: file)
      let legacy = file.deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("OneAICostMonitor", isDirectory: true)
        .appendingPathComponent(file.lastPathComponent)
      try? FileManager.default.removeItem(at: legacy)
    }
    tab = "Settings"
  }
  private func schedule() {
    timer?.invalidate()
    let seconds = Double(max(1, prefs.interval)) * 60
    let t = Timer(timeInterval: seconds, repeats: true) { [weak self] _ in
      Task { @MainActor in self?.refresh() }
    }
    t.tolerance = min(30, seconds * 0.1)
    RunLoop.main.add(t, forMode: .common)
    timer = t
  }
  func refresh() {
    guard !busy, prefs.valid, let token = token else { return }
    busy = true
    let version = generation
    let p = prefs
    let now = Date()
    task = Task { [weak self] in
      async let w = Self.load(.workers, p, token, now)
      async let g = Self.load(.gateway, p, token, now)
      let (wr, gr) = await (w, g)
      guard let self = self, self.generation == version, !Task.isCancelled else { return }
      let previousWorkers = self.workers
      let previousGateway = self.gateway
      switch wr {
      case .success(let u):
        self.history.ingest(u)
        self.workers = u
        self.workerFailure = nil
      case .failure(let e): self.workerFailure = e
      }
      switch gr {
      case .success(let u):
        self.history.ingest(u)
        self.gateway = u
        self.gatewayFailure = nil
      case .failure(let e): self.gatewayFailure = e
      }
      self.busy = false
      self.persist()
      self.evaluate(previousWorkers: previousWorkers, previousGateway: previousGateway)
      self.task = nil
    }
  }
  nonisolated private static func load(_ s: Source, _ p: Preferences, _ token: String, _ now: Date)
    async -> Result<Usage, Error>
  {
    do {
      return .success(
        try await Cloudflare(s).fetch(
          account: p.account, token: token, projectKey: p.projectKey, now: now))
    } catch { return .failure(error) }
  }
  func requestNotifications() {
    Task {
      do {
        let ok = try await UNUserNotificationCenter.current().requestAuthorization(options: [
          .alert, .sound,
        ])
        notificationStatus = ok ? "Enabled" : "Denied — use System Settings"
      } catch { notificationStatus = error.localizedDescription }
    }
  }
  private func evaluate(previousWorkers: Usage?, previousGateway: Usage?) {
    events = AlertEngine.evaluate(
      workers: workerError == nil ? workers : nil, gateway: gatewayError == nil ? gateway : nil,
      p: prefs)
    let bursts = [
      AlertEngine.burst(
        previous: previousWorkers, current: workerError == nil ? workers : nil, p: prefs),
      AlertEngine.burst(
        previous: previousGateway, current: gatewayError == nil ? gateway : nil, p: prefs),
    ].compactMap { $0 }
    events += bursts
    let fresh = events.filter { !delivered.contains($0.id) }
    guard !fresh.isEmpty else { return }
    for a in fresh {
      delivered.insert(a.id)
      notify(a)
    }
    if delivered.count > 120 {
      delivered = Set(delivered.sorted { $0.suffix(10) < $1.suffix(10) }.suffix(100))
    }
    defaults.set(Array(delivered), forKey: "alerts." + prefs.account)
    if prefs.autoOpen { onAlert?() }
  }
  private func notify(_ a: AlertEvent) {
    let c = UNMutableNotificationContent()
    c.title = tr(a.title)
    c.body = tr(a.message, arguments: a.arguments)
    c.sound = .default
    UNUserNotificationCenter.current().add(
      UNNotificationRequest(identifier: a.id, content: c, trigger: nil)
    ) { _ in }
  }
  func testNotification() {
    notify(
      .init(
        id: UUID().uuidString, title: "Cloudflare Cost Monitor",
        message: "Test notification — no actual anomaly."))
  }
}
