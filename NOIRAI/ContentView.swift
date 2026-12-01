import SwiftUI
import PhotosUI
import AVFoundation

private let noirInk = Color(red: 15.0 / 255.0, green: 23.0 / 255.0, blue: 42.0 / 255.0)
private let noirSubtle = Color(red: 100.0 / 255.0, green: 116.0 / 255.0, blue: 139.0 / 255.0)
private let noirAccent = Color(red: 16.0 / 255.0, green: 185.0 / 255.0, blue: 129.0 / 255.0)
private let noirBubble = Color(red: 244.0 / 255.0, green: 246.0 / 255.0, blue: 248.0 / 255.0)
private let noirActionCircle = Color(red: 233.0 / 255.0, green: 236.0 / 255.0, blue: 239.0 / 255.0)

private struct ModelOption: Identifiable, Equatable {
    let id: String
    let label: String
    let subtitle: String
}

private final class SpeechPlayer: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published var speakingId: UUID? = nil
    private let synthesizer = AVSpeechSynthesizer()

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func toggle(text: String, id: UUID) {
        if speakingId == id {
            synthesizer.stopSpeaking(at: .immediate)
            speakingId = nil
            return
        }
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "ar-SA") ?? AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        speakingId = id
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        speakingId = nil
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.speakingId = nil }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.speakingId = nil }
    }
}

struct ContentView: View {
    @StateObject private var speech = SpeechPlayer()
    @State private var messages: [ChatMessageItem] = []
    @State private var sessions: [ChatSessionItem] = []
    @State private var currentSessionId: String? = nil
    @State private var inputText: String = ""
    @State private var selectedProvider: String = "openrouter"
    @State private var isSending: Bool = false
    @State private var sendTask: Task<Void, Never>? = nil
    @State private var isSidebarOpen: Bool = false
    @State private var searchQuery: String = ""
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var attachedImage: UIImage? = nil
    @State private var friendlyError: String? = nil
    @State private var copiedMessageId: UUID? = nil
    @State private var sharePayload: String? = nil
    @State private var showShareSheet: Bool = false

    @FocusState private var isInputFocused: Bool

    private let modelOptions: [ModelOption] = [
        ModelOption(id: "openrouter", label: "OpenRouter", subtitle: "سريع • نماذج مجانية"),
        ModelOption(id: "gemini", label: "Gemini", subtitle: "قوقل • صور ونصوص"),
        ModelOption(id: "noir", label: "NOIR AI", subtitle: "محلي • قد يستغرق وقتاً")
    ]

