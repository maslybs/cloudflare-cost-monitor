import Foundation

/// Last reported daily totals. Snapshots replace, never accumulate, the same UTC day.
public struct ActivityHistory: Codable, Sendable {
  public private(set) var workers: [String: Metric] = [:]
  public private(set) var gateway: [String: Metric] = [:]
  public init() {}
  public mutating func ingest(_ usage: Usage) {
    guard !usage.truncated else { return }
    let today = UTC.day(usage.fetchedAt)
    let first = UTC.day(UTC.calendar.date(byAdding: .day, value: -364, to: usage.fetchedAt)!)
    let grouped = Dictionary(
      grouping: usage.daily.filter { $0.day >= first && $0.day <= today && $0.day.count == 10 },
      by: \.day)
    for (day, rows) in grouped {
      let total = rows.reduce(Metric()) { $0 + $1.metric }
      if usage.source == .workers { workers[day] = total } else { gateway[day] = total }
    }
    workers = workers.filter { $0.key >= first }
    gateway = gateway.filter { $0.key >= first }
  }
  public func days(from start: Date, through end: Date) -> [ActivityDay] {
    var cursor = UTC.calendar.startOfDay(for: start)
    let last = UTC.calendar.startOfDay(for: end)
    var result: [ActivityDay] = []
    while cursor <= last && result.count < 366 {
      let key = UTC.day(cursor)
      result.append(ActivityDay(day: key, workers: workers[key], gateway: gateway[key]))
      guard let next = UTC.calendar.date(byAdding: .day, value: 1, to: cursor) else { break }
      cursor = next
    }
    return result
  }
}

public struct ActivityDay: Identifiable, Sendable {
  public var id: String { day }
  public let day: String
  public let workers: Metric?
  public let gateway: Metric?
  public var reported: Bool { workers != nil || gateway != nil }
  public func overage(quota: Double) -> Double? {
    workers.map { max(0, $0.neurons - quota) * 0.000011 }
  }
}
