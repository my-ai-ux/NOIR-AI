
import Foundation
import SwiftUI

@MainActor
final class AuthViewModel: ObservableObject {
    @Published var email = ""
    @Published var password = ""
    @Published var confirmPassword = ""

    @Published var isLoading = false
    @Published var errorMessage = ""
    @Published var infoMessage = ""

    var isEmailValid: Bool {
        email.contains("@") &&
        email.split(separator: "@").count == 2 &&
        email.contains(".")
    }

    var canLogin: Bool {
        isEmailValid && password.count >= 8 && !isLoading
    }

    var canRegister: Bool {
        canLogin &&
        confirmPassword == password &&
        !isLoading
    }

    func validateLogin() -> Bool {
        errorMessage = ""
        infoMessage = ""

        guard isEmailValid else {
            errorMessage = "أدخل بريدًا إلكترونيًا صحيحًا"
            return false
        }

        guard password.count >= 8 else {
            errorMessage = "كلمة المرور يجب أن تكون 8 أحرف على الأقل"
            return false
        }

        infoMessage = "النموذج جاهز، تسجيل الدخول الفعلي قيد الربط"
        return true
    }

    func validateRegistration() -> Bool {
        errorMessage = ""
        infoMessage = ""

        guard isEmailValid else {
            errorMessage = "أدخل بريدًا إلكترونيًا صحيحًا"
            return false
        }

        guard password.count >= 8 else {
            errorMessage = "كلمة المرور يجب أن تكون 8 أحرف على الأقل"
            return false
        }

        guard password == confirmPassword else {
            errorMessage = "كلمتا المرور غير متطابقتين"
            return false
        }

        infoMessage = "النموذج جاهز، إنشاء الحساب قيد الربط"
        return true
    }
}
