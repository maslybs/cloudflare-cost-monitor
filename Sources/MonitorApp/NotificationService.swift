import Foundation
import OSLog
import UserNotifications

/// Owns the notification permission and delivery boundary. No preferences or credentials.
@MainActor struct NotificationService {
  private let center = UNUserNotificationCenter.current()
  private let log = Logger(subsystem: "org.oneai.costmonitor", category: "notifications")

  func status() async -> String {
    let s = await center.notificationSettings()
    switch s.authorizationStatus {
    case .notDetermined: return "Not requested"
    case .denied: return "Denied — use System Settings"
    default:
      if s.alertSetting != .enabled {
        return s.notificationCenterSetting == .enabled
          ? "Notification Center only — banners disabled"
          : "Denied — use System Settings"
      }
      return "Enabled"
    }
  }

  func authorizeIfNeeded() async throws {
    let s = await center.notificationSettings()
    if s.authorizationStatus == .notDetermined {
      _ = try await center.requestAuthorization(options: [.alert, .sound])
    }
  }

  func send(id: String, title: String, body: String) async throws -> Bool {
    let s = await center.notificationSettings()
    guard s.authorizationStatus != .notDetermined, s.authorizationStatus != .denied,
      s.alertSetting == .enabled || s.notificationCenterSetting == .enabled
    else { return false }
    let c = UNMutableNotificationContent()
    c.title = title
    c.body = body
    c.sound = .default
    try await center.add(UNNotificationRequest(identifier: id, content: c, trigger: nil))
    return true
  }

  func test(title: String, body: String) async throws -> String {
    try await authorizeIfNeeded()
    let id = "test-" + UUID().uuidString
    guard try await send(id: id, title: title, body: body) else {
      log.notice("Test notification blocked by system settings")
      return "Notifications are blocked. Check System Settings."
    }
    // Acceptance by the API is not proof that a banner was displayed.
    try await Task.sleep(nanoseconds: 1_200_000_000)
    let listed = await center.deliveredNotifications().contains { $0.request.identifier == id }
    log.notice(
      "Test notification accepted; present in Notification Center: \(listed, privacy: .public)")
    return listed
      ? "Test notification received by Notification Center."
      : "Test sent. If no banner appeared, check Focus and notification settings."
  }
}
