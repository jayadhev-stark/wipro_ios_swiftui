import Foundation
import Combine
import LocalAuthentication
import Security

@MainActor
final class AuthenticationViewModel: ObservableObject {
    @Published var isUnlocked = false
    @Published var enteredCode = ""
    @Published var errorMessage: String?
    @Published var email = ""
    @Published var password = ""
    @Published var confirmPassword = ""
    @Published var isCreatingAccount = false
    @Published var alertTitle = ""
    @Published var alertMessage = ""
    @Published var showAlert = false

    private let codeKey = "local_fallback_code"
    private let emailKey = "pill_reminder_account_email"
    private let keychainService = "com.medicationpillreminder.login"
    private var pendingUnlock = false

    var hasAccount: Bool { UserDefaults.standard.string(forKey: emailKey) != nil }
    var hasBiometrics: Bool {
        let context = LAContext(); var error: NSError?
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }
    var hasFallbackCode: Bool { UserDefaults.standard.string(forKey: codeKey) != nil }

    func createAccount() {
        let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard normalizedEmail.contains("@"), normalizedEmail.split(separator: "@").last?.contains(".") == true else {
            present("Invalid email", "Enter a valid email address."); return
        }
        guard password.count >= 8 else { present("Weak password", "Your password must contain at least 8 characters."); return }
        guard password == confirmPassword else { present("Password mismatch", "The password and confirmation do not match."); return }
        guard !hasAccount else { isCreatingAccount = false; present("Account already exists", "Please sign in with your registered email and password."); return }
        guard savePassword(password, for: normalizedEmail) else { present("Registration failed", "The password could not be saved securely. Please try again."); return }
        UserDefaults.standard.set(normalizedEmail, forKey: emailKey)
        email = normalizedEmail; password = ""; confirmPassword = ""
        pendingUnlock = true
        present("Account created", "Your account was created successfully. Tap OK to continue.")
    }

    func signIn() {
        let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard let savedEmail = UserDefaults.standard.string(forKey: emailKey),
              let savedPassword = readPassword(for: savedEmail),
              normalizedEmail == savedEmail, password == savedPassword else {
            present("Login failed", "The email ID or password is incorrect."); return
        }
        password = ""; pendingUnlock = true
        present("Login successful", "Welcome to Pill Reminder. Tap OK to continue.")
    }

    func dismissAuthAlert() {
        if pendingUnlock { pendingUnlock = false; isUnlocked = true }
    }
    private func present(_ title: String, _ message: String) {
        alertTitle = title; alertMessage = message; showAlert = true
    }

    // Passwords are stored in the iOS Keychain, not UserDefaults.
    private func savePassword(_ password: String, for account: String) -> Bool {
        guard let data = password.data(using: .utf8) else { return false }
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                    kSecAttrService as String: keychainService,
                                    kSecAttrAccount as String: account]
        SecItemDelete(query as CFDictionary)
        var item = query
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }
    private func readPassword(for account: String) -> String? {
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                    kSecAttrService as String: keychainService,
                                    kSecAttrAccount as String: account,
                                    kSecReturnData as String: true,
                                    kSecMatchLimit as String: kSecMatchLimitOne]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    func authenticate() {
        let context = LAContext(); var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            errorMessage = "Device authentication is unavailable."; return
        }
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Unlock your medication schedule") { [weak self] success, authError in
            Task { @MainActor in
                if success { self?.isUnlocked = true; self?.errorMessage = nil }
                else { self?.errorMessage = authError?.localizedDescription ?? "Authentication failed." }
            }
        }
    }
    func createFallbackCode(_ code: String) {
        guard code.count >= 4, code.allSatisfy(\.isNumber) else { errorMessage = "Enter at least 4 digits."; return }
        UserDefaults.standard.set(code, forKey: codeKey); isUnlocked = true; errorMessage = nil
    }
    func unlockWithCode() {
        guard let savedCode = UserDefaults.standard.string(forKey: codeKey), enteredCode == savedCode else {
            errorMessage = "Incorrect passcode."; return
        }
        isUnlocked = true; errorMessage = nil
    }
}
