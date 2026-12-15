import CoreData
import SwiftUI

/// 家庭故事博物馆：记录爷爷奶奶、外公外婆、爸爸妈妈的童年与家庭历史老故事
struct FamilyStoryMuseumView: View {
    @Environment(\.managedObjectContext) private var viewContext
    let child: ChildProfile
    @State private var showAdd = false

    @FetchRequest private var stories: FetchedResults<FamilyRelationship>

    init(child: ChildProfile) {
        self.child = child
        _stories = FetchRequest<FamilyRelationship>(
            entity: FamilyRelationship.entity(),
            sortDescriptors: [NSSortDescriptor(key: "createdAt", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        List {
            Section {
                Text("记录爸爸妈妈、爷爷奶奶、外公外婆的童年故事与家庭老故事，让孩子了解自己从哪里来。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("家庭人物与童年故事 (\(stories.count))") {
                if stories.isEmpty {
                    Text("暂无家庭故事，点击 + 添加长辈或父母的童年记忆").foregroundStyle(.secondary)
                } else {
                    ForEach(stories) { item in
                        VStack(alignment: .leading, spacing: 6) {
                            Text("\(item.personName) · \(item.relationToChild)")
                                .font(.headline)
                            if let story = item.familyStory, !story.isEmpty {
                                Text(story).font(.subheadline)
                            }
                            if let mem = item.preciousMemories, !mem.isEmpty {
                                Text("家庭纪念日/珍贵回忆：\(mem)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationTitle("家庭故事博物馆")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            AddFamilyStorySheet(child: child)
        }
    }
}

private struct AddFamilyStorySheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    @State private var personName = ""
    @State private var relation = "爷爷的童年"
    @State private var story = ""
    @State private var anniversary = ""

    private let relations = ["爸爸的童年", "妈妈的童年", "爷爷的童年", "奶奶的童年", "外公的童年", "外婆的童年", "家庭老故事"]

    var body: some View {
        NavigationStack {
            Form {
                TextField("家庭成员姓名/称呼", text: $personName)
                Picker("故事分类", selection: $relation) {
                    ForEach(relations, id: \.self) { Text($0) }
                }
                Section("家庭/童年故事") {
                    TextEditor(text: $story).frame(minHeight: 120)
                }
                TextField("重要纪念日或老照片说明", text: $anniversary)
            }
            .navigationTitle("记录家庭故事")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        guard !personName.isEmpty, !story.isEmpty else {
                            appState.activeError = .validationFailure("请填写人物和故事内容")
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
                        rec.familyStory = story
                        rec.preciousMemories = anniversary.isEmpty ? nil : anniversary
                        try? PersistenceController.shared.save(context: viewContext)
                        dismiss()
                    }
                }
            }
        }
    }
}
