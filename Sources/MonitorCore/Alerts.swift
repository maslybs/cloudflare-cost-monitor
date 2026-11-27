import Foundation

public struct AlertEvent: Identifiable, Sendable {
  public var id: String, title: String, message: String
  public var arguments: [String]
  public init(id: String, title: String, message: String, arguments: [String] = []) {
    self.id = id
    self.title = title
    self.message = message
    self.arguments = arguments
  }
}
public enum AlertEngine {
  public static func evaluate(workers: Usage?, gateway: Usage?, p: Preferences, now: Date = Date())
    -> [AlertEvent]
  {
    guard p.alerts else { return [] }
    let day = UTC.day(now)
    let month = String(day.prefix(7))
    var out: [AlertEvent] = []
    func add(
      _ id: String, _ title: String, _ message: String, _ period: String, arguments: [String] = []
    ) {
      out.append(.init(id: id + "-" + period, title: title, message: message, arguments: arguments))
    }
    func fresh(_ u: Usage?) -> Usage? {
      guard let u = u, !u.truncated, UTC.day(u.fetchedAt) == day,
        now.timeIntervalSince(u.fetchedAt) < Double(max(10, p.interval * 3)) * 60
      else { return nil }
      return u
    }
    if let w = fresh(workers) {
      let t = w.today(now).neurons
      if t >= p.quota {
        add(
          "quota-full", "Workers AI quota exceeded", "{0} / {1} Neurons", day,
          arguments: [String(Int(t)), String(Int(p.quota))])
      } else if t >= p.quota * p.quotaWarning / 100 {
        add(
          "quota-warn", "Workers AI quota warning", "{0} / {1} Neurons", day,
          arguments: [String(Int(t)), String(Int(p.quota))])
      }
      if p.workersBudget > 0, w.overage(p.quota) >= p.workersBudget {
        add(
          "workers-month", "Workers AI budget", "Estimated overage reached monthly threshold.",
          month)
      }
      let prior = w.daily.filter { $0.day < day }.map { $0.metric.neurons }
      if prior.count >= 3, t >= p.minNeurons, t >= median(prior) * p.spikeMultiplier {
        add(
          "neuron-spike", "Unusual Workers AI usage", "Daily usage exceeded historical multiplier.",
          day)
      }
    }
    if let g = fresh(gateway) {
      let t = g.today(now)
      if p.dailyBudget > 0, t.cost >= p.dailyBudget {
        add("gateway-day", "Gateway daily budget", "Estimated cost reached daily threshold.", day)
      }
      if p.monthlyBudget > 0, g.month.cost >= p.monthlyBudget {
        add(
          "gateway-month", "Gateway monthly budget", "Estimated cost reached monthly threshold.",
          month)
      }
      let prior = g.daily.filter { $0.day < day }.map { $0.metric.cost }
      if prior.count >= 3, t.cost >= p.minCost, t.cost >= median(prior) * p.spikeMultiplier {
        add(
          "gateway-spike", "Unusual Gateway spend", "Daily cost exceeded historical multiplier.",
          day)
      }
      if t.requests >= p.minRequests, t.requests > 0, t.errors / t.requests * 100 >= p.errorRate {
        add(
          "errors", "Gateway error rate",
          "{0}% of today's requests failed.", day,
          arguments: [String(Int(t.errors / t.requests * 100))])
      }
    }
    return out
  }
  // Detect a sudden increase between successful observations, without crossing UTC reset.
  public static func burst(previous: Usage?, current: Usage?, p: Preferences) -> AlertEvent? {
    guard p.alerts, let old = previous, let new = current, old.source == new.source,
      !old.truncated, !new.truncated, UTC.day(old.fetchedAt) == UTC.day(new.fetchedAt)
    else { return nil }
    let elapsed = new.fetchedAt.timeIntervalSince(old.fetchedAt)
    guard elapsed >= 30, elapsed <= Double(p.interval * 3 * 60) else { return nil }
    let a = old.today(old.fetchedAt)
    let b = new.today(new.fetchedAt)
    let day = UTC.day(new.fetchedAt)
    if new.source == .workers {
      let limit = p.neuronBurst ?? 2000
      let delta = b.neurons - a.neurons
      if limit > 0, delta >= limit {
        return .init(
          id: "neuron-burst-" + day, title: "Sudden Workers AI usage",
          message: "Reported neurons increased by {0} since last refresh.",
          arguments: [String(Int(delta))])
      }
    } else {
      let limit = p.gatewayBurst ?? 0.25
      let delta = b.cost - a.cost
      if limit > 0, delta >= limit {
        return .init(
          id: "gateway-burst-" + day, title: "Sudden AI Gateway spend",
          message: "Reported cost increased by {0} since last refresh.",
          arguments: ["$" + String(format: "%.3f", delta)])
      }
    }
    return nil
  }
  public static func median(_ v: [Double]) -> Double {
    let a = v.sorted()
    guard !a.isEmpty else { return 0 }
    let i = a.count / 2
    return a.count % 2 == 0 ? (a[i - 1] + a[i]) / 2 : a[i]
  }
}
