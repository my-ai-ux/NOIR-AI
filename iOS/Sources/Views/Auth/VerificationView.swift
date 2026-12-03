import SwiftUI

struct VerificationView: View {
    let email: String

    @Environment(\.dismiss) private var dismiss
    @StateObject private var auth = AuthViewModel()
    @State private var showSuccess = false

    var body: some View {
        ZStack {
            NOIRTheme.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 26) {
                    Image(systemName: "envelope.badge.shield.half.filled")
                        .font(.system(size: 52))
                        .foregroundStyle(NOIRTheme.purple)
                        .padding(.top, 55)

                    VStack(spacing: 10) {
                        Text("تأكيد البريد الإلكتروني")
                            .font(.system(size: 25, weight: .bold))
                            .foregroundStyle(.white)

                        Text("أرسلنا رمز تحقق مكوّنًا من 6 أرقام إلى")
                            .font(.system(size: 14))
                            .foregroundStyle(NOIRTheme.secondaryText)

                        Text(email)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(NOIRTheme.purple)
                            .multilineTextAlignment(.center)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("رمز التحقق")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)

                        TextField("000000", text: $auth.verificationCode)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.center)
                            .font(.system(size: 25, weight: .bold, design: .rounded))
                            .tracking(10)
                            .foregroundStyle(.white)
                            .padding(18)
                            .background(.white.opacity(0.06))
                            .clipShape(RoundedRectangle(cornerRadius: 15))
                            .overlay {
                                RoundedRectangle(cornerRadius: 15)
                                    .stroke(NOIRTheme.purple.opacity(0.5), lineWidth: 1)
                            }
                            .onChange(of: auth.verificationCode) { _, newValue in
                                auth.verificationCode = String(
                                    newValue.filter(\.isNumber).prefix(6)
                                )
                            }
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
                            .multilineTextAlignment(.center)
                    }

                    Button {
                        Task {
                            auth.email = email

                            if await auth.verifyEmail() {
                                showSuccess = true
                            }
                        }
                    } label: {
                        HStack(spacing: 10) {
                            if auth.isLoading {
                                ProgressView()
                                    .tint(.black)
                            }

                            Text(auth.isLoading ? "جارٍ التحقق..." : "تأكيد البريد")
                                .font(.system(size: 16, weight: .bold))
                        }
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(NOIRTheme.purple)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .disabled(auth.verificationCode.count != 6 || auth.isLoading)

                    Button {
                        Task {
                            auth.email = email
                            await auth.resendVerificationCode()
                        }
                    } label: {
                        Text("إعادة إرسال رمز التحقق")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(NOIRTheme.purple)
                    }
                    .disabled(auth.isLoading)

                    Button {
                        dismiss()
                    } label: {
                        Text("العودة")
                            .font(.system(size: 13))
                            .foregroundStyle(NOIRTheme.secondaryText)
                    }
                    .disabled(auth.isLoading)
                }
                .padding(24)
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .tint(NOIRTheme.purple)
        .alert("تم تفعيل حسابك", isPresented: $showSuccess) {
            Button("حسنًا") {
                dismiss()
            }
        } message: {
            Text("تم تأكيد بريدك الإلكتروني بنجاح. يمكنك الآن استخدام NOIR AI.")
        }
    }
}
