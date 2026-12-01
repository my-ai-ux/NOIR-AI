
import SwiftUI

struct ChatComposerView: View {
    @Binding var text: String

    var isSending = false
    var onSend: (String) -> Void
    var onAttach: () -> Void

    private var canSend: Bool {
        !text.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty && !isSending
    }

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onAttach) {
                Image(systemName: "plus")
                    .font(.system(size: 19, weight: .medium))
                    .foregroundStyle(NOIRTheme.purple)
                    .frame(width: 36, height: 40)
            }
            .accessibilityLabel("إضافة مرفق")

            TextField(
                "اسأل NOIR AI أي شيء...",
                text: $text,
                axis: .vertical
            )
            .font(.system(size: 15))
            .foregroundStyle(.white)
            .tint(NOIRTheme.purple)
            .lineLimit(1...5)
            .disabled(isSending)

            Button {
                let value = text.trimmingCharacters(
                    in: .whitespacesAndNewlines
                )

                guard !value.isEmpty else { return }

                onSend(value)
                text = ""
            } label: {
                Group {
                    if isSending {
                        ProgressView()
                            .tint(.black)
                    } else {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 16, weight: .bold))
                    }
                }
                .foregroundStyle(.black)
                .frame(width: 38, height: 38)
                .background(
                    canSend
                        ? NOIRTheme.purple
                        : NOIRTheme.purple.opacity(0.35)
                )
                .clipShape(Circle())
            }
            .disabled(!canSend)
            .accessibilityLabel("إرسال الرسالة")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(NOIRTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 25))
        .overlay {
            RoundedRectangle(cornerRadius: 25)
                .stroke(NOIRTheme.surfaceBorder, lineWidth: 1)
        }
    }
}
