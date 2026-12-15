import CoreData
import SwiftUI

// MARK: - AI 成长问答（真实档案检索 + 来源追溯 + 发送前家长确认）
struct AIQAView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState
    let child: ChildProfile

    @State private var questionText = ""
    @State private var isAsking = false
    @State private var pendingPayloadPreview: (contextText: String, citations: [String])?
    @State private var showConfirmDialog = false

    @FetchRequest private var conversations: FetchedResults<AIAssistantConversation>

    private let suggestedQuestions = [
        "孩子第一次叫爸爸是什么时候？",
        "最近学会了什么？",
        "第一次旅行去了哪里？",
        "孩子最喜欢什么玩具？"
    ]

    init(child: ChildProfile) {
        self.child = child
        _conversations = FetchRequest<AIAssistantConversation>(
            entity: AIAssistantConversation.entity(),
            sortDescriptors: [NSSortDescriptor(key: "createdAt", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            List {
                Section("常用提问") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(suggestedQuestions, id: \.self) { q in
                                Button(q) {
                                    questionText = q
                                }
                                .font(.caption)
                                .buttonStyle(.bordered)
                            }
                        }
                    }
                }

                Section("问答记录（可追溯来源）") {
                    if conversations.isEmpty {
                        Text("提出问题后，系统将检索真实成长档案并由 AI 回答；找不到资料时绝不编造。")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(conversations) { item in
                            VStack(alignment: .leading, spacing: 8) {
                                Text("问：\(item.question)")
                                    .font(.headline)
                                Text(item.answer)
                                    .font(.subheadline)
                                if let citations = item.citationsJSON, !citations.isEmpty {
                                    Text("参考档案来源：\n\(citations)")
                                        .font(.caption)
                                        .foregroundStyle(MimiTheme.secondary)
                                        .padding(8)
                                        .background(MimiTheme.secondary.opacity(0.08))
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .onDelete { offsets in
                            for idx in offsets {
                                conversations[idx].isDeletedFlag = true
                                conversations[idx].deletedAt = Date()
                            }
                            try? PersistenceController.shared.save(context: viewContext)
                        }
                    }
                }
            }

            HStack(spacing: 8) {
                TextField("询问宝宝的真实成长记忆...", text: $questionText)
                    .textFieldStyle(.roundedBorder)
                Button {
                    prepareAsk()
                } label: {
                    if isAsking {
                        ProgressView()
                    } else {
                        Image(systemName: "paperplane.fill")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(questionText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isAsking)
            }
            .padding()
            .background(MimiTheme.cardBackground)
        }
        .navigationTitle("AI 成长问答")
        .toolbar {
            if !conversations.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("清空对话", role: .destructive) {
                        for c in conversations {
                            c.isDeletedFlag = true
                            c.deletedAt = Date()
                        }
                        try? PersistenceController.shared.save(context: viewContext)
                    }
                }
            }
        }
        .alert("确认发送成长摘要给 AI？", isPresented: $showConfirmDialog) {
            Button("取消", role: .cancel) {}
            Button("确认发送") {
                Task { await executeAsk() }
            }
        } message: {
            let count = pendingPayloadPreview?.citations.count ?? 0
            Text("将检索到的 \(count) 条文字成长记录摘要发送至已配置的 AI 接口（不包含原始照片或视频）。")
        }
    }

    private func prepareAsk() {
        let q = questionText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return }
        let payload = AIService.shared.buildGroundedArchiveContext(child: child, query: q, context: viewContext)
        pendingPayloadPreview = payload

        let settings = PersistenceController.shared.ensureAppSettings()
        if settings.requireConfirmBeforeAIUpload {
            showConfirmDialog = true
        } else {
            Task { await executeAsk() }
        }
    }

    private func executeAsk() async {
        let q = questionText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty, let payload = pendingPayloadPreview else { return }
        isAsking = true
        defer { isAsking = false }

        let systemPrompt = """
        你是「咪咪 AI 宝贝成长档案」的家庭成长助手。
        你必须严格依据提供的【真实成长档案记录】回答问题，并在回答中注明记录日期与来源。
        如果档案中没有相关记录，必须明确回答“当前成长档案中没有找到相关记录”，绝不允许编造经历或猜测数据。
        """
        let userPrompt = """
        【真实成长档案记录】
        \(payload.contextText)

        【家长提问】
        \(q)
        """

        do {
            let response = try await AIService.shared.sendChatCompletion(
                systemPrompt: systemPrompt,
                userPrompt: userPrompt,
                context: viewContext
            )
            let now = Date()
            let conv = AIAssistantConversation(context: viewContext)
            conv.id = UUID()
            conv.childId = child.id
            conv.createdAt = now
            conv.updatedAt = now
            conv.eventDate = now
            conv.dataSource = "ai"
            conv.isDeletedFlag = false
            conv.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
            conv.question = q
            conv.answer = response.content
            conv.citationsJSON = payload.citations.prefix(5).joined(separator: "\n")
            conv.modelUsed = response.model
            conv.promptTokens = Int32(response.promptTokens)
            conv.completionTokens = Int32(response.completionTokens)
            try PersistenceController.shared.save(context: viewContext)
            questionText = ""
        } catch let err as AppError {
            appState.activeError = err
        } catch {
            appState.activeError = .aiServiceFailure(error.localizedDescription)
        }
    }
}

