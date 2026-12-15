import CoreData
import SwiftUI

// MARK: - AI 月度 / 年度报告 + PDF 导出
struct AIReportsView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState
    let child: ChildProfile

    @State private var reportType = "月度报告"
    @State private var isGenerating = false
    @State private var exportedPDFURL: URL?

    @FetchRequest private var reports: FetchedResults<AIReport>

    init(child: ChildProfile) {
        self.child = child
        _reports = FetchRequest<AIReport>(
            entity: AIReport.entity(),
            sortDescriptors: [NSSortDescriptor(key: "createdAt", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        List {
            Section("生成成长报告") {
                Picker("报告类型", selection: $reportType) {
                    Text("月度报告").tag("月度报告")
                    Text("年度报告").tag("年度报告")
                }
                .pickerStyle(.segmented)

                Button(isGenerating ? "正在汇总真实数据并生成..." : "生成\(reportType)") {
                    Task { await generateReport() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isGenerating)
            }

            if let exportedPDFURL {
                Section("PDF 导出就绪") {
                    ShareLink(item: exportedPDFURL) {
                        Label("分享 / 保存 PDF 报告", systemImage: "doc.richtext")
                    }
                }
            }

            Section("历史报告 (\(reports.count))") {
                if reports.isEmpty {
                    Text("暂无 AI 报告").foregroundStyle(.secondary)
                } else {
                    ForEach(reports) { report in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(report.title).font(.headline)
                                Spacer()
                                Text(report.createdAt.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Text(report.contentMarkdown)
                                .font(.subheadline)
                                .lineLimit(6)
                            Button("导出为 PDF") {
                                do {
                                    exportedPDFURL = try PDFExportService.exportMarkdownPDF(
                                        title: report.title,
                                        subtitle: "宝宝：\(child.name) · 周期：\(report.periodLabel)",
                                        bodyText: report.contentMarkdown,
                                        fileNamePrefix: report.reportType
                                    )
                                    appState.showToast("PDF 已生成")
                                } catch let err as AppError {
                                    appState.activeError = err
                                } catch {
                                    appState.activeError = .storageFailure(error.localizedDescription)
                                }
                            }
                            .font(.caption)
                            .buttonStyle(.bordered)
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete { offsets in
                        for idx in offsets {
                            reports[idx].isDeletedFlag = true
                            reports[idx].deletedAt = Date()
                        }
                        try? PersistenceController.shared.save(context: viewContext)
                    }
                }
            }
        }
        .navigationTitle("AI 成长报告")
    }

    private func generateReport() async {
        isGenerating = true
        defer { isGenerating = false }

        let contextData = AIService.shared.buildGroundedArchiveContext(child: child, query: "", context: viewContext)
        let stats = SearchService.categoryStats(childId: child.id, context: viewContext)
        let statsLine = stats.map { "\($0.category):\($0.count)条" }.joined(separator: "，")

        let systemPrompt = """
        请基于以下真实成长档案数据生成温暖、客观的「\(reportType)」。
        要求：
        1. 严格基于真实数据，不得编造未发生的事件。
        2. 涵盖身体发育、学习与兴趣、生活习惯、重要事件与下阶段亲子活动建议。
        3. 不把记录数量等同于孩子能力，不推断孩子智力或未来职业。
        """
        let userPrompt = "统计概况：\(statsLine)\n\n详细记录：\n\(contextData.contextText)"

        do {
            let reply = try await AIService.shared.sendChatCompletion(
                systemPrompt: systemPrompt,
                userPrompt: userPrompt,
                context: viewContext,
                maxTokens: 1500
            )
            let now = Date()
            let report = AIReport(context: viewContext)
            report.id = UUID()
            report.childId = child.id
            report.createdAt = now
            report.updatedAt = now
            report.eventDate = now
            report.dataSource = "ai"
            report.isDeletedFlag = false
            report.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
            report.reportType = reportType
            report.periodLabel = now.formatted(.dateTime.year().month())
            report.title = "\(child.name)的\(report.periodLabel)\(reportType)"
            report.contentMarkdown = reply.content
            report.modelUsed = reply.model
            report.tokenCount = Int32(reply.promptTokens + reply.completionTokens)
            try PersistenceController.shared.save(context: viewContext)
            appState.showToast("\(reportType)已生成")
        } catch let err as AppError {
            appState.activeError = err
        } catch {
            appState.activeError = .aiServiceFailure(error.localizedDescription)
        }
    }
}

// MARK: - AI 成长趋势分析 & 适龄活动建议
struct AITrendAndActivityView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState
    let child: ChildProfile

    @State private var analysisResult = ""
    @State private var isLoading = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("分析原则：仅基于真实记录客观分析，不把记录数量等同于能力，不推断智力、职业或未来成功概率。")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack(spacing: 12) {
                    Button("生成趋势分析") {
                        Task { await runPrompt(mode: "trend") }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isLoading)

                    Button("生成适龄活动建议") {
                        Task { await runPrompt(mode: "activity") }
                    }
                    .buttonStyle(.bordered)
                    .disabled(isLoading)
                }

                if isLoading {
                    ProgressView("AI 正在分析真实档案...")
                }

                if !analysisResult.isEmpty {
                    Text(analysisResult)
                        .font(.subheadline)
                        .mimiCard()
                }
            }
            .padding()
        }
        .navigationTitle("趋势分析与活动建议")
    }

    private func runPrompt(mode: String) async {
        isLoading = true
        defer { isLoading = false }
        let grounded = AIService.shared.buildGroundedArchiveContext(child: child, query: "", context: viewContext)
        let systemPrompt = mode == "trend"
            ? "请基于真实成长档案分析孩子的身高体重、阅读频率、兴趣变化与自理习惯趋势。严禁推断智力、职业或未来成功概率。"
            : "请结合宝宝当前年龄（\(child.formattedAge)）与兴趣记录，推荐适龄、安全、可执行的亲子阅读、户外运动、手工、科学实验或绘画活动。"
        do {
            let reply = try await AIService.shared.sendChatCompletion(
                systemPrompt: systemPrompt,
                userPrompt: grounded.contextText,
                context: viewContext
            )
            analysisResult = reply.content
        } catch let err as AppError {
            appState.activeError = err
        } catch {
            appState.activeError = .aiServiceFailure(error.localizedDescription)
        }
    }
}

// MARK: - AI 亲子故事 & 人生故事书
struct AIStoryBookView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState
    let child: ChildProfile

    @State private var selectedTheme = "睡前故事"
    @State private var customTopic = ""
    @State private var isGenerating = false
    @State private var exportedPDFURL: URL?

    @FetchRequest private var books: FetchedResults<StoryBook>

    private let themes = ["睡前故事", "《我的五岁》", "《第一次旅行》", "《幼儿园生活》", "《我的小学时光》", "《写给十八岁的你》"]

    init(child: ChildProfile) {
        self.child = child
        _books = FetchRequest<StoryBook>(
            entity: StoryBook.entity(),
            sortDescriptors: [NSSortDescriptor(key: "createdAt", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        List {
            Section("创作亲子故事 / 人生故事书") {
                Picker("主题模板", selection: $selectedTheme) {
                    ForEach(themes, id: \.self) { Text($0) }
                }
                TextField("补充主题（如：第一次去海边）", text: $customTopic)
                Button(isGenerating ? "正在创作中..." : "生成故事书") {
                    Task { await generateStory() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isGenerating)

                Text("声明：虚构故事仅作亲子阅读纪念，不会写入真实成长档案。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if let exportedPDFURL {
                Section("故事书 PDF") {
                    ShareLink(item: exportedPDFURL) {
                        Label("分享 / 保存故事书 PDF", systemImage: "book.closed")
                    }
                }
            }

            Section("已创作故事书 (\(books.count))") {
                ForEach(books) { book in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(book.title).font(.headline)
                        Text(book.fictionalDisclaimer)
                            .font(.caption2)
                            .foregroundStyle(MimiTheme.accentGold)
                        Text(book.chaptersMarkdown)
                            .font(.subheadline)
                            .lineLimit(6)
                        Button("导出故事书 PDF") {
                            exportedPDFURL = try? PDFExportService.exportMarkdownPDF(
                                title: book.title,
                                subtitle: book.fictionalDisclaimer,
                                bodyText: book.chaptersMarkdown,
                                fileNamePrefix: "StoryBook"
                            )
                        }
                        .font(.caption)
                        .buttonStyle(.bordered)
                    }
                    .padding(.vertical, 4)
                }
                .onDelete { offsets in
                    for idx in offsets {
                        books[idx].isDeletedFlag = true
                        books[idx].deletedAt = Date()
                    }
                    try? PersistenceController.shared.save(context: viewContext)
                }
            }
        }
        .navigationTitle("亲子故事与故事书")
    }

    private func generateStory() async {
        isGenerating = true
        defer { isGenerating = false }
        let grounded = AIService.shared.buildGroundedArchiveContext(child: child, query: customTopic, context: viewContext)
        let title = customTopic.isEmpty ? "\(child.name)的\(selectedTheme)" : "\(child.name)：\(customTopic)"
        let systemPrompt = """
        请为宝宝创作一篇温暖的「\(selectedTheme)」。
        必须明确区分【真实成长经历】与【AI 虚构情节】，并在文末标注哪些部分属于艺术加工。
        """
        do {
            let reply = try await AIService.shared.sendChatCompletion(
                systemPrompt: systemPrompt,
                userPrompt: grounded.contextText,
                context: viewContext,
                maxTokens: 1500
            )
            let now = Date()
            let book = StoryBook(context: viewContext)
            book.id = UUID()
            book.childId = child.id
            book.createdAt = now
            book.updatedAt = now
            book.eventDate = now
            book.dataSource = "ai_story"
            book.isDeletedFlag = false
            book.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
            book.bookType = selectedTheme
            book.title = title
            book.chaptersMarkdown = reply.content
            book.fictionalDisclaimer = "包含 AI 创作的虚构故事情节，仅供亲子阅读，不作为真实成长档案。"
            book.isApprovedByParent = false
            try PersistenceController.shared.save(context: viewContext)
            customTopic = ""
        } catch let err as AppError {
            appState.activeError = err
        } catch {
            appState.activeError = .aiServiceFailure(error.localizedDescription)
        }
    }
}
