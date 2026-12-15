import CoreData
import SwiftUI

/// AI 自动整理：先生成待确认草稿 (AITask)，绝不未经确认覆盖原始记录
struct AIAutoOrganizeView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState
    let child: ChildProfile

    @State private var rawInput = ""
    @State private var isProcessing = false

    @FetchRequest private var tasks: FetchedResults<AITask>

    init(child: ChildProfile) {
        self.child = child
        _tasks = FetchRequest<AITask>(
            entity: AITask.entity(),
            sortDescriptors: [NSSortDescriptor(key: "createdAt", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        List {
            Section("输入待整理内容（文字、语音转写或媒体说明）") {
                TextEditor(text: $rawInput)
                    .frame(minHeight: 90)
                Button(isProcessing ? "AI 整理中..." : "生成待确认草稿") {
                    Task { await generateDraft() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(rawInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isProcessing)
            }

            Section("待确认草稿队列（不会自动覆盖原记录）") {
                if tasks.isEmpty {
                    Text("暂无待确认草稿").foregroundStyle(.secondary)
                } else {
                    ForEach(tasks) { task in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(task.draftTitle ?? "未命名草稿").font(.headline)
                                Spacer()
                                Text(task.status)
                                    .font(.caption.bold())
                                    .foregroundStyle(task.isConfirmedByParent ? MimiTheme.secondary : MimiTheme.accentGold)
                            }
                            if let cat = task.draftCategory {
                                Text("建议分类：\(cat) · 关键词：\(task.draftKeywords ?? "")")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            if let summary = task.draftSummary {
                                Text(summary).font(.subheadline)
                            }
                            if !task.isConfirmedByParent {
                                Button("家长确认并写入成长日记") {
                                    confirmDraft(task)
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete { offsets in
                        for idx in offsets {
                            tasks[idx].isDeletedFlag = true
                            tasks[idx].deletedAt = Date()
                        }
                        try? PersistenceController.shared.save(context: viewContext)
                    }
                }
            }
        }
        .navigationTitle("AI 自动整理")
    }

    private func generateDraft() async {
        let input = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { return }
        isProcessing = true
        defer { isProcessing = false }

        let systemPrompt = """
        请将家长输入的宝宝成长片段整理为结构化草稿，严格返回 JSON 对象：
        {"title":"标题","category":"分类(生活成长/学习成长/健康档案/情绪观察)","keywords":"关键词1,关键词2","summary":"简洁摘要"}
        """
        do {
            let reply = try await AIService.shared.sendChatCompletion(
                systemPrompt: systemPrompt,
                userPrompt: input,
                context: viewContext,
                maxTokens: 400
            )

            let now = Date()
            let task = AITask(context: viewContext)
            task.id = UUID()
            task.childId = child.id
            task.createdAt = now
            task.updatedAt = now
            task.eventDate = now
            task.dataSource = "ai_draft"
            task.isDeletedFlag = false
            task.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
            task.taskType = "自动整理"
            task.status = "待家长确认"
            task.inputSummary = input
            task.isConfirmedByParent = false

            if let jsonData = extractJSON(from: reply.content).data(using: .utf8),
               let dict = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] {
                task.draftTitle = dict["title"] as? String ?? "AI 整理草稿"
                task.draftCategory = dict["category"] as? String ?? "生活成长"
                task.draftKeywords = dict["keywords"] as? String ?? ""
                task.draftSummary = dict["summary"] as? String ?? reply.content
            } else {
                task.draftTitle = "AI 整理草稿"
                task.draftCategory = "生活成长"
                task.draftSummary = reply.content
            }

            try PersistenceController.shared.save(context: viewContext)
            rawInput = ""
            appState.showToast("已生成待确认草稿")
        } catch let err as AppError {
            appState.activeError = err
        } catch {
            appState.activeError = .aiServiceFailure(error.localizedDescription)
        }
    }

    private func confirmDraft(_ task: AITask) {
        let now = Date()
        let diary = GrowthDiary(context: viewContext)
        diary.id = UUID()
        diary.childId = child.id
        diary.createdAt = now
        diary.updatedAt = now
        diary.eventDate = now
        diary.dataSource = "ai_confirmed"
        diary.isDeletedFlag = false
        diary.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
        diary.title = task.draftTitle ?? "成长记录"
        diary.content = task.draftSummary ?? task.inputSummary
        diary.tagsJSON = task.draftKeywords

        task.isConfirmedByParent = true
        task.status = "已确认写入"
        task.updatedAt = now
        try? PersistenceController.shared.save(context: viewContext)
        appState.triggerRefresh()
        appState.showToast("已确认并写入成长日记")
    }

    private func extractJSON(from text: String) -> String {
        guard let start = text.firstIndex(of: "{"),
              let end = text.lastIndex(of: "}") else { return text }
        return String(text[start...end])
    }
}
