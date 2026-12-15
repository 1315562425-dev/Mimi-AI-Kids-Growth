import CoreData
import SwiftUI

// MARK: - 父母私人日记（权限隔离，默认不参与 AI 处理）
struct ParentDiaryView: View {
    @Environment(\.managedObjectContext) private var viewContext
    let child: ChildProfile
    @State private var showAdd = false

    @FetchRequest private var diaries: FetchedResults<ParentDiary>

    init(child: ChildProfile) {
        self.child = child
        _diaries = FetchRequest<ParentDiary>(
            entity: ParentDiary.entity(),
            sortDescriptors: [NSSortDescriptor(key: "eventDate", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        let activeMember = PermissionService.currentActiveMember(context: viewContext)
        let visibleDiaries = diaries.filter { PermissionService.canViewParentDiary($0, member: activeMember) }

        List {
            Section {
                Text("私人日记默认不参与 AI 处理，并严格按可见性权限（仅自己可见 / 父母共享 / 未来交给孩子）隔离。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("日记列表 (\(visibleDiaries.count))") {
                if visibleDiaries.isEmpty {
                    Text("当前身份下暂无可见的父母私人日记")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(visibleDiaries) { diary in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(diary.title).font(.headline)
                                Spacer()
                                Text(diary.visibility)
                                    .font(.caption.bold())
                                    .foregroundStyle(MimiTheme.softPurple)
                            }
                            Text("作者：\(diary.authorRole) · \(diary.eventDate.formatted(date: .abbreviated, time: .omitted))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(diary.content).font(.subheadline)
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete { offsets in
                        for idx in offsets {
                            visibleDiaries[idx].isDeletedFlag = true
                            visibleDiaries[idx].deletedAt = Date()
                        }
                        try? PersistenceController.shared.save(context: viewContext)
                    }
                }
            }
        }
        .navigationTitle("父母私人日记")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            AddParentDiarySheet(child: child, activeMember: activeMember)
        }
    }
}

private struct AddParentDiarySheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    let activeMember: FamilyMember?
    @State private var authorRole = "妈妈"
    @State private var title = ""
    @State private var content = ""
    @State private var visibility = "仅自己可见"

    private let visibilities = ["仅自己可见", "父母共享", "未来交给孩子"]

    var body: some View {
        NavigationStack {
            Form {
                Picker("作者身份", selection: $authorRole) {
                    Text("爸爸").tag("爸爸")
                    Text("妈妈").tag("妈妈")
                }
                .pickerStyle(.segmented)

                Picker("可见权限", selection: $visibility) {
                    ForEach(visibilities, id: \.self) { Text($0) }
                }

                TextField("标题", text: $title)
                TextEditor(text: $content).frame(minHeight: 140)
            }
            .navigationTitle("写给孩子的私人日记")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        guard !title.isEmpty, !content.isEmpty else {
                            appState.activeError = .validationFailure("请填写标题与内容")
                            return
                        }
                        let now = Date()
                        let diary = ParentDiary(context: viewContext)
                        diary.id = UUID()
                        diary.childId = child.id
                        diary.authorMemberId = activeMember?.id
                        diary.createdAt = now
                        diary.updatedAt = now
                        diary.eventDate = now
                        diary.dataSource = "manual"
                        diary.isDeletedFlag = false
                        diary.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
                        diary.authorRole = activeMember?.role ?? authorRole
                        diary.title = title
                        diary.content = content
                        diary.visibility = visibility
                        diary.allowAIProcessing = false
                        try? PersistenceController.shared.save(context: viewContext)
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - 时间胶囊（支持十/十二/十五/十八/二十岁及自定义日期，离线可查看）
struct TimeCapsuleView: View {
    @Environment(\.managedObjectContext) private var viewContext
    let child: ChildProfile
    @State private var showAdd = false
    @State private var previewCapsule: TimeCapsule?

    @FetchRequest private var capsules: FetchedResults<TimeCapsule>

    init(child: ChildProfile) {
        self.child = child
        _capsules = FetchRequest<TimeCapsule>(
            entity: TimeCapsule.entity(),
            sortDescriptors: [NSSortDescriptor(key: "unlockDate", ascending: true)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        let activeMember = PermissionService.currentActiveMember(context: viewContext)
        let visibleCapsules = capsules.filter { PermissionService.canViewTimeCapsule($0, member: activeMember) }

        List {
            Section {
                Text("给未来孩子的信，完全离线保存，不依赖 AI 或网络。到达开启日期时将发送本地通知提醒。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("时间胶囊列表 (\(visibleCapsules.count))") {
                if visibleCapsules.isEmpty {
                    Text("当前身份下暂无时间胶囊").foregroundStyle(.secondary)
                } else {
                    ForEach(visibleCapsules) { cap in
                        Button {
                            previewCapsule = cap
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Image(systemName: cap.isPrivate ? "lock.fill" : "envelope.fill")
                                        .foregroundStyle(MimiTheme.accentGold)
                                    Text(cap.title).font(.headline)
                                    Spacer()
                                    Text("\(cap.targetAgeYears)岁开启")
                                        .font(.caption.bold())
                                        .foregroundStyle(MimiTheme.primary)
                                }
                                Text("寄信人：\(cap.authorRole) · 解锁日期：\(cap.unlockDate.formatted(date: .abbreviated, time: .omitted))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)
                    }
                    .onDelete { offsets in
                        for idx in offsets {
                            let cap = visibleCapsules[idx]
                            NotificationService.cancelReminder(id: "capsule_\(cap.id.uuidString)")
                            cap.isDeletedFlag = true
                            cap.deletedAt = Date()
                        }
                        try? PersistenceController.shared.save(context: viewContext)
                    }
                }
            }
        }
        .navigationTitle("时间胶囊")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            AddTimeCapsuleSheet(child: child, activeMember: activeMember)
        }
        .sheet(item: $previewCapsule) { cap in
            TimeCapsuleDetailSheet(capsule: cap)
        }
        .onAppear {
            // 2.0：每次打开页面主动检查到期状态，不依赖手机系统通知
            let now = Date()
            var changed = false
            for cap in capsules where !cap.isUnlocked && cap.unlockDate <= now {
                cap.isUnlocked = true
                cap.updatedAt = now
                changed = true
            }
            if changed {
                try? PersistenceController.shared.save(context: viewContext)
            }
        }
    }
}

private struct TimeCapsuleDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @ObservedObject var capsule: TimeCapsule
    @State private var reflection = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("信件信息") {
                    Text(capsule.title).font(.title3.bold())
                    Text("写信人：\(capsule.authorRole) · 目标年龄：\(capsule.targetAgeYears) 岁")
                        .font(.caption).foregroundStyle(.secondary)
                    Text("解锁状态：\(capsule.isUnlocked ? "已到期开启" : "未到期（\(capsule.unlockDate.formatted(date: .abbreviated, time: .omitted))）")")
                        .font(.caption)
                        .foregroundStyle(capsule.isUnlocked ? MimiTheme.secondary : MimiTheme.accentGold)
                }
                Section("信件正文") {
                    Text(capsule.letterContent)
                        .font(.body)
                }
                if capsule.isUnlocked {
                    Section("开启后的纪念感悟") {
                        TextEditor(text: $reflection).frame(minHeight: 80)
                        Button("保存阅读纪念") {
                            capsule.readReflection = reflection.isEmpty ? nil : reflection
                            capsule.updatedAt = Date()
                            try? PersistenceController.shared.save(context: viewContext)
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle("时间胶囊")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("关闭") { dismiss() } }
            }
            .onAppear {
                reflection = capsule.readReflection ?? ""
            }
        }
    }
}

private struct AddTimeCapsuleSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    let activeMember: FamilyMember?
    @State private var targetAgeYears = 18
    @State private var unlockDate = Date()
    @State private var authorRole = "妈妈"
    @State private var isPrivate = true
    @State private var title = ""
    @State private var letterContent = ""

    private let ageOptions = [10, 12, 15, 18, 20]

    var body: some View {
        NavigationStack {
            Form {
                Picker("写信人", selection: $authorRole) {
                    Text("爸爸").tag("爸爸")
                    Text("妈妈").tag("妈妈")
                }
                .pickerStyle(.segmented)

                Picker("开启年龄", selection: $targetAgeYears) {
                    ForEach(ageOptions, id: \.self) { age in
                        Text("\(age) 岁").tag(age)
                    }
                }
                .onChange(of: targetAgeYears) { age in
                    unlockDate = Calendar.current.date(byAdding: .year, value: age, to: child.birthday) ?? Date()
                }

                DatePicker("自定义开启日期", selection: $unlockDate, displayedComponents: .date)
                Toggle("私人信件（仅写信人可见）", isOn: $isPrivate)
                TextField("信件标题", text: $title)
                TextEditor(text: $letterContent).frame(minHeight: 140)
            }
            .navigationTitle("创建未来时间胶囊")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("封存") {
                        guard !title.isEmpty, !letterContent.isEmpty else {
                            appState.activeError = .validationFailure("请填写信件标题与正文")
                            return
                        }
                        let now = Date()
                        let cap = TimeCapsule(context: viewContext)
                        cap.id = UUID()
                        cap.childId = child.id
                        cap.authorMemberId = activeMember?.id
                        cap.createdAt = now
                        cap.updatedAt = now
                        cap.eventDate = now
                        cap.dataSource = "manual"
                        cap.isDeletedFlag = false
                        cap.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
                        cap.authorRole = activeMember?.role ?? authorRole
                        cap.title = title
                        cap.letterContent = letterContent
                        cap.targetAgeYears = Int32(targetAgeYears)
                        cap.unlockDate = unlockDate
                        cap.isPrivate = isPrivate
                        cap.isUnlocked = unlockDate <= now

                        try? PersistenceController.shared.save(context: viewContext)
                        Task {
                            _ = await NotificationService.requestAuthorization()
                            await NotificationService.scheduleReminder(
                                id: "capsule_\(cap.id.uuidString)",
                                title: "时间胶囊开启提醒",
                                body: "给\(child.name)\(targetAgeYears)岁的信「\(title)」已到开启日期。",
                                date: unlockDate
                            )
                        }
                        appState.showToast("时间胶囊已封存")
                        dismiss()
                    }
                }
            }
            .onAppear {
                unlockDate = Calendar.current.date(byAdding: .year, value: targetAgeYears, to: child.birthday) ?? Date()
            }
        }
    }
}
