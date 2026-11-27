import XCTest

@testable import MonitorCore

final class LocalizationTests: XCTestCase {
  func testAllCatalogEntriesHaveAllLanguagesAndMatchingPlaceholders() {
    let lines = Localization.rows.split(separator: "\n")
    XCTAssertGreaterThan(lines.count, 120)
    XCTAssertEqual(AppLanguage.allCases.count, 14)
    XCTAssertEqual(Localization.table.count, lines.count)
    let regex = try! NSRegularExpression(pattern: "\\{[0-9]+\\}")
    func placeholders(_ text: String) -> [String] {
      regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap {
        Range($0.range, in: text).map { String(text[$0]) }
      }.sorted()
    }
    for line in lines {
      let columns = line.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
      XCTAssertEqual(columns.count, AppLanguage.allCases.count, columns[0])
      for column in columns {
        XCTAssertFalse(column.isEmpty, columns[0])
        XCTAssertEqual(placeholders(column), placeholders(columns[0]), columns[0])
      }
    }
  }
  func testDefaultAndLanguageSelection() {
    XCTAssertEqual(Localization.text("Settings", language: .english), "Settings")
    XCTAssertEqual(Localization.text("Settings", language: .ukrainian), "Налаштування")
    XCTAssertEqual(Localization.text("Settings", language: .japanese), "設定")
    XCTAssertTrue(AppLanguage.arabic.rightToLeft)
    XCTAssertTrue(AppLanguage.hebrew.rightToLeft)
    XCTAssertFalse(AppLanguage.ukrainian.rightToLeft)
    XCTAssertEqual(Localization.text("Unknown API detail", language: .french), "Unknown API detail")
  }
  func testAlertArgumentsAndLocalization() {
    let key = "{0} / {1} days over quota"
    for lang in AppLanguage.allCases {
      let t = Localization.text(key, language: lang, arguments: ["12", "34"])
      XCTAssertTrue(t.contains("12") && t.contains("34"), lang.rawValue)
      XCTAssertFalse(t.contains("{0}") || t.contains("{1}"))
    }
    XCTAssertEqual(
      Localization.text("Every {0} min", language: .ukrainian, arguments: ["1"]), "Кожні 1 хв")
  }
  func testSystemLanguageResolution() {
    XCTAssertEqual(AppLanguage.resolve(nil, preferredLanguages: ["uk-UA", "en-US"]), .ukrainian)
    XCTAssertEqual(AppLanguage.resolve("system", preferredLanguages: ["nl-NL", "fr-CA"]), .french)
    XCTAssertEqual(AppLanguage.resolve("system", preferredLanguages: ["zh-Hant-TW"]), .chinese)
    XCTAssertEqual(AppLanguage.resolve("system", preferredLanguages: ["iw-IL"]), .hebrew)
    XCTAssertEqual(AppLanguage.resolve(nil, preferredLanguages: ["nl-NL"]), .english)
    XCTAssertEqual(AppLanguage.resolve("en", preferredLanguages: ["uk-UA"]), .english)
  }
}
