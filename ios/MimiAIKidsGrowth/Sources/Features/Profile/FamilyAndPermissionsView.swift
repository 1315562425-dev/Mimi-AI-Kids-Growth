import CoreData
import SwiftUI

// MARK: - 家庭成员、角色切换与权限管理
struct FamilyManagementView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState
    @State private var showAddMember = false
    @State private var activeMemberId: UUID?

    @FetchRequest(
        entity: FamilyMember.entity(),
        sortDescriptors: [NSSortDescriptor(key: "createdAt", ascending: true)],
        predicate: NSPredicate(format: "isDeletedFlag == NO")
    ) private var members: FetchedResults<FamilyMember>

    var body: some View {
        List {
            Section {
                Text("当前模式：单设备本地家庭权限隔离。未开启云同步服务前，所有数据仅保存在本设备，绝不将本地备份误称为云同步。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("当前操作身份（用于验证权限隔离）") {
                Picker("切换家庭成员身份", selection: Binding(
                    get: { activeMemberId ?? UUID() },
                    set: { newId in
                        if members.contains(where: { $0.id == newId }) {
                            activeMemberId = newId
                            let settings = PersistenceController.shared.ensureAppSettings()
                            settings.activeMemberId = newId
                            try? PersistenceController.shared.save(context: viewContext)
                            appState.triggerRefresh()
                        }
                    }
                )) {
                    ForEach(members.filter { !$0.isRevoked }) { m in
                        Text("\(m.name) (\(m.role))").tag(m.id)
                    }
                }
            }

            Section("家庭成员与权限 (\(members.count))") {
                if members.isEmpty {
                    Text("暂无家庭成员账号，点击 + 添加爸爸、妈妈或祖辈成员")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(members) { member in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("\(member.name) · \(member.role)")
                                    .font(.headline)
                                Spacer()
                                if member.isRevoked {
                                    Text("已退出/撤销")
                                        .font(.caption.bold())
                                        .foregroundStyle(.red)
                                } else {
                                    Text(member.isAdmin ? "管理者" : "授权成员")
                                        .font(.caption.bold())
                                        .foregroundStyle(member.isAdmin ? MimiTheme.primary : MimiTheme.secondary)
                                }
                            }
                            Text("权限：健康档案[\(member.canViewHealth ? "允许" : "禁止")] · 私人日记[\(member.canViewPrivateDiary ? "允许" : "禁止")] · 时间胶囊[\(member.canViewTimeCapsule ? "允许" : "禁止")]")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            if !member.isRevoked {
                                HStack {
                                    Toggle("健康", isOn: Binding(
                                        get: { member.canViewHealth },
                                        set: { val in
                                            member.canViewHealth = val
                                            try? PersistenceController.shared.save(context: viewContext)
                                        }
                                    ))
                                    .font(.caption)

                                    Toggle("时间胶囊", isOn: Binding(
                                        get: { member.canViewTimeCapsule },
                                        set: { val in
                                            member.canViewTimeCapsule = val
                                            try? PersistenceController.shared.save(context: viewContext)
                                        }
                                    ))
                                    .font(.caption)

                                    Button("退出家庭", role: .destructive) {
                                        member.isRevoked = true
                                        member.canViewHealth = false
                                        member.canViewPrivateDiary = false
                                        member.canViewTimeCapsule = false
                                        member.updatedAt = Date()
                                        try? PersistenceController.shared.save(context: viewContext)
                                    }
                                    .font(.caption)
                                    .buttonStyle(.bordered)
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationTitle("家庭成员与权限")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAddMember = true } label: { Image(systemName: "person.badge.plus") }
            }
        }
        .onAppear {
            activeMemberId = PersistenceController.shared.ensureAppSettings().activeMemberId
        }
        .sheet(isPresented: $showAddMember) {
            AddFamilyMemberSheet()
        }
    }
}

private struct AddFamilyMemberSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    @State private var name = ""
    @State private var role = "爸爸"
    @State private var isAdmin = true
    @State private var canViewHealth = true
    @State private var canViewPrivateDiary = false
    @State private var canViewTimeCapsule = false

    private let roles = ["爸爸", "妈妈", "爷爷", "奶奶", "外公", "外婆", "其他授权成员"]

    var body: some View {
        NavigationStack {
            Form {
                TextField("成员称呼/姓名", text: $name)
                Picker("家庭角色", selection: $role) {
                    ForEach(roles, id: \.self) { Text($0) }
                }
                .onChange(of: role) { newRole in
                    let isParent = (newRole == "爸爸" || newRole == "妈妈")
                    isAdmin = isParent
                    canViewHealth = isParent
                }

                Section("精细权限控制（默认最小权限）") {
                    Toggle("管理者权限", isOn: $isAdmin)
                    Toggle("查看健康档案", isOn: $canViewHealth)
                    Toggle("查看共享私人日记", isOn: $canViewPrivateDiary)
                    Toggle("查看非私人时间胶囊", isOn: $canViewTimeCapsule)
                }
            }
            .navigationTitle("添加家庭成员")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else {
                            appState.activeError = .validationFailure("请输入成员姓名")
                            return
                        }
                        let now = Date()
                        let member = FamilyMember(context: viewContext)
                        member.id = UUID()
                        member.createdAt = now
                        member.updatedAt = now
                        member.eventDate = now
                        member.dataSource = "manual"
                        member.isDeletedFlag = false
                        member.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
                        member.name = trimmed
                        member.role = role
                        member.isAdmin = isAdmin
                        member.canViewHealth = canViewHealth
                        member.canViewPrivateDiary = canViewPrivateDiary
                        member.canViewTimeCapsule = canViewTimeCapsule
                        member.isRevoked = false
                        member.syncStatus = "仅本地"

                        let settings = PersistenceController.shared.ensureAppSettings()
                        if settings.activeMemberId == nil {
                            settings.activeMemberId = member.id
                        }
                        try? PersistenceController.shared.save(context: viewContext)
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - 家庭人物关系档案
struct FamilyRelationshipsView: View {
    @Environment(\.managedObjectContext) private var viewContext
    let child: ChildProfile
    @State private var showAdd = false

    @FetchRequest private var relations: FetchedResults<FamilyRelationship>

    init(child: ChildProfile) {
        self.child = child
        _relations = FetchRequest<FamilyRelationship>(
            entity: FamilyRelationship.entity(),
            sortDescriptors: [NSSortDescriptor(key: "createdAt", ascending: true)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        List {
            if relations.isEmpty {
                Text("暂无家庭人物关系档案，记录爷爷奶奶、外公外婆与宝宝的家庭故事。")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(relations) { rel in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("\(rel.personName)（\(rel.relationToChild)）")
                                .font(.headline)
                            Spacer()
                            if let bday = rel.birthday {
                                Text("生日：\(bday.formatted(date: .abbreviated, time: .omitted))")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        if let story = rel.familyStory, !story.isEmpty {
                            Text(story).font(.subheadline)
                        }
                        if let mem = rel.preciousMemories, !mem.isEmpty {
                            Text("珍贵回忆：\(mem)").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .onDelete { offsets in
                    for idx in offsets {
                        relations[idx].isDeletedFlag = true
                        relations[idx].deletedAt = Date()
                    }
                    try? PersistenceController.shared.save(context: viewContext)
                }
            }
        }
        .navigationTitle("家庭人物关系")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            AddRelationshipSheet(child: child)
        }
    }
}

private struct AddRelationshipSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    @State private var personName = ""
    @State private var relation = ""
    @State private var hasBirthday = false
    @State private var birthday = Date()
    @State private var familyStory = ""
    @State private var preciousMemories = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("姓名", text: $personName)
                TextField("与孩子的关系（如 外婆）", text: $relation)
                Toggle("记录生日", isOn: $hasBirthday)
                if hasBirthday {
                    DatePicker("生日", selection: $birthday, displayedComponents: .date)
                }
                TextField("家庭故事", text: $familyStory)
                TextField("重要回忆", text: $preciousMemories)
            }
            .navigationTitle("新增家庭人物")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        guard !personName.isEmpty, !relation.isEmpty else {
                            appState.activeError = .validationFailure("请填写姓名和关系")
                            return
                        }
                        let now = Date()
                        let rec = FamilyRelationship(context: viewContext)
                        rec.id = UUID()
                        rec.childId = child.id
                        rec.createdAt = now
                        rec.updatedAt = now
                        rec.eventDate = now
                        rec.dataSource = "manual"
                        rec.isDeletedFlag = false
                        rec.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
                        rec.personName = personName
                        rec.relationToChild = relation
                        rec.birthday = hasBirthday ? birthday : nil
                        rec.familyStory = familyStory.isEmpty ? nil : familyStory
                        rec.preciousMemories = preciousMemories.isEmpty ? nil : preciousMemories
                        try? PersistenceController.shared.save(context: viewContext)
                        dismiss()
                    }
                }
            }
        }
    }
}
