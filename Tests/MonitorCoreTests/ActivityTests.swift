import XCTest

@testable import MonitorCore

final class ActivityTests: XCTestCase {
  func date(_ s: String) -> Date { ISO8601DateFormatter().date(from: s)! }
  func testRefreshReplacesRatherThanAddsAndRetainsPreviousMonth() throws {
    var h = ActivityHistory()
    let nov = date("2026-11-27T18:00:00Z")
    h.ingest(
      Usage(
        source: .workers, fetchedAt: nov,
        daily: [Row(day: "2026-11-27", metric: Metric(neurons: 17047))]))
    h.ingest(
      Usage(
        source: .workers, fetchedAt: nov,
        daily: [Row(day: "2026-11-27", metric: Metric(neurons: 17500))]))
    let dec = date("2026-12-01T01:00:00Z")
    h.ingest(
      Usage(
        source: .workers, fetchedAt: dec,
        daily: [Row(day: "2026-12-01", metric: Metric(neurons: 200))]))
    XCTAssertEqual(h.workers["2026-11-27"]?.neurons, 17500)
    XCTAssertEqual(h.workers["2026-12-01"]?.neurons, 200)
    let restored = try JSONDecoder().decode(ActivityHistory.self, from: JSONEncoder().encode(h))
    XCTAssertEqual(restored.workers, h.workers)
    let rows = restored.days(from: nov, through: dec)
    XCTAssertEqual(rows.count, 5)
    XCTAssertNil(rows[1].workers)
    XCTAssertEqual(rows[0].overage(quota: 10000)!, 0.0825, accuracy: 0.000001)
  }
  func testSourcesIndependentAndMissingNotZero() {
    var h = ActivityHistory()
    let now = date("2026-11-27T18:00:00Z")
    h.ingest(
      Usage(
        source: .gateway, fetchedAt: now, daily: [Row(day: "2026-11-27", metric: Metric(cost: 0.2))]
      ))
    h.ingest(Usage(source: .workers, fetchedAt: now, daily: [], truncated: true))
    let row = h.days(from: now, through: now)[0]
    XCTAssertNil(row.workers)
    XCTAssertNil(row.overage(quota: 10000))
    XCTAssertEqual(row.gateway?.cost, 0.2)
  }
  func testRetention() {
    var h = ActivityHistory()
    let old = date("2025-11-26T12:00:00Z")
    h.ingest(
      Usage(
        source: .workers, fetchedAt: old,
        daily: [Row(day: "2025-11-26", metric: Metric(neurons: 100))]))
    h.ingest(Usage(source: .gateway, fetchedAt: date("2026-11-27T12:00:00Z"), daily: []))
    XCTAssertTrue(h.workers.isEmpty)
  }
}
