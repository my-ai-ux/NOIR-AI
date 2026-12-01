
import SwiftUI

struct MessageBubbleView: View {
    let message: ChatMessage

    private var isUser: Bool {
        message.role == .user
    }

    var body: some View {
        HStack {
            if isUser {
                Spacer(minLength: 45)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(message.content)
                    .font(.system(size: 15))
                    .foregroundStyle(.white)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text(message.createdAt.formatted(
                    date: .omitted,
                    time: .shortened
                ))
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.4))
            }
            .padding(14)
            .background(
                isUser
                    ? NOIRTheme.purple.opacity(0.22)
                    : NOIRTheme.surface
            )
            .clipShape(
                RoundedRectangle(
                    cornerRadius: NOIRTheme.cornerRadius
                )
            )
            .overlay {
                RoundedRectangle(
                    cornerRadius: NOIRTheme.cornerRadius
                )
                .stroke(
                    isUser
                        ? NOIRTheme.purple.opacity(0.25)
                        : NOIRTheme.surfaceBorder,
                    lineWidth: 1
                )
            }

            if !isUser {
                Spacer(minLength: 45)
            }
        }
        .padding(.vertical, 5)
    }
}
