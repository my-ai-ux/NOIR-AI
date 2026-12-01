import SwiftUI
import PhotosUI

struct ContentView: View {
    @State private var messages: [ChatMessageItem] = []
    @State private var sessions: [ChatSessionItem] = []
    @State private var currentSessionId: String? = nil
    @State private var inputText: String = ""
    @State private var selectedProvider: String = "openrouter"
    @State private var isSending: Bool = false
    @State private var showHistorySheet: Bool = false
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var attachedImage: UIImage? = nil
    @State private var errorMessage: String? = nil

    private let providers: [(id: String, title: String)] = [
        ("openrouter", "OpenRouter"),
        ("noir", "NOIR AI"),
        ("gemini", "Gemini")
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                Color.white.ignoresSafeArea()

                VStack(spacing: 0) {
                    topGlassBar
                    Divider().opacity(0.25)
                    chatScrollArea
                    bottomGlassComposer
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showHistorySheet) {
                historyDrawerSheet
            }
            .onChange(of: selectedPhotoItem) { _, newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self),
                       let img = UIImage(data: data) {
                        attachedImage = img
                    }
                }
            }
            .task {
                await loadSessions()
            }
        }
    }

    private var topGlassBar: some View {
        HStack(spacing: 12) {
            Button {
                Task { await loadSessions() }
                showHistorySheet = true
            } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color(hex: "0F172A"))
                    .frame(width: 38, height: 38)
                    .background(.ultraThinMaterial, in: Circle())
                    .overlay(Circle().stroke(Color.black.opacity(0.08), lineWidth: 1))
            }

            Menu {
                ForEach(providers, id: \.id) { p in
                    Button {
                        selectedProvider = p.id
                    } label: {
                        HStack {
                            Text(p.title)
                            if selectedProvider == p.id {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color(hex: "10B981"))
                        .frame(width: 8, height: 8)
                    Text("NOIR AI")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color(hex: "0F172A"))
                    Text("• \(providerDisplayName(selectedProvider))")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.secondary)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().stroke(Color.black.opacity(0.08), lineWidth: 1))
            }

            Spacer()

            Button {
                startNewChat()
            } label: {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color(hex: "0F172A"))
                    .frame(width: 38, height: 38)
                    .background(.ultraThinMaterial, in: Circle())
                    .overlay(Circle().stroke(Color.black.opacity(0.08), lineWidth: 1))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.85))
    }

    private var chatScrollArea: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 16) {
                    if messages.isEmpty {
                        VStack(spacing: 12) {
                            Image("AppLogo")
                                .resizable()
                                .scaledToFill()
                                .frame(width: 78, height: 78)
                                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                                        .stroke(Color(hex: "10B981").opacity(0.35), lineWidth: 1.5)
                                )
                                .shadow(color: Color.black.opacity(0.08), radius: 10, y: 4)

                            Text("كيف أساعدك اليوم؟")
                                .font(.system(size: 21, weight: .bold))
                                .foregroundStyle(Color(hex: "0F172A"))
                            Text("NOIR AI • محادثاتك محفوظة ومتصلة بالسيرفر مباشرة")
                                .font(.system(size: 13))
                                .foregroundStyle(.secondary)
                        }
                        .padding(.top, 80)
                    }

                    if let err = errorMessage {
                        Text(err)
                            .font(.system(size: 13))
                            .foregroundStyle(.red)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.red.opacity(0.07), in: RoundedRectangle(cornerRadius: 14))
                            .padding(.horizontal, 16)
                    }

                    ForEach(messages) { msg in
                        messageRow(msg)
                            .id(msg.id)
                    }

                    if isSending {
                        HStack(spacing: 8) {
                            ProgressView()
                                .tint(Color(hex: "10B981"))
                            Text("جاري التفكير...")
                                .font(.system(size: 14))
                                .foregroundStyle(.secondary)
                            Spacer()
                        }
                        .padding(.horizontal, 20)
                    }
                }
                .padding(.vertical, 16)
            }
            .onChange(of: messages.count) { _, _ in
                if let last = messages.last {
                    withAnimation {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
        }
    }

    private func messageRow(_ msg: ChatMessageItem) -> some View {
        let isUser = msg.role == "user"
        return HStack(alignment: .top, spacing: 10) {
            if isUser {
                Spacer(minLength: 42)
                Text(msg.content)
                    .font(.system(size: 15))
                    .foregroundStyle(Color(hex: "0F172A"))
                    .padding(.horizontal, 15)
                    .padding(.vertical, 11)
                    .background(Color(hex: "F1F5F9").opacity(0.9), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(Color.black.opacity(0.06), lineWidth: 1)
                    )
            } else {
                Image("AppLogo")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 32, height: 32)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color(hex: "10B981").opacity(0.35), lineWidth: 1))

                VStack(alignment: .leading, spacing: 6) {
                    Text(msg.content)
                        .font(.system(size: 15))
                        .foregroundStyle(Color(hex: "0F172A"))
                        .textSelection(.enabled)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color(hex: "10B981").opacity(0.18), lineWidth: 1)
                )
                Spacer(minLength: 20)
            }
        }
        .padding(.horizontal, 16)
    }

    private var bottomGlassComposer: some View {
        VStack(spacing: 8) {
            if let img = attachedImage {
                HStack {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 54, height: 54)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    Text("صورة مرفقة")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button {
                        attachedImage = nil
                        selectedPhotoItem = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 16)
            }

            HStack(spacing: 10) {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Image(systemName: "plus")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color(hex: "0F172A"))
                        .frame(width: 38, height: 38)
                        .background(.ultraThinMaterial, in: Circle())
                        .overlay(Circle().stroke(Color.black.opacity(0.08), lineWidth: 1))
                }

                TextField("اسأل NOIR AI...", text: $inputText, axis: .vertical)
                    .lineLimit(1...5)
                    .font(.system(size: 15))
                    .foregroundStyle(Color(hex: "0F172A"))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(Color.black.opacity(0.10), lineWidth: 1)
                    )

                Button {
                    Task { await sendAction() }
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(
                            (inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && attachedImage == nil) || isSending
                            ? Color.gray.opacity(0.4)
                            : Color(hex: "0F172A"),
                            in: Circle()
                        )
                }
                .disabled((inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && attachedImage == nil) || isSending)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .background(Color.white.opacity(0.92))
    }

    private var historyDrawerSheet: some View {
        NavigationStack {
            List {
                Button {
                    startNewChat()
                    showHistorySheet = false
                } label: {
                    Label("محادثة جديدة", systemImage: "plus.bubble")
                        .foregroundStyle(Color(hex: "10B981"))
                        .font(.system(size: 15, weight: .semibold))
                }

                ForEach(sessions) { s in
                    Button {
                        Task {
                            currentSessionId = s.id
                            messages = (try? await NOIRAPIClient.shared.fetchMessages(sessionId: s.id)) ?? []
                            showHistorySheet = false
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(s.title)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(Color(hex: "0F172A"))
                                .lineLimit(1)
                            Text(s.updated_at)
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .onDelete { idx in
                    for i in idx {
                        let target = sessions[i]
                        Task {
                            try? await NOIRAPIClient.shared.deleteSession(sessionId: target.id)
                            await loadSessions()
                        }
                    }
                }
            }
            .navigationTitle("المحادثات")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("إغلاق") { showHistorySheet = false }
                }
            }
        }
    }

    private func startNewChat() {
        currentSessionId = nil
        messages = []
        errorMessage = nil
    }

    private func loadSessions() async {
        sessions = (try? await NOIRAPIClient.shared.fetchSessions()) ?? []
    }

    private func sendAction() async {
        let trimmed = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty || attachedImage != nil else { return }

        let prompt = trimmed.isEmpty ? "حلل هذه الصورة" : trimmed
        let imgToSend = attachedImage
        inputText = ""
        attachedImage = nil
        selectedPhotoItem = nil
        errorMessage = nil
        isSending = true

        messages.append(ChatMessageItem(role: "user", content: prompt, provider: selectedProvider))

        do {
            var uploadedPath: String? = nil
            if let img = imgToSend {
                uploadedPath = try await NOIRAPIClient.shared.uploadImage(img)
            }
            let (sid, reply) = try await NOIRAPIClient.shared.sendMessage(
                text: prompt,
                sessionId: currentSessionId,
                provider: selectedProvider,
                imagePath: uploadedPath
            )
            currentSessionId = sid
            messages.append(ChatMessageItem(role: "assistant", content: reply, provider: selectedProvider))
            await loadSessions()
        } catch {
            errorMessage = error.localizedDescription
        }
        isSending = false
    }

    private func providerDisplayName(_ id: String) -> String {
        providers.first(where: { $0.id == id })?.title ?? "NOIR AI"
    }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255.0
        let g = Double((int >> 8) & 0xFF) / 255.0
        let b = Double(int & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}
