import AppKit
import Combine
import MonitorCore
import SwiftUI
import UserNotifications

@MainActor final class Delegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
  var item: NSStatusItem!, popover = NSPopover(), store: Store!
  var observer: AnyCancellable?
  func applicationDidFinishLaunching(_ n: Notification) {
    NSApp.setActivationPolicy(.accessory)
    store = Store()
    store.initializeLaunchAtLogin()
    item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    item.button?.target = self
    item.button?.action = #selector(toggle)
    popover.behavior = .transient
    popover.contentSize = NSSize(width: 450, height: 630)
    popover.contentViewController = NSHostingController(rootView: Dashboard(store: store))
    store.onAlert = { [weak self] in self?.show() }
    observer = store.objectWillChange.sink { [weak self] _ in
      DispatchQueue.main.async { self?.update() }
    }
    UNUserNotificationCenter.current().delegate = self
    update()
    store.refresh()
    if CommandLine.arguments.contains("--test-notification") { store.testNotification() }
    if !store.connected {
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in self?.show() }
    }
  }
  func update() {
    guard let b = item.button else { return }
    let warning = !store.events.isEmpty
    let error = store.workerError != nil || store.gatewayError != nil
    b.image =
      NSImage(
        systemSymbolName: warning
          ? "exclamationmark.triangle.fill"
          : error ? "exclamationmark.circle" : "gauge.with.dots.needle.67percent",
        accessibilityDescription: "Cloudflare Cost Monitor")
      ?? NSImage(systemSymbolName: "gauge", accessibilityDescription: "Cloudflare Cost Monitor")
    b.image?.isTemplate = true
    if let w = store.workers, UTC.day(w.fetchedAt) == UTC.day(Date()), store.workerError == nil,
      Date().timeIntervalSince(w.fetchedAt) < Double(max(10, store.prefs.interval * 3)) * 60
    {
      b.title = " \(Int(min(999,w.today().neurons/max(1,store.prefs.quota)*100)))%"
    } else {
      b.title = store.busy ? " …" : ""
    }
    b.toolTip = warning ? store.tr("AI usage alert") : "Cloudflare Cost Monitor"
  }
  @objc func toggle() { if popover.isShown { popover.performClose(nil) } else { show() } }
  func show() {
    guard let b = item.button, !popover.isShown else { return }
    store.refreshNotificationStatus()
    store.refreshLaunchStatus()
    popover.show(relativeTo: b.bounds, of: b, preferredEdge: .minY)
  }
  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
    withCompletionHandler handler: @escaping (UNNotificationPresentationOptions) -> Void
  ) { handler([.banner, .list, .sound]) }
  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
    withCompletionHandler handler: @escaping () -> Void
  ) {
    Task { @MainActor in
      self.show()
      handler()
    }
  }
}
MainActor.assumeIsolated {
  let app = NSApplication.shared
  let delegate = Delegate()
  app.delegate = delegate
  app.run()
}