    private var filteredSessions: [ChatSessionItem] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty { return sessions }
        return sessions.filter { $0.title.localizedCaseInsensitiveContains(q) }
    }

    var body: some View {
        GeometryReader { _ in
            ZStack(alignment: .trailing) {
                Color.white
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    glassTopBar
                        .padding(.top, 6)

                    chatViewport
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                    unifiedComposerBar
                        .padding(.bottom, 8)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                if isSidebarOpen {
                    Color.black.opacity(0.24)
                        .ignoresSafeArea()
                        .onTapGesture {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                                isSidebarOpen = false
                            }
                        }

                    glassSidebarDrawer
                        .frame(width: 300)
                        .frame(maxHeight: .infinity)
                        .ignoresSafeArea(edges: .vertical)
                        .transition(.move(edge: .trailing))
                        .zIndex(2)
                }
            }
        }
        .preferredColorScheme(.light)
        .sheet(isPresented: $showShareSheet) {
            if let text = sharePayload {
                ShareSheet(items: [text])
            }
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

    // MARK: - الشريط العلوي الزجاجي (iOS 26 / iOS 27 Liquid Glass)

    private var glassTopBar: some View {
        glassContainerView(spacing: 10) {
            HStack(spacing: 10) {
                Button {
                    startNewChat()
                } label: {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(noirInk)
                        .frame(width: 40, height: 40)
                        .applyLiquidGlass(in: Circle())
                }

                Spacer(minLength: 4)

                Menu {
                    ForEach(modelOptions) { option in
                        Button {
                            selectedProvider = option.id
                            friendlyError = nil
                        } label: {
                            HStack {
                                Text(option.label)
                                if selectedProvider == option.id {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(currentModelLabel)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(noirInk)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)

                        Text("المتكيّف")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(noirSubtle)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)

                        Image(systemName: "chevron.down")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(noirInk)
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 38)
                    .applyLiquidGlass(in: Capsule())
                }

                Spacer(minLength: 4)

                Button {
                    isInputFocused = false
                    Task { await loadSessions() }
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                        isSidebarOpen = true
                    }
                } label: {
                    Image(systemName: "line.3.horizontal")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(noirInk)
                        .frame(width: 40, height: 40)
                        .applyLiquidGlass(in: Circle())
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
        }
    }

    // MARK: - منطقة المحادثة وأزرار الرد (نسخ • مشاركة • استماع)

    private var chatViewport: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: 16) {
                    if messages.isEmpty && friendlyError == nil {
                        VStack(spacing: 12) {
                            Image("AppLogo")
                                .resizable()
                                .scaledToFill()
                                .frame(width: 72, height: 72)
                                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .stroke(noirAccent.opacity(0.35), lineWidth: 1)
                                )

                            Text("كيف يمكنني مساعدتك؟")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(noirInk)

                            Text("NOIR AI • \(currentModelSubtitle)")
                                .font(.system(size: 13))
                                .foregroundStyle(noirSubtle)
                        }
                        .padding(.top, 90)
                    }

                    if let err = friendlyError {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                                .font(.system(size: 15))
                            Text(err)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(noirInk)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Color.red.opacity(0.06))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(Color.red.opacity(0.22), lineWidth: 1)
                                )
                        )
                        .padding(.horizontal, 16)
                    }

                    ForEach(messages) { msg in
                        messageBlock(msg)
                            .id(msg.id)
                    }

                    if isSending {
                        HStack(spacing: 10) {
                            ProgressView()
                                .tint(noirInk)
                            Text(selectedProvider == "noir" ? "النموذج المحلي يكتب (قد يطول)..." : "جاري الرد...")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(noirSubtle)
                            Spacer()
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 4)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 14)
            }
            .onChange(of: messages.count) { _, _ in
                if let last = messages.last {
                    withAnimation(.easeOut(duration: 0.25)) {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
        }
    }

    private func messageBlock(_ msg: ChatMessageItem) -> some View {
        let isUser = msg.role == "user"
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                if isUser {
                    Spacer(minLength: 48)
                    Text(msg.content)
                        .font(.system(size: 15))
                        .foregroundStyle(noirInk)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 11)
                        .background(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(noirBubble)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .stroke(Color.black.opacity(0.06), lineWidth: 1)
                                )
                        )
                } else {
                    Image("AppLogo")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 30, height: 30)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(noirAccent.opacity(0.3), lineWidth: 1))

                    Text(msg.content)
                        .font(.system(size: 15))
                        .foregroundStyle(noirInk)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .applyLiquidGlass(in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    Spacer(minLength: 12)
                }
            }

            if !isUser {
                HStack(spacing: 14) {
                    Spacer().frame(width: 30)

                    // زر الاستماع / قراءة الرد بالصوت
                    Button {
                        speech.toggle(text: msg.content, id: msg.id)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: speech.speakingId == msg.id ? "stop.circle.fill" : "speaker.wave.2")
                            Text(speech.speakingId == msg.id ? "إيقاف" : "استماع")
                        }
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(speech.speakingId == msg.id ? noirAccent : noirSubtle)
                    }

                    // زر نسخ الرد
                    Button {
                        UIPasteboard.general.string = msg.content
                        copiedMessageId = msg.id
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                            if copiedMessageId == msg.id { copiedMessageId = nil }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: copiedMessageId == msg.id ? "checkmark" : "doc.on.doc")
                            Text(copiedMessageId == msg.id ? "تم النسخ" : "نسخ")
                        }
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(copiedMessageId == msg.id ? noirAccent : noirSubtle)
                    }

                    // زر مشاركة الرد
                    Button {
                        sharePayload = msg.content
                        showShareSheet = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "square.and.arrow.up")
                            Text("مشاركة")
                        }
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(noirSubtle)
                    }

                    Spacer()
                }
            }
        }
    }

    // MARK: - كبسولة الإدخال الموحدة (يمين + | وسط نص | يسار إرسال/إيقاف)

    private var unifiedComposerBar: some View {
        VStack(spacing: 8) {
            if let img = attachedImage {
                HStack(spacing: 10) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 46, height: 46)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    Text("صورة جاهزة للإرسال")
                        .font(.system(size: 13))
                        .foregroundStyle(noirSubtle)
                    Spacer()
                    Button {
                        attachedImage = nil
                        selectedPhotoItem = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(noirSubtle)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .applyLiquidGlass(in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .padding(.horizontal, 14)
            }

            HStack(spacing: 10) {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Image(systemName: "plus")
                        .font(.system(size: 19, weight: .medium))
                        .foregroundStyle(noirInk)
                        .frame(width: 34, height: 34)
                }

                TextField("اسأل NOIR AI...", text: $inputText, axis: .vertical)
                    .lineLimit(1...5)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundStyle(noirInk)
                    .focused($isInputFocused)
                    .onTapGesture {
                        isInputFocused = true
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                if isSending {
                    Button {
                        cancelCurrentSend()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(noirActionCircle)
                                .frame(width: 44, height: 44)
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .stroke(noirInk, lineWidth: 2.2)
                                .frame(width: 15, height: 15)
                        }
                    }
                } else {
                    Button {
                        startSend()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(canSend ? noirInk : noirActionCircle)
                                .frame(width: 44, height: 44)
                            Image(systemName: "arrow.up")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(canSend ? Color.white : noirInk)
                        }
                    }
                    .disabled(!canSend)
                }
            }
            .padding(.leading, 14)
            .padding(.trailing, 8)
            .padding(.vertical, 6)
            .background(
                Capsule(style: .continuous)
                    .fill(Color.white.opacity(0.92))
                    .background(.ultraThinMaterial, in: Capsule(style: .continuous))
                    .overlay(
                        Capsule(style: .continuous)
                            .stroke(Color.black.opacity(0.07), lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.05), radius: 12, y: 3)
            )
            .padding(.horizontal, 14)
        }
    }

    // MARK: - القائمة الجانبية الزجاجية المنزلقـة

    private var glassSidebarDrawer: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("NOIR AI")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(noirInk)
                Spacer()
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                        isSidebarOpen = false
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(noirInk)
                        .frame(width: 32, height: 32)
                        .applyLiquidGlass(in: Circle())
                }
            }
            .padding(.top, 52)

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(noirSubtle)
                    .font(.system(size: 14))
                TextField("بحث في المحادثات", text: $searchQuery)
                    .font(.system(size: 14))
                    .foregroundStyle(noirInk)
            }
            .padding(.horizontal, 12)
            .frame(height: 38)
            .applyLiquidGlass(in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(spacing: 4) {
                Button {
                    startNewChat()
                    withAnimation { isSidebarOpen = false }
                } label: {
                    sidebarRowLabel(icon: "square.and.pencil", title: "محادثة جديدة")
                }

                Menu {
                    ForEach(modelOptions) { opt in
                        Button {
                            selectedProvider = opt.id
                        } label: {
                            HStack {
                                Text("\(opt.label) — \(opt.subtitle)")
                                if selectedProvider == opt.id {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    sidebarRowLabel(icon: "cpu", title: "النموذج: \(currentModelLabel)")
                }
            }

            Divider().opacity(0.25)

            Text("المحادثات")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(noirSubtle)

            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(alignment: .leading, spacing: 6) {
                    ForEach(filteredSessions) { s in
                        HStack {
                            Button {
                                Task {
                                    currentSessionId = s.id
                                    friendlyError = nil
                                    messages = (try? await NOIRAPIClient.shared.fetchMessages(sessionId: s.id)) ?? []
                                    withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                                        isSidebarOpen = false
                                    }
                                }
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(s.title)
                                        .font(.system(size: 14, weight: currentSessionId == s.id ? .bold : .regular))
                                        .foregroundStyle(noirInk)
                                        .lineLimit(1)
                                    Text(s.updated_at)
                                        .font(.system(size: 10))
                                        .foregroundStyle(noirSubtle)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }

                            Button(role: .destructive) {
                                Task {
                                    try? await NOIRAPIClient.shared.deleteSession(sessionId: s.id)
                                    if currentSessionId == s.id {
                                        startNewChat()
                                    }
                                    await loadSessions()
                                }
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 12))
                                    .foregroundStyle(.red.opacity(0.75))
                                    .padding(6)
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(currentSessionId == s.id ? Color.black.opacity(0.06) : Color.clear)
                        )
                    }
                }
            }

            Spacer()

            HStack(spacing: 10) {
                Circle()
                    .fill(noirAccent)
                    .frame(width: 9, height: 9)
                Text("NOIR AI • Liquid Glass")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(noirInk)
                Spacer()
            }
            .padding(.bottom, 24)
        }
        .padding(.horizontal, 16)
        .background(
            ZStack {
                Color.white.opacity(0.84)
                Rectangle().fill(.ultraThinMaterial)
            }
            .ignoresSafeArea()
        )
        .overlay(
            Rectangle()
                .fill(Color.black.opacity(0.08))
                .frame(width: 1),
            alignment: .leading
        )
    }

    private func sidebarRowLabel(icon: String, title: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(noirInk)
                .frame(width: 22)
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(noirInk)
                .lineLimit(1)
            Spacer()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .contentShape(Rectangle())
    }

    // MARK: - حاوية ومُعدّل الزجاج السائل (Liquid Glass)

    @ViewBuilder
    private func glassContainerView<Content: View>(spacing: CGFloat, @ViewBuilder content: () -> Content) -> some View {
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) {
                content()
            }
        } else {
            content()
        }
    }

    // MARK: - منطق المحادثة والإرسال والإلغاء والكيبورد

    private var canSend: Bool {
        (!inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || attachedImage != nil) && !isSending
    }

    private var currentModelLabel: String {
        modelOptions.first(where: { $0.id == selectedProvider })?.label ?? "OpenRouter"
    }

    private var currentModelSubtitle: String {
        modelOptions.first(where: { $0.id == selectedProvider })?.subtitle ?? ""
    }

    private func startNewChat() {
        speech.stop()
        sendTask?.cancel()
        isSending = false
        isInputFocused = false
        currentSessionId = nil
        messages = []
        friendlyError = nil
    }

    private func loadSessions() async {
        sessions = (try? await NOIRAPIClient.shared.fetchSessions()) ?? []
    }

    private func cancelCurrentSend() {
        sendTask?.cancel()
        sendTask = nil
        isSending = false
        isInputFocused = false
        if let last = messages.last, last.role == "user" {
            let restoredText = last.content
            messages.removeLast()
            if inputText.isEmpty {
                inputText = restoredText
            }
        }
    }

    private func startSend() {
        let trimmed = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty || attachedImage != nil else { return }

        isInputFocused = false

        let prompt = trimmed.isEmpty ? "حلل هذه الصورة" : trimmed
        let imgToSend = attachedImage
        inputText = ""
        attachedImage = nil
        selectedPhotoItem = nil
        friendlyError = nil
        isSending = true

        messages.append(ChatMessageItem(role: "user", content: prompt, provider: selectedProvider))

        sendTask = Task {
            do {
                var uploadedPath: String? = nil
                if let img = imgToSend {
                    uploadedPath = try await NOIRAPIClient.shared.uploadImage(img)
                }
                try Task.checkCancellation()

                let (sid, reply) = try await NOIRAPIClient.shared.sendMessage(
                    text: prompt,
                    sessionId: currentSessionId,
                    provider: selectedProvider,
                    imagePath: uploadedPath
                )
                try Task.checkCancellation()

                currentSessionId = sid
                messages.append(ChatMessageItem(role: "assistant", content: reply, provider: selectedProvider))
                await loadSessions()
            } catch is CancellationError {
                // تم الإلغاء بواسطة المستخدم
            } catch {
                if !Task.isCancelled {
                    friendlyError = simplifyError(error.localizedDescription, provider: selectedProvider)
                }
            }
            isSending = false
            sendTask = nil
        }
    }

    private func simplifyError(_ raw: String, provider: String) -> String {
        if raw.contains("403") && provider == "gemini" {
            return "مفتاح Gemini الحالي غير مفعّلة فيه الخدمة في Google Cloud (403). جرّب التبديل إلى OpenRouter من الأعلى أو فعّل API في مشروع قوقل."
        }
        if raw.contains("cancelled") {
            return "تم إلغاء الطلب، يمكنك التعديل والإرسال من جديد."
        }
        return "تعذر إتمام الطلب حالياً، جرّب نموذجاً آخر من القائمة العلوية."
    }
}

private extension View {
    @ViewBuilder
    func applyLiquidGlass<S: Shape>(in shape: S) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular.interactive(), in: shape)
        } else {
            self
                .background(.ultraThinMaterial, in: shape)
                .overlay(shape.stroke(Color.black.opacity(0.08), lineWidth: 1))
        }
    }
}

private struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
