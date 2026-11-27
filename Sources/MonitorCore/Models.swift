import Foundation

public enum UTC {
  public static var calendar: Calendar {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(secondsFromGMT: 0)!
    return c
  }
  public static func day(_ d: Date) -> String {
    let f = DateFormatter()
    f.calendar = calendar
    f.timeZone = calendar.timeZone
    f.locale = Locale(identifier: "en_US_POSIX")
    f.dateFormat = "yyyy-MM-dd"
    return f.string(from: d)
  }
  public static func month(_ d: Date) -> Date { calendar.dateInterval(of: .month, for: d)!.start }
  public static func iso(_ d: Date) -> String { ISO8601DateFormatter().string(from: d) }
}
public struct Metric: Codable, Equatable, Sendable {
  public var neurons: Double = 0, cost: Double = 0, requests: Double = 0, input: Double = 0,
    output: Double = 0, cached: Double = 0, errors: Double = 0
  public init(
    neurons: Double = 0, cost: Double = 0, requests: Double = 0, input: Double = 0,
    output: Double = 0, cached: Double = 0, errors: Double = 0
  ) {
    self.neurons = neurons
    self.cost = cost
    self.requests = requests
    self.input = input
    self.output = output
    self.cached = cached
    self.errors = errors
  }
  public static func + (a: Self, b: Self) -> Self {
    .init(
      neurons: a.neurons + b.neurons, cost: a.cost + b.cost, requests: a.requests + b.requests,
      input: a.input + b.input, output: a.output + b.output, cached: a.cached + b.cached,
      errors: a.errors + b.errors)
  }
}
public struct Row: Codable, Identifiable, Sendable {
  public var id: String { [day, model, provider, gateway, project].joined(separator: "|") }
  public var day: String, model: String, provider: String, gateway: String, project: String
  public var metric: Metric
  public init(
    day: String = "", model: String = "", provider: String = "", gateway: String = "",
    project: String = "", metric: Metric
  ) {
    self.day = day
    self.model = model
    self.provider = provider
    self.gateway = gateway
    self.project = project
    self.metric = metric
  }
}
public enum Source: String, Codable, Sendable { case workers, gateway }
public struct Usage: Codable, Sendable {
  public var source: Source, fetchedAt: Date, daily: [Row], models: [Row], projects: [Row],
    truncated: Bool
  public init(
    source: Source, fetchedAt: Date, daily: [Row], models: [Row] = [], projects: [Row] = [],
    truncated: Bool = false
  ) {
    self.source = source
    self.fetchedAt = fetchedAt
    self.daily = daily
    self.models = models
    self.projects = projects
    self.truncated = truncated
  }
  public func today(_ now: Date = Date()) -> Metric {
    daily.filter { $0.day == UTC.day(now) }.reduce(Metric()) { $0 + $1.metric }
  }
  public var month: Metric { daily.reduce(Metric()) { $0 + $1.metric } }
  public func overage(_ quota: Double) -> Double {
    daily.reduce(0) { $0 + max(0, $1.metric.neurons - quota) * 0.000011 }
  }
  public func forecast(_ now: Date = Date(), quota: Double) -> Double {
    let days = Double(UTC.calendar.range(of: .day, in: .month, for: now)?.count ?? 30)
    return (source == .workers ? overage(quota) : month.cost)
      / max(1, now.timeIntervalSince(UTC.month(now)) / 86400) * days
  }
}
public struct Preferences: Codable, Sendable {
  public var account = "", projectKey = "project", interval = 5
  public var quota: Double = 10000, quotaWarning: Double = 80, dailyBudget: Double = 1,
    monthlyBudget: Double = 10, workersBudget: Double = 5, spikeMultiplier: Double = 3,
    minNeurons: Double = 1000, minCost: Double = 0.1, errorRate: Double = 20,
    minRequests: Double = 20
  public var neuronBurst: Double? = 2000, gatewayBurst: Double? = 0.25
  public var alerts = true, autoOpen = false
  public init() {}
  public var valid: Bool {
    account.range(of: "^[a-fA-F0-9]{32}$", options: .regularExpression) != nil
      && projectKey.range(of: "^[a-zA-Z0-9_.$:/-]{1,128}$", options: .regularExpression) != nil
  }
}
public protocol UsageProvider: Sendable {
  func fetch(account: String, token: String, projectKey: String, now: Date) async throws -> Usage
}
