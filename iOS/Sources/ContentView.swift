
import SwiftUI

struct ContentView: View {
    @StateObject private var chat = ChatViewModel()
    @StateObject private var server = ServerStatusViewModel()

    @State private var showHistory = false

    var body: some View {
        NavigationStack {
            ZStack {
                NOIRTheme.background.ignoresSafeArea()

                VStack(spacing: 0) {
                    header

                    if chat.selectedSession == nil {
                        welcomeView
                    } else {
                        ChatView(viewModel: chat)
                    }

                    serverStatus
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showHistory) {
                ChatHistoryView(viewModel: chat)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        }
        .tint(NOIRTheme.purple)
        .task {
            await server.checkConnection()
        }
    }

    private var header: some View {
        HStack {
            Button {
                showHistory = true
            } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 20))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(NOIRTheme.surface)
                    .clipShape(Circle())
            }

            Spacer()

            VStack(spacing: 3) {
                Text("NOIR")
                    .font(.system(size: 24, weight: .bold))
                    .tracking(4)
                    .foregroundStyle(.white)

                Text("ARTIFICIAL INTELLIGENCE")
                    .font(.system(size: 8, weight: .medium))
                    .tracking(2)
                    .foregroundStyle(NOIRTheme.purple)
            }

            Spacer()

            Button {
                chat.createSession()
            } label: {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 19))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(NOIRTheme.surface)
                    .clipShape(Circle())
            }
            .accessibilityLabel("محادثة جديدة")
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }

    private var welcomeView: some View {
        VStack(spacing: 20) {
            Spacer()

            ZStack {
                Circle()
                    .fill(NOIRTheme.purple.opacity(0.13))
                    .frame(width: 130, height: 130)
                    .blur(radius: 25)

                Circle()
                    .stroke(
                        NOIRTheme.purple.opacity(0.4),
                        lineWidth: 1
                    )
                    .frame(width: 100, height: 100)

                Image(systemName: "sparkles")
                    .font(.system(size: 42))
                    .foregroundStyle(NOIRTheme.purple)
            }

            VStack(spacing: 10) {
                Text("مرحباً بك في NOIR AI")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(.white)

                Text("مساحتك الخاصة للإبداع والبرمجة")
                    .font(.system(size: 14))
                    .foregroundStyle(NOIRTheme.secondaryText)
            }

            Button {
                chat.createSession()
            } label: {
                Label(
                    "ابدأ محادثة جديدة",
                    systemImage: "plus"
                )
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.black)
                .padding(.horizontal, 22)
                .padding(.vertical, 13)
                .background(NOIRTheme.purple)
                .clipShape(Capsule())
            }

            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 20)
    }

    private var serverStatus: some View {
        HStack(spacing: 9) {
            Circle()
                .fill(
                    server.isChecking
                        ? .orange
                        : server.isConnected
                            ? .green
                            : .red
                )
                .frame(width: 8, height: 8)

            Text(
                server.isChecking
                    ? "جاري فحص السيرفر"
                    : server.isConnected
                        ? "NOIR AI متصل"
                        : "السيرفر غير متصل"
            )
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(.white.opacity(0.7))

            Spacer()

            Button {
                Task {
                    await server.checkConnection()
                }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 13))
                    .foregroundStyle(NOIRTheme.purple)
            }
            .disabled(server.isChecking)
        }
        .padding(.horizontal, 17)
        .padding(.vertical, 12)
        .background(NOIRTheme.surface)
        .clipShape(Capsule())
        .padding(.horizontal, 18)
        .padding(.bottom, 10)
    }
}
