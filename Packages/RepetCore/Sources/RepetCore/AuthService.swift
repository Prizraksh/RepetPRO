import Foundation
import CryptoKit

/// Регистрация, вход и проверка учётных данных.
public enum AuthService {
    public static func hash(_ password: String, salt: String) -> String {
        let digest = SHA256.hash(data: Data((salt.lowercased() + ":" + password).utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    public static func isValidEmail(_ email: String) -> Bool {
        let pattern = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        return email.range(of: pattern, options: .regularExpression) != nil
    }

    public static func validateRegistration(name: String, email: String, password: String) throws {
        if name.trimmingCharacters(in: .whitespaces).isEmpty { throw RepetError.emptyName }
        if !isValidEmail(email) { throw RepetError.invalidEmail }
        if password.count < 6 { throw RepetError.weakPassword }
    }
}
