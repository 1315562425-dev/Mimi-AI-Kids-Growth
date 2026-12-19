import AVKit
import CoreData
import SwiftUI

struct RecordLinkOption: Identifiable, Hashable {
    let id: UUID
    let entityName: String
    let title: String
    let date: Date
}

/// 统一影像详情与管理弹窗（支持照片全屏缩放、视频播放与全屏、成长阶段、设为封面、关联成长记录、确认删除）
struct MediaDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    @ObservedObject var asset: MediaAsset
    let child: ChildProfile

    @State private var title = ""
    @State private var caption = ""
    @State private var category = "日常"
    @State private var growthStage = ""
    @State private var tags = ""
    @State private var eventDate = Date()

    @State private var showFullScreenPhoto = false
    @State private var showFullScreenVideo = false
    @State private var showDeleteConfirm = false
    @State private var showLinkPicker = false
    @State private var player: AVPlayer?
    @State private var isPlaying = false

    private let categories = ["日常", "生日", "旅行", "学习", "健康", "作品", "家庭纪念"]

    var body: some View {
        NavigationStack {
            Form {
                mediaPreviewSection

                Section("影像信息") {
                    TextField("标题", text: $title)
                    TextField("描述 / 故事", text: $caption)
                    DatePicker("拍摄 / 录制日期", selection: $eventDate, displayedComponents: [.date, .hourAndMinute])
                    Picker("成长阶段", selection: $growthStage) {
                        ForEach(MediaService.growthStages, id: \.self) { stage in
                            Text(stage).tag(stage)
                        }
                    }
                    Picker("分类", selection: $category) {
                        ForEach(categories, id: \.self) { Text($0).tag($0) }
                    }
                    TextField("标签（逗号分隔）", text: $tags)
                    Toggle("收藏影像", isOn: $asset.isFavorite)
                }

                Section("封面与成长记录关联") {
                    Button {
                        try? MediaService.setAsCover(asset, childId: child.id, context: viewContext)
                        appState.triggerRefresh()
                        appState.showToast("已设为成长记录封面")
                    } label: {
                        HStack {
                            Label(asset.isCover ? "当前已是封面" : "设为成长记录封面", systemImage: asset.isCover ? "star.fill" : "star")
                            Spacer()
                            if asset.isCover {
                                Text("封面")
                                    .font(.caption.bold())
                                    .foregroundStyle(MimiTheme.accentGold)
                            }
                        }
                    }

                    Button {
                        showLinkPicker = true
                    } label: {
                        HStack {
                            Label("关联成长记录", systemImage: "link.badge.plus")
                            Spacer()
                            if let linkedType = asset.linkedRecordType, !linkedType.isEmpty {
                                Text("已关联")
                                    .font(.caption)
                                    .foregroundStyle(MimiTheme.secondary)
                            }
                        }
                    }
                }

                if asset.mediaType == "video" {
                    let url = FileStorageManager.shared.fileURL(for: asset.originalRelativePath)
                    if FileManager.default.fileExists(atPath: url.path) {
                        Section("导出") {
                            ShareLink(item: url) {
                                Label("导出原始视频", systemImage: "square.and.arrow.up")
                            }
                        }
                    }
                }

                Section {
                    Button("移入回收站", role: .destructive) {
                        showDeleteConfirm = true
                    }
                }
            }
            .navigationTitle(asset.mediaType == "video" ? "视频详情" : "照片详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") {
                        player?.pause()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { saveChanges() }
                }
            }
            .onAppear(perform: loadInitial)
            .onDisappear { player?.pause() }
            .fullScreenCover(isPresented: $showFullScreenPhoto) {
                if let img = FileStorageManager.shared.loadImage(relativePath: asset.originalRelativePath, encrypted: asset.isEncrypted) {
                    ZoomablePhotoView(image: img, title: title)
                }
            }
            .fullScreenCover(isPresented: $showFullScreenVideo) {
                let url = FileStorageManager.shared.fileURL(for: asset.originalRelativePath)
                FullScreenVideoPlayerView(url: url)
            }
            .sheet(isPresented: $showLinkPicker) {
                LinkGrowthRecordSheet(asset: asset, child: child)
            }
            .confirmationDialog("确认删除此\(asset.mediaType == "video" ? "视频" : "照片")？", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                Button("移入回收站（可恢复）", role: .destructive) {
                    player?.pause()
                    try? MediaService.softDelete([asset], context: viewContext)
                    appState.triggerRefresh()
                    appState.showToast("已移入回收站")
                    dismiss()
                }
                Button("取消", role: .cancel) {}
            }
        }
    }

    @ViewBuilder
    private var mediaPreviewSection: some View {
        Section {
            if asset.mediaType == "video" {
                let url = FileStorageManager.shared.fileURL(for: asset.originalRelativePath)
                if FileManager.default.fileExists(atPath: url.path) {
                    VStack(spacing: 10) {
                        if let player {
                            VideoPlayer(player: player)
                                .frame(height: 240)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        HStack(spacing: 12) {
                            Button {
                                if isPlaying {
                                    player?.pause()
                                    isPlaying = false
                                } else {
                                    player?.play()
                                    isPlaying = true
                                }
                            } label: {
                                Label(isPlaying ? "暂停" : "播放", systemImage: isPlaying ? "pause.fill" : "play.fill")
                            }
                            .buttonStyle(.bordered)

                            Button {
                                player?.pause()
                                isPlaying = false
                                showFullScreenVideo = true
                            } label: {
                                Label("全屏播放", systemImage: "arrow.up.left.and.arrow.down.right")
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                } else {
                    Text("原始视频文件不存在，请检查数据完整性。")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            } else {
                if let img = FileStorageManager.shared.loadImage(relativePath: asset.originalRelativePath, encrypted: asset.isEncrypted) {
                    VStack(spacing: 8) {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 260)
                            .frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .onTapGesture {
                                showFullScreenPhoto = true
                            }
                        Button {
                            showFullScreenPhoto = true
                        } label: {
                            Label("全屏缩放查看", systemImage: "arrow.up.left.and.arrow.down.right")
                                .font(.caption.weight(.semibold))
                        }
                    }
                } else {
                    Text("无法加载原始照片文件")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
        }
    }

    private func loadInitial() {
        title = asset.title
        caption = asset.caption ?? ""
        category = categories.contains(asset.category) ? asset.category : "日常"
        let months = max(0, Calendar.current.dateComponents([.month], from: child.birthday, to: asset.eventDate).month ?? 0)
        growthStage = asset.growthStage ?? MediaService.defaultGrowthStage(forAgeMonths: months)
        tags = asset.tagsJSON ?? ""
        eventDate = asset.eventDate

        if asset.mediaType == "video" {
            let url = FileStorageManager.shared.fileURL(for: asset.originalRelativePath)
            if FileManager.default.fileExists(atPath: url.path) {
                player = AVPlayer(url: url)
            }
        }
    }

    private func saveChanges() {
        asset.title = title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "成长影像" : title
        asset.caption = caption.isEmpty ? nil : caption
        asset.category = category
        asset.growthStage = growthStage
        asset.tagsJSON = tags.isEmpty ? nil : tags
        asset.eventDate = eventDate
        let months = max(0, Calendar.current.dateComponents([.month], from: child.birthday, to: eventDate).month ?? 0)
        asset.ageMonthsAtCapture = Int32(months)
        asset.updatedAt = Date()

        try? PersistenceController.shared.save(context: viewContext)
        appState.triggerRefresh()
        appState.showToast("影像信息已保存")
        player?.pause()
        dismiss()
    }
}

/// 将已有影像关联到成长记录
struct LinkGrowthRecordSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let asset: MediaAsset
    let child: ChildProfile
    @State private var options: [RecordLinkOption] = []

    var body: some View {
        NavigationStack {
            List {
                if options.isEmpty {
                    Text("暂无可关联的成长记录，请先在「成长记录」中创建日记、生活事件、学习或里程碑记录。")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(options) { opt in
                        Button {
                            try? MediaService.linkMedia(asset, toEntity: opt.entityName, recordId: opt.id, context: viewContext)
                            appState.triggerRefresh()
                            appState.showToast("已关联到「\(opt.title)」")
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(opt.title).font(.headline).foregroundStyle(.primary)
                                    Text("\(opt.date.formatted(date: .abbreviated, time: .omitted)) · \(displayEntityName(opt.entityName))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if asset.linkedRecordId == opt.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(MimiTheme.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("选择要关联的成长记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
            }
            .onAppear(perform: loadOptions)
        }
    }

    private func displayEntityName(_ name: String) -> String {
        switch name {
        case "GrowthDiary": return "成长日记"
        case "LifeEvent": return "生活成长"
        case "LearningRecord": return "学习成长"
        case "MilestoneRecord": return "里程碑"
        default: return name
        }
    }

    private func loadOptions() {
        var list: [RecordLinkOption] = []
        let diaries = (try? viewContext.fetch(NSFetchRequest<GrowthDiary>(entityName: "GrowthDiary"))) ?? []
        list.append(contentsOf: diaries.filter { $0.childId == child.id && !$0.isDeletedFlag }.map {
            RecordLinkOption(id: $0.id, entityName: "GrowthDiary", title: $0.title, date: $0.eventDate)
        })

        let lives = (try? viewContext.fetch(NSFetchRequest<LifeEvent>(entityName: "LifeEvent"))) ?? []
        list.append(contentsOf: lives.filter { $0.childId == child.id && !$0.isDeletedFlag }.map {
            RecordLinkOption(id: $0.id, entityName: "LifeEvent", title: $0.title, date: $0.eventDate)
        })

        let learns = (try? viewContext.fetch(NSFetchRequest<LearningRecord>(entityName: "LearningRecord"))) ?? []
        list.append(contentsOf: learns.filter { $0.childId == child.id && !$0.isDeletedFlag }.map {
            RecordLinkOption(id: $0.id, entityName: "LearningRecord", title: $0.title, date: $0.eventDate)
        })

        let miles = (try? viewContext.fetch(NSFetchRequest<MilestoneRecord>(entityName: "MilestoneRecord"))) ?? []
        list.append(contentsOf: miles.filter { $0.childId == child.id && !$0.isDeletedFlag }.map {
            RecordLinkOption(id: $0.id, entityName: "MilestoneRecord", title: $0.title, date: $0.eventDate)
        })

        options = list.sorted { $0.date > $1.date }
    }
}
