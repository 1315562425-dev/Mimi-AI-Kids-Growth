import CoreData
import SwiftUI

/// 成长日记独立模块：文字、日期、天气、心情、标签、搜索与完整增删改查
struct GrowthDiaryView: View {
    @Environment(\.managedObjectContext) private var viewContext
    let child: ChildProfile

    @State private var searchText = ""
    @State private var showAdd = false

    @FetchRequest private var diaries: FetchedResults<GrowthDiary>

    init(child: ChildProfile) {
        self.child = child
        _diaries = FetchRequest<GrowthDiary>(
            entity: GrowthDiary.entity(),
            sortDescriptors: [NSSortDescriptor(key: "eventDate", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        let filtered = diaries.filter {
            searchText.isEmpty ||
            $0.title.localizedCaseInsensitiveContains(searchText) ||
            $0.content.localizedCaseInsensitiveContains(searchText) ||
            ($0.tagsJSON?.localizedCaseInsensitiveContains(searchText) ?? false)
        }

        List {
            if filtered.isEmpty {
                Text("暂无成长日记，点击右上角 + 写下第一篇").foregroundStyle(.secondary)
            } else {
                ForEach(filtered) { item in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(item.title).font(.headline)
                            Spacer()
                            Text(item.eventDate.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Text(item.content).font(.subheadline)
                        HStack(spacing: 10) {
                            if let mood = item.mood, !mood.isEmpty {
                                Text("心情：\(mood)")
                            }
                            if let weather = item.weather, !weather.isEmpty {
                                Text("天气：\(weather)")
                            }
                            if let tags = item.tagsJSON, !tags.isEmpty {
                                Text("标签：\(tags)")
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)

                        RecordMediaStripView(child: child, entityName: "GrowthDiary", recordId: item.id)
                    }
                    .padding(.vertical, 4)
                }
                .onDelete { offsets in
                    for idx in offsets {
                        filtered[idx].isDeletedFlag = true
                        filtered[idx].deletedAt = Date()
                    }
                    try? PersistenceController.shared.save(context: viewContext)
                }
            }
        }
        .searchable(text: $searchText, prompt: "搜索日记标题、正文或标签")
        .navigationTitle("成长日记")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            AddGrowthDiarySheet(child: child)
        }
    }
}

private struct AddGrowthDiarySheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    @State private var title = ""
    @State private var content = ""
    @State private var mood = "开心"
    @State private var weather = "晴"
    @State private var tags = ""
    @State private var eventDate = Date()
    @State private var attachments: [PendingMediaAttachment] = []

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("日期", selection: $eventDate, displayedComponents: .date)
                TextField("日记标题", text: $title)
                TextField("心情（如 开心、兴奋）", text: $mood)
                TextField("天气", text: $weather)
                TextField("标签（逗号分隔）", text: $tags)
                Section("日记正文") {
                    TextEditor(text: $content).frame(minHeight: 140)
                }
                MediaAttachmentPickerSection(attachments: $attachments)
            }
            .navigationTitle("写成长日记")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        guard !title.isEmpty || !content.isEmpty else {
                            appState.activeError = .validationFailure("请输入标题或正文")
                            return
                        }
                        let now = Date()
                        let diary = GrowthDiary(context: viewContext)
                        diary.id = UUID()
                        diary.childId = child.id
                        diary.createdAt = now
                        diary.updatedAt = now
                        diary.eventDate = eventDate
                        diary.dataSource = "manual"
                        diary.isDeletedFlag = false
                        diary.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
                        diary.title = title.isEmpty ? "日常成长日记" : title
                        diary.content = content
                        diary.mood = mood.isEmpty ? nil : mood
                        diary.weather = weather.isEmpty ? nil : weather
                        diary.tagsJSON = tags.isEmpty ? nil : tags
                        try? PersistenceController.shared.save(context: viewContext)

                        for att in attachments {
                            if att.mediaType == "photo", let img = att.image {
                                _ = try? MediaService.importPhoto(
                                    image: img,
                                    rawData: att.rawData,
                                    child: child,
                                    title: diary.title,
                                    captureDate: eventDate,
                                    linkedEntity: "GrowthDiary",
                                    linkedRecordId: diary.id,
                                    context: viewContext
                                )
                            } else if att.mediaType == "video", let url = att.videoURL {
                                _ = try? MediaService.importVideo(
                                    from: url,
                                    child: child,
                                    title: diary.title,
                                    captureDate: eventDate,
                                    linkedEntity: "GrowthDiary",
                                    linkedRecordId: diary.id,
                                    context: viewContext
                                )
                                try? FileManager.default.removeItem(at: url)
                            }
                        }

                        appState.triggerRefresh()
                        dismiss()
                    }
                }
            }
        }
    }
}
