import Foundation
import Security
import CommonCrypto

struct Account: Codable { let name: String; let email: String; let salt: Data; let hash: Data }
enum AccountError: LocalizedError {
    case duplicate, invalid, storage
    var errorDescription: String? {
        switch self { case .duplicate: return "An account already exists for this email."; case .invalid: return "Incorrect email or password."; case .storage: return "Unable to save the local account." }
    }
}
final class Accounts {
    static let shared = Accounts()
    private let service = "com.karakozduisenbayevapraxis.praxislaboratoryartificialintelligence.local"
    private let defaults = UserDefaults.standard
    private func key(_ email: String) -> [String: Any] { [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: email] }
    private func read(_ email: String) -> Account? {
        var query = key(email); query[kSecReturnData as String] = true; query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess, let data = result as? Data else { return nil }
        return try? JSONDecoder().decode(Account.self, from: data)
    }
    var current: Account? { defaults.string(forKey: "praxis.session").flatMap { read($0) } }
    private func derive(_ password: String, salt: Data) throws -> Data {
        let bytes = Array(password.utf8); var output = Data(count: 32); let count = output.count
        let status = output.withUnsafeMutableBytes { out in
            salt.withUnsafeBytes { s in
                bytes.withUnsafeBytes { p in
                    CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2), p.bindMemory(to: Int8.self).baseAddress, bytes.count, s.bindMemory(to: UInt8.self).baseAddress, salt.count, CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), 210_000, out.bindMemory(to: UInt8.self).baseAddress, count)
                }
            }
        }
        guard status == kCCSuccess else { throw AccountError.storage }; return output
    }
    func register(name: String, email: String, password: String) throws {
        let email = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard read(email) == nil else { throw AccountError.duplicate }
        var salt = Data(count: 16); let count = salt.count
        guard salt.withUnsafeMutableBytes({ SecRandomCopyBytes(kSecRandomDefault, count, $0.baseAddress!) }) == errSecSuccess else { throw AccountError.storage }
        let account = Account(name: name, email: email, salt: salt, hash: try derive(password, salt: salt))
        var query = key(email); query[kSecValueData as String] = try JSONEncoder().encode(account); query[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        guard SecItemAdd(query as CFDictionary, nil) == errSecSuccess else { throw AccountError.storage }
        defaults.set(email, forKey: "praxis.session")
    }
    func login(email: String, password: String) throws {
        let email = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard let account = read(email), try derive(password, salt: account.salt) == account.hash else { throw AccountError.invalid }
        defaults.set(email, forKey: "praxis.session")
    }
    func changePassword(old: String, new: String) throws {
        guard let account = current, try derive(old, salt: account.salt) == account.hash, new.count >= 8 else { throw AccountError.invalid }
        var salt = Data(count: 16); let count = salt.count
        guard salt.withUnsafeMutableBytes({ SecRandomCopyBytes(kSecRandomDefault, count, $0.baseAddress!) }) == errSecSuccess else { throw AccountError.storage }
        let replacement = Account(name: account.name, email: account.email, salt: salt, hash: try derive(new, salt: salt))
        let data = try JSONEncoder().encode(replacement)
        guard SecItemUpdate(key(account.email) as CFDictionary, [kSecValueData as String:data] as CFDictionary) == errSecSuccess else { throw AccountError.storage }
    }
    func deleteCurrent(password: String) throws {
        guard let account = current, try derive(password, salt: account.salt) == account.hash else { throw AccountError.invalid }
        let keys = [WorkspaceData.key, PracticeHistory.key, LessonCatalog.key]
        try VoiceFiles.erase()
        guard SecItemDelete(key(account.email) as CFDictionary) == errSecSuccess else { throw AccountError.storage }
        keys.forEach { defaults.removeObject(forKey: $0) }; Mailbox.shared.erase(account.email); logout()
    }
    func logout() { defaults.removeObject(forKey: "praxis.session") }
}
