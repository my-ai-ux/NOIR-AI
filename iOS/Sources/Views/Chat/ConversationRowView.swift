
import SwiftUI

struct ConversationRowView: View {
    let session: ChatSession
    var onSelect: () -> Void
    var onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onSelect) {
                HStack(spacing: 12) {
                    Image(systemName: "bubble.left.and.bubble.right")
                        .font(.system(size: 19))
                        .foregroundStyle(NOIRTheme.purple)
                        .frame(width: 42, height: 42)
                        .background(NOIRTheme.purple.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 13))

                    VStack(alignment: .leading, spacing: 5) {
                        Text(session.title)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)

                        Text(session.updatedAt.formatted(
                            date: .abbreviated,
                            time: .shortened
                        ))
                        .font(.system(size: 11))
                        .foregroundStyle(NOIRTheme.secondaryText)
                    }

                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button(role: .destructive, action: onDelete) {
                Image(systemName: "trash")
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.45))
                    .frame(width: 36, height: 42)
            }
            .accessibilityLabel("حذف المحادثة")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(NOIRTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
