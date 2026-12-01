
import SwiftUI

struct ChatView: View {
    @ObservedObject var viewModel: ChatViewModel

    @State private var message = ""

    var body: some View {
        VStack(spacing: 0) {
            if let session = viewModel.selectedSession {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            ForEach(session.messages) { item in
                                MessageBubbleView(message: item)
                                    .id(item.id)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 18)
                    }
                    .onChange(of: session.messages.count) {
                        if let last = session.messages.last {
                            withAnimation {
                                proxy.scrollTo(
                                    last.id,
                                    anchor: .bottom
                                )
                            }
                        }
                    }
                }
            } else {
                emptyView
            }

            if !viewModel.notice.isEmpty {
                Text(viewModel.notice)
                    .font(.system(size: 11))
                    .foregroundStyle(NOIRTheme.secondaryText)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
            }

            ChatComposerView(
                text: $message,
                isSending: viewModel.isSending,
                onSend: { value in
                    viewModel.sendMessage(value)
                },
                onAttach: {
                    viewModel.notice = "إضافة الملفات والصور قيد التجهيز."
                }
            )
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
        }
        .background(NOIRTheme.background)
    }

    private var emptyView: some View {
        VStack(spacing: 16) {
            Image(systemName: "sparkles")
                .font(.system(size: 42))
                .foregroundStyle(NOIRTheme.purple)

            Text("ابدأ محادثة جديدة")
                .font(.title3.bold())
                .foregroundStyle(.white)

            Text("اكتب رسالتك في الأسفل")
                .font(.subheadline)
                .foregroundStyle(NOIRTheme.secondaryText)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
