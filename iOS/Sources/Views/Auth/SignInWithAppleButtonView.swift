
import SwiftUI
import AuthenticationServices
import CryptoKit
import Security

struct SignInWithAppleButtonView: View {
    @State private var currentNonce: String?
    @State private var message = ""

    var onCredential: (String, String) -> Void = { _, _ in }

    var body: some View {
        VStack(spacing: 10) {
            SignInWithAppleButton(
                .signIn,
                onRequest: { request in
                    let nonce = Self.randomNonce()
                    currentNonce = nonce
                    request.nonce = Self.sha256(nonce)
                    request.requestedScopes = [.email, .fullName]
                },
                onCompletion: handleCompletion
            )
            .signInWithAppleButtonStyle(.white)
            .frame(height: 50)
            .clipShape(RoundedRectangle(cornerRadius: 14))

            if !message.isEmpty {
                Text(message)
                    .font(.system(size: 11))
                    .foregroundStyle(NOIRTheme.secondaryText)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private func handleCompletion(
        _ result: Result<ASAuthorization, Error>
    ) {
        switch result {
        case .success(let authorization):
            guard
                let credential = authorization.credential
                    as? ASAuthorizationAppleIDCredential,
                let nonce = currentNonce,
                !nonce.isEmpty,
                let tokenData = credential.identityToken,
                let identityToken = String(
                    data: tokenData,
                    encoding: .utf8
                ),
                let codeData = credential.authorizationCode,
                let authorizationCode = String(
                    data: codeData,
                    encoding: .utf8
                )
            else {
                message = "تعذر قراءة بيانات تسجيل الدخول من Apple"
                return
            }

            onCredential(identityToken, authorizationCode)

            message = "تم استلام بيانات Apple. يلزم التحقق منها عبر السيرفر."

        case .failure:
            message = "لم يكتمل تسجيل الدخول باستخدام Apple"
        }
    }

    private static func sha256(_ input: String) -> String {
        let inputData = Data(input.utf8)
        let hashed = SHA256.hash(data: inputData)

        return hashed.map {
            String(format: "%02x", $0)
        }.joined()
    }

    private static func randomNonce(length: Int = 32) -> String {
        let characters =
            Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")

        var result = ""
        var remainingLength = length

        while remainingLength > 0 {
            var randomBytes = [UInt8](repeating: 0, count: 16)

            let status = SecRandomCopyBytes(
                kSecRandomDefault,
                randomBytes.count,
                &randomBytes
            )

            guard status == errSecSuccess else {
                return UUID().uuidString.replacingOccurrences(
                    of: "-",
                    with: ""
                )
            }

            for byte in randomBytes {
                if remainingLength == 0 {
                    break
                }

                if Int(byte) < characters.count {
                    result.append(characters[Int(byte)])
                    remainingLength -= 1
                }
            }
        }

        return result
    }
}
