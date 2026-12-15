import CoreData
import SwiftUI

/// 2.0 AI 亲子活动管家：生成适龄活动推荐、加入家庭计划、标记完成并记录感受
struct AIActivityPlannerView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState
    let child: ChildProfile

    @State private var category = "周末亲子活动"
    @State private var availableMinutes = 60
    @State private var aiSuggestions = ""
    @State private var isLoading = false

    @FetchRequest private var plannedActivities: FetchedResults<ReminderRecord>

    private let categories = ["周末亲子活动", "亲子游戏", "绘本阅读", "科学小实验", "户外活动", "语言游戏", "手工活动", "亲子运动"]

    init(child: ChildProfile) {
        self.child = child
        _plannedActivities = FetchRequest<ReminderRecord>(
            entity: ReminderRecord.entity(),
            sortDescriptors: [NSSortDescriptor(key: "dueDate", ascending: true)],
            predicate: NSPredicate(format: "childId == %@ AND reminderType == '亲子活动' AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        List {
            Section("定制适龄亲子活动") {
                Picker("活动类型", selection: $category) {
                    ForEach(categories, id: \.self) { Text($0) }
                }
                Stepper("可用时间：\(availableMinutes) 分钟", value: $availableMinutes, in: 15...240, step: 15)
                Button(isLoading ? "正在生成建议..." : "生成 AI 活动方案") {
                    Task { await fetchActivitySuggestion() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isLoading)
            }

            if !aiSuggestions.isEmpty {
                Section("AI 推荐方案") {
                    Text(aiSuggestions).font(.subheadline)
                    Button("加入本周家庭计划") {
                        addToPlan(title: "\(category)（\(availableMinutes)分钟）", detail: aiSuggestions)
                    }
                    .buttonStyle(.bordered)
                }
            }

            Section("家庭活动计划 (\(plannedActivities.count))") {
                if plannedActivities.isEmpty {
                    Text("暂无已加入计划的亲子活动").foregroundStyle(.secondary)
                } else {
                    ForEach(plannedActivities) { act in
                        HStack {
                            Button {
                                act.isCompleted.toggle()
                                act.updatedAt = Date()
                                try? PersistenceController.shared.save(context: viewContext)
                            } label: {
                                Image(systemName: act.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(act.isCompleted ? MimiTheme.secondary : .secondary)
                            }
                            .buttonStyle(.plain)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(act.title).font(.subheadline.weight(.medium))
                                Text(act.body).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                            }
                        }
                    }
                    .onDelete { offsets in
                        for idx in offsets {
                            plannedActivities[idx].isDeletedFlag = true
                            plannedActivities[idx].deletedAt = Date()
                        }
                        try? PersistenceController.shared.save(context: viewContext)
                    }
                }
            }
        }
        .navigationTitle("AI 亲子活动管家")
    }

    private func fetchActivitySuggestion() async {
        isLoading = true
        defer { isLoading = false }
        let systemPrompt = "你是儿童早期教育与亲子活动规划师。请结合宝宝年龄（\(child.formattedAge)）与家长可用时间（\(availableMinutes)分钟），推荐 1-2 个安全、可执行、温馨的「\(category)」，包含准备材料与互动步骤。"
        do {
            let reply = try await AIService.shared.sendChatCompletion(
                systemPrompt: systemPrompt,
                userPrompt: "请为 \(child.name)（\(child.formattedAge)）推荐适龄的\(category)。",
                context: viewContext,
                maxTokens: 700
            )
            aiSuggestions = reply.content
        } catch let err as AppError {
            appState.activeError = err
        } catch {
            appState.activeError = .aiServiceFailure(error.localizedDescription)
        }
    }

    private func addToPlan(title: String, detail: String) {
        let now = Date()
        let rec = ReminderRecord(context: viewContext)
        rec.id = UUID()
        rec.childId = child.id
        rec.createdAt = now
        rec.updatedAt = now
        rec.eventDate = now
        rec.dataSource = "ai_activity"
        rec.isDeletedFlag = false
        rec.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
        rec.reminderType = "亲子活动"
        rec.title = title
        rec.body = detail
        rec.dueDate = now
        rec.isCompleted = false
        try? PersistenceController.shared.save(context: viewContext)
        appState.triggerRefresh()
        appState.showToast("已加入家庭活动计划")
    }
}
