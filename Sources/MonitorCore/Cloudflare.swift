import Foundation

#if canImport(FoundationNetworking)
  import FoundationNetworking
#endif

public enum APIError: LocalizedError {
  case invalid
  case http(Int)
  case graph(String)
  case missing
  public func localized(language: AppLanguage) -> String {
    switch self {
    case .invalid:
      return Localization.text("Invalid account ID, metadata key or token.", language: language)
    case .http(let n):
      return Localization.text(
        "Cloudflare HTTP {0}. Check token permissions or rate limits.", language: language,
        arguments: [String(n)])
    case .graph(let s): return "Cloudflare: " + s
    case .missing:
      return Localization.text("Requested analytics data unavailable.", language: language)
    }
  }
  public var errorDescription: String? {
    switch self {
    case .invalid: return "Invalid account ID, metadata key or token."
    case .http(let n): return "Cloudflare HTTP \(n). Check token permissions or rate limits."
    case .graph(let s): return "Cloudflare: " + s
    case .missing: return "Requested analytics data unavailable."
    }
  }
}
public struct Cloudflare: UsageProvider {
  public let source: Source
  public init(_ source: Source) { self.source = source }
  public static func query(_ source: Source, account: String, projectKey: String, now: Date) throws
    -> String
  {
    var p = Preferences()
    p.account = account
    p.projectKey = projectKey
    guard p.valid else { throw APIError.invalid }
    let day = UTC.day(now)
    let start = UTC.day(UTC.month(now))
    let prefix = "query { viewer { accounts(filter: {accountTag: \"\(account)\"}) {"
    if source == .workers {
      let f = "count sum { totalNeurons totalInputTokens totalOutputTokens }"
      return prefix + """
        daily: aiInferenceAdaptiveGroups(limit:32,filter:{date_geq:"\(start)",date_leq:"\(day)"}) { dimensions { date } \(f) }
        models: aiInferenceAdaptiveGroups(limit:1000,filter:{date:"\(day)"}) { dimensions { modelId } \(f) }
        } } }
        """
    }
    let f = "count sum { cost tokensIn tokensOut cachedRequests erroredRequests }"
    let from = UTC.iso(UTC.month(now))
    let to = UTC.iso(now)
    let today = UTC.iso(UTC.calendar.startOfDay(for: now))
    return prefix + """
      daily: aiGatewayRequestsAdaptiveGroups(limit:32,filter:{datetime_geq:"\(from)",datetime_leq:"\(to)"}) { dimensions { date } \(f) }
      models: aiGatewayRequestsAdaptiveGroups(limit:1000,filter:{datetime_geq:"\(today)",datetime_leq:"\(to)"}) { dimensions { model provider gateway } \(f) }
      projects: aiGatewayRequestsAdaptiveGroups(limit:1000,filter:{datetime_geq:"\(today)",datetime_leq:"\(to)"}) { dimensions { project: metadataValue(key:"\(projectKey)") } \(f) }
      } } }
      """
  }
  public func fetch(account: String, token: String, projectKey: String, now: Date) async throws
    -> Usage
  {
    guard !token.isEmpty else { throw APIError.invalid }
    var r = URLRequest(
      url: URL(string: "https://api.cloudflare.com/client/v4/graphql")!,
      cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 25)
    r.httpMethod = "POST"
    r.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
    r.setValue("application/json", forHTTPHeaderField: "Content-Type")
    r.httpBody = try JSONSerialization.data(withJSONObject: [
      "query": Self.query(source, account: account, projectKey: projectKey, now: now)
    ])
    let (data, response) = try await URLSession.shared.data(for: r)
    guard let h = response as? HTTPURLResponse else { throw APIError.missing }
    guard (200..<300).contains(h.statusCode) else { throw APIError.http(h.statusCode) }
    return try Self.decode(data, source: source, now: now)
  }
  public static func decode(_ data: Data, source: Source, now: Date) throws -> Usage {
    guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
      throw APIError.missing
    }
    if let errors = root["errors"] as? [[String: Any]], !errors.isEmpty {
      throw APIError.graph(errors.compactMap { $0["message"] as? String }.joined(separator: "; "))
    }
    guard let payload = root["data"] as? [String: Any],
      let viewer = payload["viewer"] as? [String: Any],
      let accounts = viewer["accounts"] as? [[String: Any]], let a = accounts.first,
      let daily = a["daily"] as? [[String: Any]], let models = a["models"] as? [[String: Any]]
    else { throw APIError.missing }
    let projects = a["projects"] as? [[String: Any]] ?? []
    if source == .gateway && a["projects"] == nil { throw APIError.missing }
    func n(_ x: Any?) -> Double {
      let v = (x as? NSNumber)?.doubleValue ?? Double(x as? String ?? "") ?? 0
      return v.isFinite ? max(0, v) : 0
    }
    func rows(_ values: [[String: Any]]) throws -> [Row] {
      try values.map { r in
        guard let s = r["sum"] as? [String: Any], let d = r["dimensions"] as? [String: Any],
          s[source == .workers ? "totalNeurons" : "cost"] != nil
        else { throw APIError.missing }
        return Row(
          day: d["date"] as? String ?? "",
          model: d["modelId"] as? String ?? d["model"] as? String ?? "",
          provider: d["provider"] as? String ?? "", gateway: d["gateway"] as? String ?? "",
          project: d["project"] as? String ?? "",
          metric: Metric(
            neurons: n(s["totalNeurons"]), cost: n(s["cost"]), requests: n(r["count"]),
            input: n(s["totalInputTokens"] ?? s["tokensIn"]),
            output: n(s["totalOutputTokens"] ?? s["tokensOut"]), cached: n(s["cachedRequests"]),
            errors: n(s["erroredRequests"])))
      }
    }
    return try Usage(
      source: source, fetchedAt: now, daily: rows(daily), models: rows(models),
      projects: rows(projects),
      truncated: daily.count >= 32 || models.count >= 1000 || projects.count >= 1000)
  }
}
