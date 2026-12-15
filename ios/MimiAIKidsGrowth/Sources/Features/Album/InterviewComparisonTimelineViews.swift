import CoreData
import SwiftUI

// MARK: - 成长采访（保留孩子原话）
struct GrowthInterviewView: View {
    @Environment(\.managedObjectContext) private var viewContext
    let child: ChildProfile
    @State private var showAdd = false

    @FetchRequest private var interviews: FetchedResults<InterviewRecord>

    init(child: ChildProfile) {
        self.child = child
        _interviews = FetchRequest<InterviewRecord>(
            entity: InterviewRecord.entity(),
            sortDescriptors: [NSSortDescriptor(key: "eventDate", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        List {
            Section {
                Text("保留孩子最真实的童言原话，AI 整理时不得篡改原话。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("成长采访记录") {
                if interviews.isEmpty {
                    Text("暂无成长采访，点击 + 开始年度生日采访").foregroundStyle(.secondary)
                } else {
                    ForEach(interviews) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("\(item.ageYear)岁采访")
                                    .font(.caption.bold())
                                    .foregroundStyle(MimiTheme.primary)
                                Spacer()
                                Text(item.eventDate.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Text("问：\(item.question)").font(.headline)
                            Text("答（原话）：\(item.rawAnswer)").font(.subheadline)
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete { offsets in
                        for idx in offsets {
                            interviews[idx].isDeletedFlag = true
                            interviews[idx].deletedAt = Date()
                        }
                        try? PersistenceController.shared.save(context: viewContext)
                    }
                }
            }
        }
        .navigationTitle("成长采访")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            AddInterviewSheet(child: child)
        }
    }
}

private struct AddInterviewSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    @State private var question = "今年最喜欢什么？"
    @State private var customQuestion = ""
    @State private var rawAnswer = ""
    @State private var ageYear: Int = 1

    private let presets = [
        "今年最喜欢什么？",
        "今年最开心的事情是什么？",
        "最喜欢的玩具是什么？",
        "最喜欢谁？",
        "长大以后想做什么？",
        "最近学会了什么？",
        "自定义问题"
    ]

    var body: some View {
        NavigationStack {
            Form {
                Stepper("采访年龄：\(ageYear) 岁", value: $ageYear, in: 1...25)
                Picker("采访问题", selection: $question) {
                    ForEach(presets, id: \.self) { Text($0) }
                }
                if question == "自定义问题" {
                    TextField("输入自定义问题", text: $customQuestion)
                }
                Section("孩子原话回答") {
                    TextEditor(text: $rawAnswer).frame(minHeight: 100)
                }
            }
            .navigationTitle("新增成长采访")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let q = question == "自定义问题" ? customQuestion : question
                        guard !q.isEmpty, !rawAnswer.isEmpty else {
                            appState.activeError = .validationFailure("请填写问题与孩子原话")
                            return
                        }
                        let now = Date()
                        let rec = InterviewRecord(context: viewContext)
                        rec.id = UUID()
                        rec.childId = child.id
                        rec.createdAt = now
                        rec.updatedAt = now
                        rec.eventDate = now
                        rec.dataSource = "manual"
                        rec.isDeletedFlag = false
                        rec.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
                        rec.ageYear = Int32(ageYear)
                        rec.question = q
                        rec.rawAnswer = rawAnswer
                        rec.answerMediaType = "text"
                        try? PersistenceController.shared.save(context: viewContext)
                        dismiss()
                    }
                }
            }
            .onAppear {
                ageYear = max(1, child.ageInMonthsNow / 12)
            }
        }
    }
}

// MARK: - 年龄照片对比 & 自动生成成长视频
struct AgePhotoComparisonView: View {
    @EnvironmentObject private var appState: AppState
    let child: ChildProfile

    @FetchRequest private var photos: FetchedResults<MediaAsset>
    @State private var leftPhotoId: UUID?
    @State private var rightPhotoId: UUID?
    @State private var sliderPosition: Double = 0.5
    @State private var compareMode = 0 // 0: 并排, 1: 滑动
    @State private var selectedForVideo: Set<UUID> = []
    @State private var isExportingVideo = false
    @State private var exportedVideoURL: URL?

