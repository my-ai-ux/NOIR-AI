import SwiftUI

struct RegistrationView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var auth = AuthViewModel()

    var body: some View {
        ZStack {
            NOIRTheme.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {
                    Image(systemName: "person.crop.circle.badge.plus")
                        .font(.system(size: 48))
                        .foregroundStyle(NOIRTheme.purple)
                        .padding(.top, 35)

                    VStack(spacing: 8) {
                        Text("إنشاء حساب جديد")
                            .font(.system(size: 25, weight: .bold))
                            .foregroundStyle(.white)

                        Text("أنشئ حسابك للبدء مع NOIR AI")
                            .font(.system(size: 14))
                            .foregroundStyle(NOIRTheme.secondaryText)
                    }

                    VStack(spacing: 18) {
                        AuthInputField(
                            title: "البريد الإلكتروني",
                            placeholder: "name@example.com",
                            text: $auth.email
                        )
                        .keyboardType(.emailAddress)

                        AuthInputField(
                            title: "كلمة المرور",
                            placeholder: "8 أحرف على الأقل",
                            text: $auth.password,
                            isSecure: true
                        )

                        AuthInputField(
                            title: "تأكيد كلمة المرور",
                            placeholder: "أعد كتابة كلمة المرور",
                            text: $auth.confirmPassword,
                            isSecure: true
                        )
                    }

                    if !auth.errorMessage.isEmpty {
                        Text(auth.errorMessage)
                            .font(.system(size: 12))
                            .foregroundStyle(.red)
                    }

                    if !auth.infoMessage.isEmpty {
                        Text(auth.infoMessage)
                            .font(.system(size: 12))
                            .foregroundStyle(NOIRTheme.purple)
                    }

                    Button {
                        _ = auth.validateRegistration()
                    } label: {
                        Text("إنشاء الحساب")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(NOIRTheme.purple)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .disabled(!auth.canRegister)

                    Button {
                        dismiss()
                    } label: {
                        Text("لديك حساب بالفعل؟ تسجيل الدخول")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(NOIRTheme.purple)
                    }
                }
                .padding(24)
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .tint(NOIRTheme.purple)
    }
}
