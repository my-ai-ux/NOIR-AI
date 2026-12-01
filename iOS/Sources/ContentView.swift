import SwiftUI

struct ContentView: View {
    @State private var message = ""
    @State private var showHistory = false

    @StateObject private var server = ServerStatusViewModel()

    private let purple = Color(
        red: 174 / 255,
        green: 145 / 255,
        blue: 1
    )

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                VStack(spacing: 0) {
                    header

                    Spacer()

                    welcomeView

                    Spacer()

                    serverStatus

                    messageBar
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 12)
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showHistory) {
                historyView
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        }
        .tint(purple)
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
                    .font(.system(size: 21))
                    .foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(.white.opacity(0.07))
                    .clipShape(Circle())
            }

            Spacer()

            VStack(spacing: 3) {
                Text("NOIR")
                    .font(.system(size: 25, weight: .bold))
                    .tracking(4)
                    .foregroundStyle(.white)

                Text("ARTIFICIAL INTELLIGENCE")
                    .font(.system(size: 8, weight: .medium))
                    .tracking(2)
                    .foregroundStyle(purple)
            }

            Spacer()

            Button {
                message = ""
            } label: {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 19))
                    .foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(.white.opacity(0.07))
                    .clipShape(Circle())
            }
        }
        .padding(.top, 8)
    }

    private var welcomeView: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .fill(purple.opacity(0.12))
                    .frame(width: 125, height: 125)
                    .blur(radius: 25)

                Circle()
                    .stroke(purple.opacity(0.35), lineWidth: 1)
                    .frame(width: 100, height: 100)

                Image(systemName: "sparkles")
                    .font(.system(size: 42, weight: .light))
                    .foregroundStyle(purple)
            }

            VStack(spacing: 10) {
                Text("مرحباً بك في NOIR AI")
                    .font(.system(size: 25, weight: .bold))
                    .foregroundStyle(.white)

                Text("مساحتك الخاصة للإبداع والبرمجة")
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.55))
            }

            HStack(spacing: 8) {
                Image(systemName: "lock.shield")
                    .foregroundStyle(purple)

                Text("مساعدك الذكي الخاص")
                    .foregroundStyle(.white.opacity(0.7))
            }
            .font(.system(size: 12))
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(.white.opacity(0.06))
            .clipShape(Capsule())
        }
    }

    private var serverStatus: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(server.isConnected ? .green : .red)
                .frame(width: 9, height: 9)

            VStack(alignment: .leading, spacing: 3) {
                Text(server.isChecking
                     ? "جاري فحص الاتصال..."
                     : server.isConnected
                        ? "السيرفر متصل"
                        : "السيرفر غير متصل")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)

                Text(server.isConnected
                     ? server.serverName
                     : server.errorMessage.isEmpty
                        ? "اضغط لإعادة المحاولة"
                        : server.errorMessage)
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
            }

            Spacer()

            if server.isConnected {
                Image(systemName: "checkmark.seal.fill")
                    .foregroundStyle(.green)
            } else {
                Button {
                    Task {
                        await server.checkConnection()
                    }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .foregroundStyle(purple)
                }
                .disabled(server.isChecking)
            }
        }
        .padding(14)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 17))
        .padding(.bottom, 12)
    }

    private var messageBar: some View {
        HStack(spacing: 12) {
            Button {
                // Attachments will be implemented later.
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 19))
                    .foregroundStyle(purple)
            }

            TextField("اسأل NOIR AI أي شيء...", text: $message)
                .font(.system(size: 15))
                .foregroundStyle(.white)
                .tint(purple)

            Button {
                // Chat API will be connected later.
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: 38, height: 38)
                    .background(purple)
                    .clipShape(Circle())
            }
            .disabled(message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .opacity(message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1)
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 10)
        .background(.white.opacity(0.07))
        .clipShape(RoundedRectangle(cornerRadius: 25))
        .overlay {
            RoundedRectangle(cornerRadius: 25)
                .stroke(.white.opacity(0.1), lineWidth: 1)
        }
    }

    private var historyView: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                VStack(spacing: 18) {
                    Image(systemName: "bubble.left.and.bubble.right")
                        .font(.system(size: 38))
                        .foregroundStyle(purple)

                    Text("محادثاتك")
                        .font(.title2.bold())
                        .foregroundStyle(.white)

                    Text("ستظهر محادثاتك المحفوظة هنا")
                        .foregroundStyle(.white.opacity(0.55))
                        .font(.subheadline)
                }
            }
            .navigationTitle("المكتبة")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }
}
