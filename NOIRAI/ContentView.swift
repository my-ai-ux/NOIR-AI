import SwiftUI
import PhotosUI

private let noirInk = Color(red: 15.0 / 255.0, green: 23.0 / 255.0, blue: 42.0 / 255.0)
private let noirSubtle = Color(red: 100.0 / 255.0, green: 116.0 / 255.0, blue: 139.0 / 255.0)
private let noirAccent = Color(red: 16.0 / 255.0, green: 185.0 / 255.0, blue: 129.0 / 255.0)
private let noirBubble = Color(red: 244.0 / 255.0, green: 246.0 / 255.0, blue: 248.0 / 255.0)

private struct ModelOption: Identifiable, Equatable {
    let id: String
    let label: String
    let subtitle: String
}

struct ContentView: View {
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

                    glassComposer
                        .padding(.bottom, 6)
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

    // MARK: - الشريط العلوي الزجاجي (نظام iOS 27 Glass)

    private var glassTopBar: some View {
        HStack(spacing: 10) {
            // زر المحادثة الجديدة
            Button {
                startNewChat()
            } label: {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(noirInk)
                    .frame(width: 40, height: 40)
                    .background(glassSurface(shape: Circle()))
            }

            Spacer(minLength: 4)

            // كبسولة اختيار النموذج في سطر واحد نظيف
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
                .background(glassSurface(shape: Capsule()))
            }

            Spacer(minLength: 4)

            // زر فتح القائمة الجانبية من اليمين
            Button {
                Task { await loadSessions() }
                withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                    isSidebarOpen = true
                }
            } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(noirInk)
                    .frame(width: 40, height: 40)
                    .background(glassSurface(shape: Circle()))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
    }

    // MARK: - منطقة المحادثة

    private var chatViewport: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: 14) {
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
                        messageBubble(msg)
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

    private func messageBubble(_ msg: ChatMessageItem) -> some View {
        let isUser = msg.role == "user"
        return HStack(alignment: .top, spacing: 10) {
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
                                    .stroke(Color.black.opacity(0.05), lineWidth: 1)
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
                    .background(glassSurface(shape: RoundedRectangle(cornerRadius: 18, style: .continuous)))

                Spacer(minLength: 16)
            }
        }
    }

    // MARK: - شريط الإدخال الزجاجي السفلي + زر الإلغاء وإعادة الكتابة

    private var glassComposer: some View {
        VStack(spacing: 8) {
            if let img = attachedImage {
                HStack(spacing: 10) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 48, height: 48)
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
                .background(glassSurface(shape: RoundedRectangle(cornerRadius: 16, style: .continuous)))
                .padding(.horizontal, 14)
            }

            HStack(alignment: .bottom, spacing: 10) {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Image(systemName: "plus")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(noirInk)
                        .frame(width: 40, height: 40)
                        .background(glassSurface(shape: Circle()))
                }

                TextField("اسأل NOIR AI...", text: $inputText, axis: .vertical)
                    .lineLimit(1...5)
                    .font(.system(size: 15))
                    .foregroundStyle(noirInk)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(glassSurface(shape: RoundedRectangle(cornerRadius: 22, style: .continuous)))

                if isSending {
                    // زر إلغاء الطلب وإرجاع النص للكتابة من جديد
                    Button {
                        cancelCurrentSend()
                    } label: {
                        Image(systemName: "stop.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(Color.red, in: Circle())
                    }
                } else {
                    Button {
                        startSend()
                    } label: {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(
                                canSend ? noirInk : Color.black.opacity(0.18),
                                in: Circle()
                            )
                    }
                    .disabled(!canSend)
                }
            }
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
                        .background(glassSurface(shape: Circle()))
                }
            }
            .padding(.top, 52)

            // شريط البحث داخل المحادثات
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
            .background(glassSurface(shape: RoundedRectangle(cornerRadius: 14, style: .continuous)))

            // أزرار الوصول السريع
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
                Text("NOIR AI • iOS 27 Glass")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(noirInk)
                Spacer()
            }
            .padding(.bottom, 24)
        }
        .padding(.horizontal, 16)
        .background(
            ZStack {
                Color.white.opacity(0.82)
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

    // MARK: - طبقة الزجاج الشفاف المتوافقة مع iOS 26 / iOS 27

    @ViewBuilder
    private func glassSurface<S: Shape>(shape: S) -> some View {
        if #available(iOS 26.0, *) {
            shape
                .fill(Color.white.opacity(0.55))
                .background(.ultraThinMaterial, in: shape)
                .overlay(
                    shape.stroke(
                        LinearGradient(
                            colors: [Color.white.opacity(0.95), Color.black.opacity(0.08)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
                )
                .shadow(color: Color.black.opacity(0.04), radius: 8, y: 3)
        } else {
            shape
                .fill(.ultraThinMaterial)
                .overlay(shape.stroke(Color.black.opacity(0.08), lineWidth: 1))
        }
    }

    // MARK: - منطق المحادثة والإلغاء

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
        sendTask?.cancel()
        isSending = false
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
