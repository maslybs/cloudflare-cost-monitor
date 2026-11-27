import XCTest

@testable import MonitorCore

final class MonitorTests: XCTestCase {
  let now = ISO8601DateFormatter().date(from: "2026-11-27T18:00:00Z")!
  func testQueryAndUTC() throws {
    let q = try Cloudflare.query(
      .workers, account: String(repeating: "a", count: 32), projectKey: "project", now: now)
    XCTAssertTrue(q.contains("2026-11-01"))
    XCTAssertTrue(q.contains("2026-11-27"))
    XCTAssertTrue(q.contains("totalNeurons"))
    XCTAssertThrowsError(
      try Cloudflare.query(.gateway, account: "bad", projectKey: "project", now: now))
  }
  func testWorkersDecode() throws {
    let json =
      #"{"data":{"viewer":{"accounts":[{"daily":[{"count":5,"dimensions":{"date":"2026-11-27"},"sum":{"totalNeurons":11000,"totalInputTokens":200,"totalOutputTokens":100}}],"models":[]}]}}}"#
    let u = try Cloudflare.decode(Data(json.utf8), source: .workers, now: now)
    XCTAssertEqual(u.today(now).neurons, 11000)
    XCTAssertEqual(u.overage(10000), 0.011, accuracy: 0.00001)
    XCTAssertEqual(
      AlertEngine.evaluate(workers: u, gateway: nil, p: Preferences(), now: now).first?.id,
      "quota-full-2026-11-27")
  }
  func testGateway() throws {
    let json =
      #"{"data":{"viewer":{"accounts":[{"daily":[{"count":50,"dimensions":{"date":"2026-11-27"},"sum":{"cost":1.25,"tokensIn":50,"tokensOut":10,"cachedRequests":5,"erroredRequests":15}}],"models":[],"projects":[]}]}}}"#
    let u = try Cloudflare.decode(Data(json.utf8), source: .gateway, now: now)
    XCTAssertEqual(u.month.cost, 1.25)
    let a = AlertEngine.evaluate(workers: nil, gateway: u, p: Preferences(), now: now)
    XCTAssertEqual(Set(a.map(\.id)), Set(["gateway-day-2026-11-27", "errors-2026-11-27"]))
  }
  func testMissingNotZero() {
    for json in [
      #"{"errors":[{"message":"access denied"}]}"#, #"{"data":{"viewer":{"accounts":[]}}}"#,
    ] { XCTAssertThrowsError(try Cloudflare.decode(Data(json.utf8), source: .workers, now: now)) }
  }
  func testStale() {
    let u = Usage(
      source: .workers, fetchedAt: now.addingTimeInterval(-3600),
      daily: [Row(day: UTC.day(now), metric: Metric(neurons: 20000))])
    XCTAssertTrue(
      AlertEngine.evaluate(workers: u, gateway: nil, p: Preferences(), now: now).isEmpty)
  }
  func testSpike() {
    let rows =
      (24...26).map { Row(day: "2026-11-\($0)", metric: Metric(neurons: 100)) } + [
        Row(day: "2026-11-27", metric: Metric(neurons: 2000))
      ]
    let u = Usage(source: .workers, fetchedAt: now, daily: rows)
    XCTAssertTrue(
      AlertEngine.evaluate(workers: u, gateway: nil, p: Preferences(), now: now).contains {
        $0.id.hasPrefix("neuron-spike")
      })
  }
  func testEmpty() throws {
    let j = #"{"data":{"viewer":{"accounts":[{"daily":[],"models":[],"projects":[]}]}}}"#
    let u = try Cloudflare.decode(Data(j.utf8), source: .gateway, now: now)
    XCTAssertEqual(u.today(now).requests, 0)
  }
  func testQuotaByDay() {
    let u = Usage(
      source: .workers, fetchedAt: now,
      daily: [
        Row(day: "2026-11-26", metric: Metric(neurons: 8000)),
        Row(day: "2026-11-27", metric: Metric(neurons: 12000)),
      ])
    XCTAssertEqual(u.overage(10000), 0.022, accuracy: 0.00001)
  }
  func testBurst() {
    let a = Usage(
      source: .workers, fetchedAt: now.addingTimeInterval(-300),
      daily: [Row(day: UTC.day(now), metric: Metric(neurons: 500))])
    let b = Usage(
      source: .workers, fetchedAt: now,
      daily: [Row(day: UTC.day(now), metric: Metric(neurons: 3000))])
    XCTAssertNotNil(AlertEngine.burst(previous: a, current: b, p: Preferences()))
    var p = Preferences()
    p.neuronBurst = 0
    XCTAssertNil(AlertEngine.burst(previous: a, current: b, p: p))
    let stale = Usage(source: .workers, fetchedAt: now.addingTimeInterval(-3600), daily: a.daily)
    XCTAssertNil(AlertEngine.burst(previous: stale, current: b, p: Preferences()))
  }
}
