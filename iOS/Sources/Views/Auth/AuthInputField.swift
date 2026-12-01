
import SwiftUI

struct AuthInputField: View {
    let title: String
    let placeholder: String

    @Binding var text: String

    var isSecure = false
    @State private var showPassword = false

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white.opacity(0.8))

            HStack(spacing: 10) {
                Group {
                    if isSecure && !showPassword {
                        SecureField(placeholder, text: $text)
                    } else {
                        TextField(placeholder, text: $text)
                    }
                }
                .font(.system(size: 15))
                .foregroundStyle(.white)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

                if isSecure {
                    Button {
                        showPassword.toggle()
                    } label: {
                        Image(systemName: showPassword
                              ? "eye.slash"
                              : "eye")
                            .foregroundStyle(NOIRTheme.purple)
                    }
                    .accessibilityLabel(
                        showPassword
                            ? "إخفاء كلمة المرور"
                            : "إظهار كلمة المرور"
                    )
                }
            }
            .padding(15)
            .background(NOIRTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 15))
            .overlay {
                RoundedRectangle(cornerRadius: 15)
                    .stroke(NOIRTheme.surfaceBorder, lineWidth: 1)
            }
        }
    }
}
