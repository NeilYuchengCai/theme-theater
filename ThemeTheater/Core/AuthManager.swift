import Foundation
import LocalAuthentication
import CryptoKit

enum AuthError: Error {
    case biometryUnavailable
    case authenticationFailed
    case passcodeNotSet
    case invalidPasscode
    case systemCancel
}

final class AuthManager: ObservableObject {

    static let shared = AuthManager()
    private let keychain = KeychainManager.shared

    @Published var isUnlocked = false
    @Published var isPasscodeSet: Bool = false

    private let saltTag = "auth.salt"
    private let verifierTag = "auth.verifier"
    private let failedTag = "auth.failed"
    private let maxAttempts = 5
    private let lockoutSeconds: TimeInterval = 30

    private init() {
        isPasscodeSet = (try? keychain.load(verifierTag)) != nil
    }

    // MARK: - Passcode setup

    func setPasscode(_ code: String) throws {
        guard code.count >= 6 else { throw AuthError.invalidPasscode }
        let salt = Data((0..<16).map { _ in UInt8.random(in: 0...255) })
        let digest = deriveVerifier(code, salt: salt)
        try keychain.save(salt, for: saltTag)
        try keychain.save(digest, for: verifierTag)
        try keychain.save(Data(), for: failedTag)
        isPasscodeSet = true
    }

    func changePasscode(from old: String, to new: String) throws {
        guard verifyPasscode(old) else { throw AuthError.invalidPasscode }
        try setPasscode(new)
    }

    private func deriveVerifier(_ code: String, salt: Data) -> Data {
        let key = SymmetricKey(data: salt)
        let hmac = HMAC<SHA256>.authenticationCode(for: Data(code.utf8), using: key)
        return Data(hmac)
    }

    // MARK: - Passcode verification

    func verifyPasscode(_ code: String) -> Bool {
        guard let salt = try? keychain.load(saltTag),
              let stored = try? keychain.load(verifierTag) else { return false }
        let candidate = deriveVerifier(code, salt: salt)
        guard candidate == stored else {
            registerFailure()
            return false
        }
        clearFailures()
        return true
    }

    private func registerFailure() {
        let count = (try? keychain.load(failedTag))?.count ?? 0
        let next = count + 1
        try? keychain.save(Data(repeating: 1, count: next), for: failedTag)
    }

    private func clearFailures() {
        try? keychain.save(Data(), for: failedTag)
    }

    func remainingAttempts() -> Int {
        let count = (try? keychain.load(failedTag))?.count ?? 0
        return max(0, maxAttempts - count)
    }

    func isLockedOut() -> Bool { remainingAttempts() == 0 }

    func lockoutDeadline() -> Date? {
        guard isLockedOut() else { return nil }
        let count = (try? keychain.load(failedTag))?.count ?? 0
        // Deterministic deadline derived from attempt count; survives relaunch.
        let anchor = UserDefaults.standard.double(forKey: "auth.lockout.anchor.\(count)")
        if anchor == 0 {
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "auth.lockout.anchor.\(count)")
        }
        return Date(timeIntervalSince1970: anchor + lockoutSeconds)
    }

    // MARK: - Biometry

    func biometryType() -> LABiometryType {
        let ctx = LAContext()
        var err: NSError?
        guard ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &err) else { return .none }
        return ctx.biometryType
    }

    func biometricAvailable() -> Bool {
        let ctx = LAContext()
        var err: NSError?
        return ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &err)
    }

    func authenticateBiometric(reason: String = "验证身份以继续") async throws {
        guard biometricAvailable() else { throw AuthError.biometryUnavailable }
        let ctx = LAContext()
        ctx.localizedReason = reason
        ctx.localizedFallbackTitle = "改用密钥"
        do {
            try await ctx.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason)
        } catch let e as LAError {
            switch e.code {
            case .userCancel, .appCancel, .systemCancel: throw AuthError.systemCancel
            default: throw AuthError.authenticationFailed
            }
        } catch {
            throw AuthError.authenticationFailed
        }
    }

    // MARK: - Session

    func unlock() { isUnlocked = true }
    func lock() { isUnlocked = false }
}
