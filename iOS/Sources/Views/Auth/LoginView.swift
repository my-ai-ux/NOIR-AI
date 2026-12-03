import SwiftUI

struct LoginView: View {
    @StateObject private var auth = AuthViewModel()
    @State private var showRegistration = false

    var body: some View {
        NavigationStack {
            ZStack {
                NOIRTheme.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 25) {
                        logo

                        VStack(spacing: 9) {
                            Text("مرحباً بعودتك")
                                .font(.system(size: 27, weight: .bold))
                                .foregroundStyle(.white)

                            Text("سجّل الدخول إلى حساب NOIR AI")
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
                                placeholder: "أدخل كلمة المرور",
                                text: $auth.password,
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
                                await auth.login()
                            }
                        } label: {
                            HStack(spacing: 10) {
                                if auth.isLoading {
                                    ProgressView()
                                        .tint(.black)
                                }

                                Text(auth.isLoading ? "جارٍ تسجيل الدخول..." : "تسجيل الدخول")
                                    .font(.system(size: 16, weight: .bold))
                            }
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(NOIRTheme.purple)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        .disabled(!auth.canLogin)

                        SignInWithAppleButtonView()

                        Button {
                            showRegistration = true
                        } label: {
                            HStack(spacing: 5) {
                                Text("ليس لديك حساب؟")
                                    .foregroundStyle(NOIRTheme.secondaryText)

                                Text("إنشاء حساب")
                                    .foregroundStyle(NOIRTheme.purple)
                            }
                            .font(.system(size: 13, weight: .semibold))
                        }
                        .disabled(auth.isLoading)
                    }
                    .padding(24)
                    .frame(maxWidth: 480)
                    .frame(maxWidth: .infinity)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $showRegistration) {
                RegistrationView()
            }
        }
        .tint(NOIRTheme.purple)
    }

    private var logo: some View {
        VStack(spacing: 12) {
            Image(systemName: "sparkles")
                .font(.system(size: 43))
                .foregroundStyle(NOIRTheme.purple)

            Text("NOIR")
                .font(.system(size: 32, weight: .bold))
                .tracking(7)
                .foregroundStyle(.white)
        }
        .padding(.top, 45)
    }
}
