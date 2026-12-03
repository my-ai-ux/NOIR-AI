import SwiftUI

struct RegistrationView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var auth = AuthViewModel()
    @State private var showVerification = false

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
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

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
                            .multilineTextAlignment(.center)
                    }

                    if !auth.infoMessage.isEmpty {
                        Text(auth.infoMessage)
                            .font(.system(size: 12))
                            .foregroundStyle(NOIRTheme.purple)
                    }

                    Button {
                        Task {
                            let success = await auth.register()

                            if success {
                                showVerification = true
                            }
                        }
                    } label: {
                        HStack(spacing: 10) {
                            if auth.isLoading {
                                ProgressView()
                                    .tint(.black)
                            }

                            Text(auth.isLoading ? "جارٍ إنشاء الحساب..." : "إنشاء الحساب")
                                .font(.system(size: 16, weight: .bold))
                        }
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
                    .disabled(auth.isLoading)
                }
                .padding(24)
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
            }
        }
        .navigationDestination(isPresented: $showVerification) {
            VerificationView(email: auth.email.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        .toolbar(.hidden, for: .navigationBar)
        .tint(NOIRTheme.purple)
    }
}