    init(child: ChildProfile) {
        self.child = child
        _photos = FetchRequest<MediaAsset>(
            entity: MediaAsset.entity(),
            sortDescriptors: [NSSortDescriptor(key: "eventDate", ascending: true)],
            predicate: NSPredicate(format: "childId == %@ AND mediaType == 'photo' AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text("照片对比仅用于家庭成长纪念，不得用于医学诊断。")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if photos.count < 2 {
                    MimiEmptyStateView(
                        icon: "person.2.crop.square.stack",
                        title: "需要至少 2 张照片",
                        subtitle: "在照片管理中导入不同时期的照片后，即可在此进行并排/滑动对比并生成成长视频。"
                    )
                } else {
                    Picker("对比模式", selection: $compareMode) {
                        Text("并排对比").tag(0)
                        Text("滑动对比").tag(1)
                    }
                    .pickerStyle(.segmented)

                    let leftAsset = photos.first(where: { $0.id == leftPhotoId }) ?? photos.first!
                    let rightAsset = photos.first(where: { $0.id == rightPhotoId }) ?? photos.last!
                    let leftImg = FileStorageManager.shared.loadImage(relativePath: leftAsset.originalRelativePath, encrypted: leftAsset.isEncrypted)
                    let rightImg = FileStorageManager.shared.loadImage(relativePath: rightAsset.originalRelativePath, encrypted: rightAsset.isEncrypted)

                    HStack {
                        Picker("左侧照片", selection: Binding(
                            get: { leftAsset.id },
                            set: { leftPhotoId = $0 }
                        )) {
                            ForEach(photos) { p in
                                Text("\(p.ageMonthsAtCapture)月 · \(p.title)").tag(p.id)
                            }
                        }
                        Spacer()
                        Picker("右侧照片", selection: Binding(
                            get: { rightAsset.id },
                            set: { rightPhotoId = $0 }
                        )) {
                            ForEach(photos) { p in
                                Text("\(p.ageMonthsAtCapture)月 · \(p.title)").tag(p.id)
                            }
                        }
                    }

                    if compareMode == 0 {
                        HStack(spacing: 8) {
                            comparisonImageBox(image: leftImg, label: "\(leftAsset.ageMonthsAtCapture)个月")
                            comparisonImageBox(image: rightImg, label: "\(rightAsset.ageMonthsAtCapture)个月")
                        }
                    } else {
                        VStack(spacing: 8) {
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    if let rightImg {
                                        Image(uiImage: rightImg)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: geo.size.width, height: 280)
                                            .clipped()
                                    }
                                    if let leftImg {
                                        Image(uiImage: leftImg)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: geo.size.width, height: 280)
                                            .clipped()
                                            .mask(
                                                HStack(spacing: 0) {
                                                    Rectangle().frame(width: geo.size.width * sliderPosition)
                                                    Spacer(minLength: 0)
                                                }
                                            )
                                    }
                                }
                            }
                            .frame(height: 280)
                            .clipShape(RoundedRectangle(cornerRadius: 12))

                            Slider(value: $sliderPosition, in: 0.05...0.95)
                        }
                    }

                    Divider()

                    VStack(alignment: .leading, spacing: 10) {
                        Text("生成照片成长变化视频（勾选照片）")
                            .font(.headline)

                        ForEach(photos) { p in
                            HStack {
                                Button {
                                    if selectedForVideo.contains(p.id) {
                                        selectedForVideo.remove(p.id)
                                    } else {
                                        selectedForVideo.insert(p.id)
                                    }
                                } label: {
                                    Image(systemName: selectedForVideo.contains(p.id) ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(selectedForVideo.contains(p.id) ? MimiTheme.primary : .secondary)
                                }
                                .buttonStyle(.plain)
                                Text("\(p.eventDate.formatted(date: .abbreviated, time: .omitted)) · \(p.ageMonthsAtCapture)个月 · \(p.title)")
                                    .font(.subheadline)
                            }
                        }

                        Button {
                            Task { await exportSlideshowVideo() }
                        } label: {
                            HStack {
                                if isExportingVideo { ProgressView() }
                                Text(isExportingVideo ? "正在合成 MP4 视频..." : "生成成长变化视频")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(selectedForVideo.isEmpty || isExportingVideo)

                        if let exportedVideoURL {
                            ShareLink(item: exportedVideoURL) {
                                Label("导出已生成的成长视频", systemImage: "square.and.arrow.up")
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .mimiCard()
                }
            }
            .padding()
        }
        .navigationTitle("年龄照片对比")
    }

    private func comparisonImageBox(image: UIImage?, label: String) -> some View {
        VStack(spacing: 4) {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 220)
                    .frame(maxWidth: .infinity)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            } else {
                RoundedRectangle(cornerRadius: 10)
                    .fill(MimiTheme.subtleFill)
                    .frame(height: 220)
            }
            Text(label)
                .font(.caption.bold())
                .foregroundStyle(MimiTheme.primary)
        }
    }

    private func exportSlideshowVideo() async {
        isExportingVideo = true
        defer { isExportingVideo = false }
        let imgs = photos
            .filter { selectedForVideo.contains($0.id) }
            .compactMap { FileStorageManager.shared.loadImage(relativePath: $0.originalRelativePath, encrypted: $0.isEncrypted) }
        do {
            let url = try await VideoExportService.createSlideshowVideo(images: imgs)
            exportedVideoURL = url
            appState.showToast("成长视频生成成功")
        } catch let err as AppError {
            appState.activeError = err
        } catch {
            appState.activeError = .storageFailure(error.localizedDescription)
        }
    }
}

// MARK: - 统一成长时间轴
struct UnifiedTimelineView: View {
    @Environment(\.managedObjectContext) private var viewContext
    let child: ChildProfile
    @State private var selectedYear: Int = 0 // 0 = 全部

    var body: some View {
        let items = SearchService.search(query: "", childId: child.id, context: viewContext)
        let years = Array(Set(items.map { Calendar.current.component(.year, from: $0.eventDate) })).sorted(by: >)
        let filtered = items.filter {
            selectedYear == 0 || Calendar.current.component(.year, from: $0.eventDate) == selectedYear
        }

        List {
            if !years.isEmpty {
                Section("按年份筛选") {
                    Picker("年份", selection: $selectedYear) {
                        Text("全部年份").tag(0)
                        ForEach(years, id: \.self) { yr in
                            Text("\(yr) 年").tag(yr)
                        }
                    }
                }
            }

            Section("成长时间轴（\(filtered.count) 条）") {
                if filtered.isEmpty {
                    Text("暂无时间轴记录").foregroundStyle(.secondary)
                } else {
                    ForEach(filtered) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(item.category)
                                    .font(.caption.bold())
                                    .foregroundStyle(MimiTheme.primary)
                                Spacer()
                                Text(item.eventDate.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Text(item.title).font(.headline)
                            if !item.snippet.isEmpty {
                                Text(item.snippet).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationTitle("成长时间轴")
    }
}