// MARK: - AI 成长记忆自然语言检索
struct AIMemorySearchView: View {
    @Environment(\.managedObjectContext) private var viewContext
    let child: ChildProfile

    @State private var query = ""
    @State private var matchedPhotos: [MediaAsset] = []
    @State private var matchedVoices: [VoiceRecord] = []
    @State private var matchedEvents: [GlobalSearchResult] = []
    @State private var hasSearched = false

    private let quickQueries = ["第一次游泳的照片", "生日的视频", "孩子画过的画", "唱歌的录音", "爸爸讲故事的声音"]

    var body: some View {
        List {
            Section("自然语言记忆检索") {
                HStack {
                    TextField("例如：找出孩子唱歌的录音", text: $query)
                    Button("检索") {
                        runMemorySearch()
                    }
                    .buttonStyle(.borderedProminent)
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(quickQueries, id: \.self) { q in
                            Button(q) {
                                query = q
                                runMemorySearch()
                            }
                            .font(.caption)
                            .buttonStyle(.bordered)
                        }
                    }
                }
            }

            if hasSearched {
                Section("匹配的影像资料 (\(matchedPhotos.count))") {
                    if matchedPhotos.isEmpty {
                        Text("未找到匹配的影像").foregroundStyle(.secondary)
                    } else {
                        ForEach(matchedPhotos) { item in
                            HStack {
                                Image(systemName: item.mediaType == "video" ? "video.fill" : "photo.fill")
                                    .foregroundStyle(MimiTheme.primary)
                                VStack(alignment: .leading) {
                                    Text(item.title).font(.headline)
                                    Text(item.eventDate.formatted(date: .abbreviated, time: .omitted))
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }

                Section("匹配的声音档案 (\(matchedVoices.count))") {
                    if matchedVoices.isEmpty {
                        Text("未找到匹配的声音档案").foregroundStyle(.secondary)
                    } else {
                        ForEach(matchedVoices) { v in
                            VStack(alignment: .leading) {
                                Text("[\(v.speakerRole)] \(v.title)").font(.headline)
                                Text(v.eventDate.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                Section("匹配的成长事件 (\(matchedEvents.count))") {
                    if matchedEvents.isEmpty {
                        Text("未找到匹配的文字记录").foregroundStyle(.secondary)
                    } else {
                        ForEach(matchedEvents) { ev in
                            VStack(alignment: .leading) {
                                Text("[\(ev.category)] \(ev.title)").font(.headline)
                                Text(ev.eventDate.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("AI 记忆检索")
    }

    private func runMemorySearch() {
        let tokens = query
            .replacingOccurrences(of: "找出", with: "")
            .replacingOccurrences(of: "的", with: " ")
            .split(separator: " ")
            .map { String($0).lowercased() }
            .filter { !$0.isEmpty }

        let mediaReq = NSFetchRequest<MediaAsset>(entityName: "MediaAsset")
        mediaReq.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        let allMedia = (try? viewContext.fetch(mediaReq)) ?? []
        matchedPhotos = allMedia.filter { item in
            let hay = "\(item.title) \(item.caption ?? "") \(item.category) \(item.mediaType == "video" ? "视频" : "照片")".lowercased()
            return tokens.isEmpty || tokens.contains { hay.contains($0) }
        }

        let voiceReq = NSFetchRequest<VoiceRecord>(entityName: "VoiceRecord")
        voiceReq.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        let allVoices = (try? viewContext.fetch(voiceReq)) ?? []
        matchedVoices = allVoices.filter { v in
            let hay = "\(v.title) \(v.speakerRole) \(v.transcript ?? "") \(v.notes ?? "") 录音 声音".lowercased()
            return tokens.isEmpty || tokens.contains { hay.contains($0) }
        }

        let allEvents = SearchService.search(query: "", childId: child.id, context: viewContext)
        matchedEvents = allEvents.filter { ev in
            let hay = "\(ev.title) \(ev.snippet) \(ev.category)".lowercased()
            return tokens.isEmpty || tokens.contains { hay.contains($0) }
        }

        hasSearched = true
    }
}
