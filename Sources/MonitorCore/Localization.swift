import Foundation

public enum AppLanguage: String, CaseIterable, Codable, Sendable {
  case english = "en"
  case ukrainian = "uk"
  case french = "fr"
  case polish = "pl"
  case spanish = "es"
  case italian = "it"
  case chinese = "zh-Hans"
  case japanese = "ja"
  case hindi = "hi"
  case hebrew = "he"
  case arabic = "ar"
  case portuguese = "pt"
  case german = "de"
  case korean = "ko"

  public static func resolve(
    _ preference: String?, preferredLanguages: [String] = Locale.preferredLanguages
  ) -> AppLanguage {
    if let preference, let explicit = AppLanguage(rawValue: preference) { return explicit }
    for identifier in preferredLanguages {
      let base = identifier.lowercased().replacingOccurrences(of: "_", with: "-").split(
        separator: "-"
      ).first.map(String.init)
      if base == "zh" { return .chinese }
      if base == "iw" { return .hebrew }
      if let base, let match = AppLanguage(rawValue: base) { return match }
    }
    return .english
  }

  public var nativeName: String {
    switch self {
    case .english: return "English"
    case .ukrainian: return "Українська"
    case .french: return "Français"
    case .polish: return "Polski"
    case .spanish: return "Español"
    case .italian: return "Italiano"
    case .chinese: return "简体中文"
    case .japanese: return "日本語"
    case .hindi: return "हिन्दी"
    case .hebrew: return "עברית"
    case .arabic: return "العربية"
    case .portuguese: return "Português"
    case .german: return "Deutsch"
    case .korean: return "한국어"
    }
  }
  public var rightToLeft: Bool { self == .arabic || self == .hebrew }
  public var locale: Locale { Locale(identifier: rawValue) }
}

/// English source keys are shared by all languages. Formatting arguments are
/// positional and independent of the translated word order.
public enum Localization {
  static let table: [String: [String]] = {
    var result: [String: [String]] = [:]
    for line in rows.split(separator: "\n") {
      let columns = line.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
      guard columns.count == AppLanguage.allCases.count else { continue }
      result[columns[0]] = columns
    }
    return result
  }()
  public static func text(_ key: String, language: AppLanguage, arguments: [String] = []) -> String
  {
    let index = AppLanguage.allCases.firstIndex(of: language) ?? 0
    let template = table[key]?[index] ?? key
    // Replace placeholders in the template, not in previously inserted values.
    var output = ""
    var cursor = template.startIndex
    while cursor < template.endIndex {
      if template[cursor] == "{", let end = template[cursor...].firstIndex(of: "}"),
        let n = Int(template[template.index(after: cursor)..<end]), arguments.indices.contains(n)
      {
        output += arguments[n]
        cursor = template.index(after: end)
      } else {
        output.append(template[cursor])
        cursor = template.index(after: cursor)
      }
    }
    return output
  }
}
