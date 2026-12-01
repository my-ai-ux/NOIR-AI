
import SwiftUI

struct ChatHistoryView: View {
    @ObservedObject var viewModel: ChatViewModel

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                NOIRTheme.background.ignoresSafeArea()

                if viewModel.sessions.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVStack(spacing: 10) {
                            ForEach(viewModel.sessions) { session in
                                ConversationRowView(
                                    session: session,
                                    onSelect: {
                                        viewModel.selectSession(session.id)
                                        dismiss()
                                    },
                                    onDelete: {
                                        viewModel.deleteSession(session.id)
                                    }
                                )
                            }
                        }
                        .padding(16)
                    }
                }
            }
            .navigationTitle("محادثاتك")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("محادثة جديدة") {
                        viewModel.createSession()
                        dismiss()
                    }
                    .foregroundStyle(NOIRTheme.purple)
                }
            }
        }
        .tint(NOIRTheme.purple)
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 40))
                .foregroundStyle(NOIRTheme.purple)

            Text("لا توجد محادثات بعد")
                .font(.headline)
                .foregroundStyle(.white)

            Text("ابدأ محادثة جديدة مع NOIR AI")
                .font(.subheadline)
                .foregroundStyle(NOIRTheme.secondaryText)
        }
    }
}
