import Foundation
import Security

enum Keychain {
  // Stable credential namespace: do not orphan existing tokens on rename.
  static let service = "org.oneai.costmonitor.cloudflare"
  static func query(_ account: String) -> [String: Any] {
    [
      kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
      kSecAttrAccount as String: account,
    ]
  }
  static func read(_ account: String) -> String? {
    var q = query(account)
    q[kSecReturnData as String] = true
    q[kSecMatchLimit as String] = kSecMatchLimitOne
    var item: CFTypeRef?
    guard SecItemCopyMatching(q as CFDictionary, &item) == errSecSuccess, let d = item as? Data
    else { return nil }
    return String(data: d, encoding: .utf8)
  }
  static func save(_ token: String, _ account: String) throws {
    let q = query(account)
    let v = [kSecValueData as String: Data(token.utf8)]
    var s = SecItemUpdate(q as CFDictionary, v as CFDictionary)
    if s == errSecItemNotFound { s = SecItemAdd(q.merging(v) { _, n in n } as CFDictionary, nil) }
    guard s == errSecSuccess else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(s)) }
  }
  static func delete(_ account: String) { SecItemDelete(query(account) as CFDictionary) }
}
