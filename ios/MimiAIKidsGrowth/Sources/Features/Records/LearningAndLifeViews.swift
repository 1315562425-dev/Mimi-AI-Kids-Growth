import CoreData
import SwiftUI

// MARK: - 学习成长
struct LearningGrowthView: View {
    @Environment(\.managedObjectContext) private var viewContext
    let child: ChildProfile
    @State private var showAdd = false

    @FetchRequest private var records: FetchedResults<LearningRecord>

    init(child: ChildProfile) {
        self.child = child
        _records = FetchRequest<LearningRecord>(
            entity: LearningRecord.entity(),
            sortDescriptors: [NSSortDescriptor(key: "eventDate", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        List {
            if records.isEmpty {
                Text("暂无学习成长记录，点击右上角 + 添加")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(records) { item in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(item.category)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(MimiTheme.softBlue.opacity(0.15))
                                .foregroundStyle(MimiTheme.softBlue)
                                .clipShape(Capsule())
                            Text(item.title)
                                .font(.headline)
                            Spacer()
                            Text(item.eventDate.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if !item.learningContent.isEmpty {
                            Text(item.learningContent)
                                .font(.subheadline)
                        }
                        if let obs = item.parentObservation, !obs.isEmpty {
                            Text("家长观察：\(obs)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        RecordMediaStripView(child: child, entityName: "LearningRecord", recordId: item.id)
                    }
                    .padding(.vertical, 4)
                }
                .onDelete { offsets in
                    for idx in offsets {
                        records[idx].isDeletedFlag = true
                        records[idx].deletedAt = Date()
                    }
                    try? PersistenceController.shared.save(context: viewContext)
                }
            }
        }
        .navigationTitle("学习成长")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            AddLearningSheet(child: child)
        }
    }
}

private struct AddLearningSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    @State private var category = "阅读"
    @State private var title = ""
    @State private var content = ""
    @State private var performance = ""
    @State private var observation = ""
    @State private var eventDate = Date()

    private let categories = ["识字", "阅读", "数学", "语言", "英语", "记忆表现", "专注表现", "逻辑观察", "动手能力", "绘画", "音乐", "手工", "编程", "科学探索", "学校表现", "学习成果"]

    var body: some View {
        NavigationStack {
            Form {
                Picker("学习领域", selection: $category) {
                    ForEach(categories, id: \.self) { Text($0) }
                }
                DatePicker("日期", selection: $eventDate, displayedComponents: .date)
                TextField("标题", text: $title)
                TextField("学习内容", text: $content)
                TextField("表现情况", text: $performance)
                TextField("家长观察（客观记录）", text: $observation)
            }
            .navigationTitle("新增学习记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else {
                            appState.activeError = .validationFailure("请输入标题")
                            return
                        }
                        let now = Date()
                        let rec = LearningRecord(context: viewContext)
                        rec.id = UUID()
                        rec.childId = child.id
                        rec.createdAt = now
                        rec.updatedAt = now
                        rec.eventDate = eventDate
                        rec.dataSource = "manual"
                        rec.isDeletedFlag = false
                        rec.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
                        rec.category = category
                        rec.title = trimmed
                        rec.learningContent = content
                        rec.performance = performance.isEmpty ? nil : performance
                        rec.parentObservation = observation.isEmpty ? nil : observation
                        try? PersistenceController.shared.save(context: viewContext)
                        appState.triggerRefresh()
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - 生活成长
struct LifeEventsView: View {
    @Environment(\.managedObjectContext) private var viewContext
    let child: ChildProfile
    @State private var showAdd = false

    @FetchRequest private var events: FetchedResults<LifeEvent>

    init(child: ChildProfile) {
        self.child = child
        _events = FetchRequest<LifeEvent>(
            entity: LifeEvent.entity(),
            sortDescriptors: [NSSortDescriptor(key: "eventDate", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        List {
            if events.isEmpty {
                Text("暂无生活成长记录").foregroundStyle(.secondary)
            } else {
                ForEach(events) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            if item.isFirstTime {
                                Text("第一次")
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(MimiTheme.accentGold.opacity(0.2))
                                    .foregroundStyle(MimiTheme.accentGold)
                                    .clipShape(Capsule())
                            }
                            Text(item.title).font(.headline)
                            Spacer()
                            Text(item.eventDate.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Text("[\(item.category)] \(item.detail)")
                            .font(.subheadline)
                        if let place = item.locationName, !place.isEmpty {
                            Text("地点：\(place) · 参与：\(item.participants ?? "家人")")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        RecordMediaStripView(child: child, entityName: "LifeEvent", recordId: item.id)
                    }
                    .padding(.vertical, 4)
                }
                .onDelete { offsets in
                    for idx in offsets {
                        events[idx].isDeletedFlag = true
                        events[idx].deletedAt = Date()
                    }
                    try? PersistenceController.shared.save(context: viewContext)
                }
            }
        }
        .navigationTitle("生活成长")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            AddLifeEventSheet(child: child)
        }
    }
}

private struct AddLifeEventSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    @State private var category = "第一次做某事"
    @State private var title = ""
    @State private var detail = ""
    @State private var location = ""
    @State private var participants = ""
    @State private var isFirstTime = false
    @State private var eventDate = Date()

    private let categories = ["第一次做某事", "独立完成任务", "骑自行车", "游泳", "旅行", "入园", "表演", "交友", "自理能力", "家庭事件"]

    var body: some View {
        NavigationStack {
            Form {
                Picker("分类", selection: $category) {
                    ForEach(categories, id: \.self) { Text($0) }
                }
                Toggle("标记为「人生第一次」", isOn: $isFirstTime)
                DatePicker("日期", selection: $eventDate, displayedComponents: .date)
                TextField("事件标题", text: $title)
                TextField("事件详情", text: $detail)
                TextField("地点（可选）", text: $location)
                TextField("参与人物", text: $participants)
            }
            .navigationTitle("新增生活成长")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else {
                            appState.activeError = .validationFailure("请输入标题")
                            return
                        }
                        let now = Date()
                        let ev = LifeEvent(context: viewContext)
                        ev.id = UUID()
                        ev.childId = child.id
                        ev.createdAt = now
                        ev.updatedAt = now
                        ev.eventDate = eventDate
                        ev.dataSource = "manual"
                        ev.isDeletedFlag = false
                        ev.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
                        ev.category = category
                        ev.title = trimmed
                        ev.detail = detail
                        ev.locationName = location.isEmpty ? nil : location
                        ev.participants = participants.isEmpty ? nil : participants
                        ev.isFirstTime = isFirstTime
                        try? PersistenceController.shared.save(context: viewContext)
                        appState.triggerRefresh()
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - 成长里程碑
struct MilestonesView: View {
    @Environment(\.managedObjectContext) private var viewContext
    let child: ChildProfile
    @State private var showAdd = false

    @FetchRequest private var milestones: FetchedResults<MilestoneRecord>

    init(child: ChildProfile) {
        self.child = child
        _milestones = FetchRequest<MilestoneRecord>(
            entity: MilestoneRecord.entity(),
            sortDescriptors: [NSSortDescriptor(key: "eventDate", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        List {
            if milestones.isEmpty {
                Text("暂无里程碑，点击 + 记录宝宝的重要时刻").foregroundStyle(.secondary)
            } else {
                ForEach(milestones) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Image(systemName: "flag.fill").foregroundStyle(MimiTheme.accentGold)
                            Text(item.title).font(.headline)
                            Spacer()
                            Text(item.eventDate.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        if let ageDesc = item.ageDescription {
                            Text("当时年龄：\(ageDesc)")
                                .font(.caption).foregroundStyle(MimiTheme.primary)
                        }
                        if let detail = item.detail, !detail.isEmpty {
                            Text(detail).font(.subheadline)
                        }
                        RecordMediaStripView(child: child, entityName: "MilestoneRecord", recordId: item.id)
                    }
                    .padding(.vertical, 4)
                }
                .onDelete { offsets in
                    for idx in offsets {
                        milestones[idx].isDeletedFlag = true
                        milestones[idx].deletedAt = Date()
                    }
                    try? PersistenceController.shared.save(context: viewContext)
                }
            }
        }
        .navigationTitle("成长里程碑")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            AddMilestoneSheet(child: child)
        }
    }
}

private struct AddMilestoneSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    @State private var selectedPreset = "第一次叫爸爸妈妈"
    @State private var customTitle = ""
    @State private var detail = ""
    @State private var eventDate = Date()

    private let presets = ["出生", "第一次叫爸爸妈妈", "第一次走路", "第一次说话", "第一次上幼儿园", "第一次独立完成任务", "第一次旅行", "获得奖项", "学会新技能", "自定义里程碑"]

    var body: some View {
        NavigationStack {
            Form {
                Picker("里程碑类型", selection: $selectedPreset) {
                    ForEach(presets, id: \.self) { Text($0) }
                }
                if selectedPreset == "自定义里程碑" {
                    TextField("自定义标题", text: $customTitle)
                }
                DatePicker("发生日期", selection: $eventDate, displayedComponents: .date)
                TextField("详细描述", text: $detail)
            }
            .navigationTitle("新增里程碑")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let finalTitle = selectedPreset == "自定义里程碑" ? customTitle.trimmingCharacters(in: .whitespacesAndNewlines) : selectedPreset
                        guard !finalTitle.isEmpty else {
                            appState.activeError = .validationFailure("请输入里程碑标题")
                            return
                        }
                        let now = Date()
                        let m = MilestoneRecord(context: viewContext)
                        m.id = UUID()
                        m.childId = child.id
                        m.createdAt = now
                        m.updatedAt = now
                        m.eventDate = eventDate
                        m.dataSource = "manual"
                        m.isDeletedFlag = false
                        m.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
                        m.title = finalTitle
                        m.category = selectedPreset == "自定义里程碑" ? "自定义" : "标准里程碑"
                        m.detail = detail.isEmpty ? nil : detail
                        m.isCustom = (selectedPreset == "自定义里程碑")
                        m.ageDescription = child.formattedAge
                        try? PersistenceController.shared.save(context: viewContext)
                        appState.triggerRefresh()
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - 性格与情绪观察
struct EmotionObservationView: View {
    @Environment(\.managedObjectContext) private var viewContext
    let child: ChildProfile
    @State private var showAdd = false

    @FetchRequest private var items: FetchedResults<EmotionObservation>

    init(child: ChildProfile) {
        self.child = child
        _items = FetchRequest<EmotionObservation>(
            entity: EmotionObservation.entity(),
            sortDescriptors: [NSSortDescriptor(key: "eventDate", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        List {
            Section {
                Text("记录原则：严格区分「客观发生事件」与「家长主观观察」，不给孩子贴固定标签，不作心理诊断。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("情绪与互动观察") {
                if items.isEmpty {
                    Text("暂无观察记录").foregroundStyle(.secondary)
                } else {
                    ForEach(items) { item in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(item.emotionType).font(.headline)
                                Spacer()
                                Text(item.eventDate.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Text("客观事件：\(item.objectiveEvent)")
                                .font(.subheadline)
                            if let subjective = item.parentSubjectiveNote, !subjective.isEmpty {
                                Text("家长主观观察：\(subjective)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete { offsets in
                        for idx in offsets {
                            items[idx].isDeletedFlag = true
                            items[idx].deletedAt = Date()
                        }
                        try? PersistenceController.shared.save(context: viewContext)
                    }
                }
            }
        }
        .navigationTitle("性格与情绪观察")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            AddEmotionSheet(child: child)
        }
    }
}

private struct AddEmotionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    @State private var emotionType = "开心"
    @State private var objectiveEvent = ""
    @State private var triggerReason = ""
    @State private var parentInteraction = ""
    @State private var peerInteraction = ""
    @State private var subjectiveNote = ""
    @State private var eventDate = Date()

    private let emotions = ["开心", "兴奋", "专注", "害怕", "生气", "委屈", "安静内省", "情绪变化"]

    var body: some View {
        NavigationStack {
            Form {
                Picker("情绪表现", selection: $emotionType) {
                    ForEach(emotions, id: \.self) { Text($0) }
                }
                DatePicker("日期", selection: $eventDate, displayedComponents: .date)
                Section("客观记录") {
                    TextField("客观发生了什么（必填）", text: $objectiveEvent)
                    TextField("可能触发原因", text: $triggerReason)
                    TextField("与父母互动情况", text: $parentInteraction)
                    TextField("与同伴互动情况", text: $peerInteraction)
                }
                Section("家长主观感受（非固定标签）") {
                    TextField("家长主观观察", text: $subjectiveNote)
                }
            }
            .navigationTitle("新增情绪观察")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let trimmed = objectiveEvent.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else {
                            appState.activeError = .validationFailure("请填写客观事件")
                            return
                        }
                        let now = Date()
                        let obs = EmotionObservation(context: viewContext)
                        obs.id = UUID()
                        obs.childId = child.id
                        obs.createdAt = now
                        obs.updatedAt = now
                        obs.eventDate = eventDate
                        obs.dataSource = "manual"
                        obs.isDeletedFlag = false
                        obs.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
                        obs.emotionType = emotionType
                        obs.objectiveEvent = trimmed
                        obs.triggerReason = triggerReason.isEmpty ? nil : triggerReason
                        obs.parentInteraction = parentInteraction.isEmpty ? nil : parentInteraction
                        obs.peerInteraction = peerInteraction.isEmpty ? nil : peerInteraction
                        obs.parentSubjectiveNote = subjectiveNote.isEmpty ? nil : subjectiveNote
                        try? PersistenceController.shared.save(context: viewContext)
                        dismiss()
                    }
                }
            }
        }
    }
}
