import Charts
import CoreData
import SwiftUI

// MARK: - 兴趣技能树（无孩子间排名）
struct SkillTreeView: View {
    @Environment(\.managedObjectContext) private var viewContext
    let child: ChildProfile
    @State private var showAdd = false

    @FetchRequest private var skills: FetchedResults<SkillRecord>

    init(child: ChildProfile) {
        self.child = child
        _skills = FetchRequest<SkillRecord>(
            entity: SkillRecord.entity(),
            sortDescriptors: [NSSortDescriptor(key: "eventDate", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        List {
            Section {
                Text("记录孩子自身兴趣变化与阶段成果，仅作纵向成长记录，不作任何孩子间横向排名。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("兴趣技能树") {
                if skills.isEmpty {
                    Text("暂无技能记录").foregroundStyle(.secondary)
                } else {
                    ForEach(skills) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("[\(item.category)] \(item.skillName)")
                                    .font(.headline)
                                Spacer()
                                Text(item.stage)
                                    .font(.caption)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2)
                                    .background(MimiTheme.secondary.opacity(0.15))
                                    .foregroundStyle(MimiTheme.secondary)
                                    .clipShape(Capsule())
                            }
                            if let note = item.progressNote, !note.isEmpty {
                                Text(note).font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete { offsets in
                        for idx in offsets {
                            skills[idx].isDeletedFlag = true
                            skills[idx].deletedAt = Date()
                        }
                        try? PersistenceController.shared.save(context: viewContext)
                    }
                }
            }
        }
        .navigationTitle("兴趣技能树")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            AddSkillSheet(child: child)
        }
    }
}

private struct AddSkillSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    @State private var category = "运动"
    @State private var skillName = ""
    @State private var stage = "萌芽期"
    @State private var progressNote = ""

    private let categories = ["运动", "音乐", "绘画", "阅读", "语言", "手工", "编程", "科学", "生活技能"]
    private let stages = ["萌芽期", "探索中", "熟练掌握", "热爱坚持"]

    var body: some View {
        NavigationStack {
            Form {
                Picker("分类", selection: $category) {
                    ForEach(categories, id: \.self) { Text($0) }
                }
                TextField("技能名称（如 游泳、素描）", text: $skillName)
                Picker("当前阶段", selection: $stage) {
                    ForEach(stages, id: \.self) { Text($0) }
                }
                TextField("阶段成果 / 兴趣变化", text: $progressNote)
            }
            .navigationTitle("新增技能记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let trimmed = skillName.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else {
                            appState.activeError = .validationFailure("请输入技能名称")
                            return
                        }
                        let now = Date()
                        let rec = SkillRecord(context: viewContext)
                        rec.id = UUID()
                        rec.childId = child.id
                        rec.createdAt = now
                        rec.updatedAt = now
                        rec.eventDate = now
                        rec.dataSource = "manual"
                        rec.isDeletedFlag = false
                        rec.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
                        rec.category = category
                        rec.skillName = trimmed
                        rec.stage = stage
                        rec.progressNote = progressNote.isEmpty ? nil : progressNote
                        try? PersistenceController.shared.save(context: viewContext)
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - 生活习惯（正向鼓励，无羞辱惩罚）
struct HabitsView: View {
    @Environment(\.managedObjectContext) private var viewContext
    let child: ChildProfile
    @State private var showAdd = false

    @FetchRequest private var habits: FetchedResults<HabitRecord>

    init(child: ChildProfile) {
        self.child = child
        _habits = FetchRequest<HabitRecord>(
            entity: HabitRecord.entity(),
            sortDescriptors: [NSSortDescriptor(key: "eventDate", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        List {
            if !habits.isEmpty {
                Section("习惯打卡趋势") {
                    let grouped = Dictionary(grouping: habits, by: \.habitType)
                    Chart {
                        ForEach(Array(grouped.keys.sorted()), id: \.self) { key in
                            BarMark(
                                x: .value("习惯", key),
                                y: .value("次数", grouped[key]?.count ?? 0)
                            )
                            .foregroundStyle(MimiTheme.secondary)
                        }
                    }
                    .frame(height: 160)
                }
            }

            Section("习惯记录") {
                if habits.isEmpty {
                    Text("暂无习惯记录，点击 + 正向记录宝宝的好习惯").foregroundStyle(.secondary)
                } else {
                    ForEach(habits) { item in
                        HStack {
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundStyle(MimiTheme.secondary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.habitType).font(.headline)
                                if let notes = item.notes, !notes.isEmpty {
                                    Text(notes).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            Text(item.eventDate.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .onDelete { offsets in
                        for idx in offsets {
                            habits[idx].isDeletedFlag = true
                            habits[idx].deletedAt = Date()
                        }
                        try? PersistenceController.shared.save(context: viewContext)
                    }
                }
            }
        }
        .navigationTitle("生活习惯")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            AddHabitSheet(child: child)
        }
    }
}

private struct AddHabitSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext

    let child: ChildProfile
    @State private var habitType = "阅读"
    @State private var notes = ""
    @State private var eventDate = Date()

    private let types = ["睡眠", "阅读", "刷牙", "运动", "整理玩具", "穿衣", "饮食", "自理能力"]

    var body: some View {
        NavigationStack {
            Form {
                Picker("习惯类型", selection: $habitType) {
                    ForEach(types, id: \.self) { Text($0) }
                }
                DatePicker("日期", selection: $eventDate, displayedComponents: .date)
                TextField("鼓励与观察备注", text: $notes)
            }
            .navigationTitle("记录好习惯")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let now = Date()
                        let rec = HabitRecord(context: viewContext)
                        rec.id = UUID()
                        rec.childId = child.id
                        rec.createdAt = now
                        rec.updatedAt = now
                        rec.eventDate = eventDate
                        rec.dataSource = "manual"
                        rec.isDeletedFlag = false
                        rec.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
                        rec.habitType = habitType
                        rec.isCompleted = true
                        rec.streakDays = 1
                        rec.notes = notes.isEmpty ? nil : notes
                        try? PersistenceController.shared.save(context: viewContext)
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - 全局搜索与真实统计
struct GlobalSearchStatsView: View {
    @Environment(\.managedObjectContext) private var viewContext
    let child: ChildProfile

    @State private var query = ""
    @State private var selectedCategory: String?

    private let categories = ["成长日记", "学习成长", "健康档案", "生活成长", "里程碑", "情绪观察", "声音档案", "足迹旅行"]

    var body: some View {
        let results = SearchService.search(query: query, categoryFilter: selectedCategory, childId: child.id, context: viewContext)
        let stats = SearchService.categoryStats(childId: child.id, context: viewContext)

        List {
            if query.isEmpty && selectedCategory == nil {
                Section("真实记录分布统计") {
                    Chart(stats) { item in
                        BarMark(
                            x: .value("分类", item.category),
                            y: .value("数量", item.count)
                        )
                        .foregroundStyle(MimiTheme.primary)
                    }
                    .frame(height: 180)
                }
            }

            Section("分类筛选") {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        FilterChip(title: "全部", isSelected: selectedCategory == nil) {
                            selectedCategory = nil
                        }
                        ForEach(categories, id: \.self) { cat in
                            FilterChip(title: cat, isSelected: selectedCategory == cat) {
                                selectedCategory = (selectedCategory == cat) ? nil : cat
                            }
                        }
                    }
                }
            }

            Section("搜索结果（\(results.count) 条）") {
                if results.isEmpty {
                    Text("没有找到匹配的记录")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(results) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(item.category)
                                    .font(.caption.bold())
                                    .foregroundStyle(MimiTheme.primary)
                                Spacer()
                                Text(item.eventDate.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Text(item.title).font(.headline)
                            if !item.snippet.isEmpty {
                                Text(item.snippet)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .searchable(text: $query, prompt: "搜索日期、关键词、事件、人物、地点")
        .navigationTitle("搜索与统计")
    }
}

private struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.medium))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? MimiTheme.primary : MimiTheme.subtleFill)
                .foregroundStyle(isSelected ? .white : .primary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
