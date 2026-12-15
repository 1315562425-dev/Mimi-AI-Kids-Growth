import CoreData
import SwiftUI

/// 2.0 AI 待确认中心：展示原始资料、AI 推荐结果、置信度与理由，支持确认、修改后确认、忽略
struct AIReviewCenterView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState
    let child: ChildProfile

    @State private var editingItem: AIReviewItem?
    @State private var editedTitle = ""
    @State private var editedCategory = ""
    @State private var editedTags = ""

    @FetchRequest private var reviewItems: FetchedResults<AIReviewItem>

    init(child: ChildProfile) {
        self.child = child
        _reviewItems = FetchRequest<AIReviewItem>(
            entity: AIReviewItem.entity(),
            sortDescriptors: [NSSortDescriptor(key: "createdAt", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        let gaps = AIMemoryGapService.scanMemoryGaps(child: child, context: viewContext)

        List {
            if !gaps.isEmpty {
                Section("AI 记忆补全温和提醒") {
                    ForEach(gaps) { gap in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(gap.title).font(.subheadline.weight(.medium))
                            Text(gap.detail).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }

            Section("待家长确认队列 (\(reviewItems.filter { $0.reviewStatus == "待确认" }.count))") {
                if reviewItems.isEmpty {
                    Text("暂无待确认项目。导入资料或执行 AI 整理后，待确认建议会出现在这里。")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(reviewItems) { item in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(item.suggestedTitle).font(.headline)
                                Spacer()
                                Text(item.reviewStatus)
                                    .font(.caption.bold())
                                    .foregroundStyle(item.reviewStatus == "已确认" ? MimiTheme.secondary : MimiTheme.accentGold)
                            }
                            Text("原始资料：\(item.rawContent)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                            Text("推荐分类：\(item.suggestedCategory) · 置信度：\(Int(item.confidenceScore * 100))%")
                                .font(.caption)
                            if let reason = item.reasoning, !reason.isEmpty {
                                Text("处理理由：\(reason)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            if item.reviewStatus == "待确认" {
                                HStack(spacing: 10) {
                                    Button("确认") {
                                        confirmItem(item, title: item.suggestedTitle, category: item.suggestedCategory, tags: item.suggestedTags)
                                    }
                                    .buttonStyle(.borderedProminent)

                                    Button("修改后确认") {
                                        editedTitle = item.suggestedTitle
                                        editedCategory = item.suggestedCategory
                                        editedTags = item.suggestedTags ?? ""
                                        editingItem = item
                                    }
                                    .buttonStyle(.bordered)

                                    Button("忽略", role: .destructive) {
                                        item.reviewStatus = "已忽略"
                                        item.updatedAt = Date()
                                        try? PersistenceController.shared.save(context: viewContext)
                                    }
                                    .buttonStyle(.bordered)
                                }
                                .font(.caption)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationTitle("AI 待确认中心")
        .sheet(item: $editingItem) { item in
            NavigationStack {
                Form {
                    TextField("标题", text: $editedTitle)
                    TextField("分类", text: $editedCategory)
                    TextField("标签", text: $editedTags)
                }
                .navigationTitle("修改后确认")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("取消") { editingItem = nil } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("确认写入") {
                            confirmItem(item, title: editedTitle, category: editedCategory, tags: editedTags)
                            editingItem = nil
                        }
                    }
                }
            }
        }
    }

    private func confirmItem(_ item: AIReviewItem, title: String, category: String, tags: String?) {
        let now = Date()
        let diary = GrowthDiary(context: viewContext)
        diary.id = UUID()
        diary.childId = child.id
        diary.createdAt = now
        diary.updatedAt = now
        diary.eventDate = item.eventDate
        diary.dataSource = "ai_review_confirmed"
        diary.isDeletedFlag = false
        diary.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
        diary.title = title
        diary.content = item.rawContent
        diary.tagsJSON = tags

        item.reviewStatus = "已确认"
        item.updatedAt = now
        try? PersistenceController.shared.save(context: viewContext)
        appState.triggerRefresh()
        appState.showToast("已确认并写入成长档案")
    }
}
