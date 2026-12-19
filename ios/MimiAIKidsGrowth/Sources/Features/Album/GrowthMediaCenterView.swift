import CoreData
import PhotosUI
import SwiftUI

/// 独立「成长影像」中心：全部照片/视频、最近添加、按年月浏览、按成长阶段浏览、收藏影像、批量管理与回收站
struct GrowthMediaCenterView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState
    let child: ChildProfile

    enum MediaFilterTab: String, CaseIterable, Identifiable {
        case allPhotos = "全部照片"
        case allVideos = "全部视频"
        case recent = "最近添加"
        case byYearMonth = "按年月"
        case byStage = "成长阶段"
        case favorites = "收藏影像"
        var id: String { rawValue }
    }

    @State private var selectedFilter: MediaFilterTab = .recent
    @State private var selectedYear: Int = 0
    @State private var selectedMonth: Int = 0
    @State private var selectedStage: String = "全部阶段"
    @State private var searchText = ""

    @State private var pickedPhotos: [PhotosPickerItem] = []
    @State private var pickedVideos: [PhotosPickerItem] = []
    @State private var showPhotoCamera = false
    @State private var showVideoCamera = false

    @State private var isSelecting = false
    @State private var selectedIDs: Set<UUID> = []
    @State private var showBatchDeleteConfirm = false
    @State private var inspectingAsset: MediaAsset?

    @FetchRequest private var allMedia: FetchedResults<MediaAsset>

    private let columns = [GridItem(.adaptive(minimum: 105), spacing: 8)]

    init(child: ChildProfile) {
        self.child = child
        _allMedia = FetchRequest<MediaAsset>(
            entity: MediaAsset.entity(),
            sortDescriptors: [NSSortDescriptor(key: "eventDate", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        let filtered = filteredMedia()
        let years = Array(Set(allMedia.map { Calendar.current.component(.year, from: $0.eventDate) })).sorted(by: >)

        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(MediaFilterTab.allCases) { tab in
                        Button {
                            selectedFilter = tab
                        } label: {
                            Text(tab.rawValue)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(selectedFilter == tab ? MimiTheme.primary : MimiTheme.cardBackground)
                                .foregroundStyle(selectedFilter == tab ? .white : .primary)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }

            if selectedFilter == .byYearMonth && !years.isEmpty {
                HStack {
                    Picker("年份", selection: $selectedYear) {
                        Text("全部年份").tag(0)
                        ForEach(years, id: \.self) { yr in
                            Text("\(yr)年").tag(yr)
                        }
                    }
                    Picker("月份", selection: $selectedMonth) {
                        Text("全部月份").tag(0)
                        ForEach(1...12, id: \.self) { m in
                            Text("\(m)月").tag(m)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 6)
            }

            if selectedFilter == .byStage {
                Picker("成长阶段", selection: $selectedStage) {
                    Text("全部阶段").tag("全部阶段")
                    ForEach(MediaService.growthStages, id: \.self) { stage in
                        Text(stage).tag(stage)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 6)
            }

            ScrollView {
                if filtered.isEmpty {
                    MimiEmptyStateView(
                        icon: "photo.on.rectangle.angled",
                        title: "暂无符合条件的成长影像",
                        subtitle: "支持离线上传照片与视频、相机拍摄，并可关联到成长记录。"
                    )
                    .padding(.top, 20)
                } else {
                    LazyVGrid(columns: columns, spacing: 8) {
                        ForEach(filtered) { asset in
                            mediaGridTile(asset)
                        }
                    }
                    .padding(16)
                }
            }
        }
        .background(MimiTheme.background.ignoresSafeArea())
        .searchable(text: $searchText, prompt: "搜索标题、描述、标签或成长阶段")
        .navigationTitle("成长影像中心")
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if isSelecting {
                    Button("删除(\(selectedIDs.count))", role: .destructive) {
                        showBatchDeleteConfirm = true
                    }
                    .disabled(selectedIDs.isEmpty)
                    Button("完成") {
                        isSelecting = false
                        selectedIDs.removeAll()
                    }
                } else {
                    Menu {
                        PhotosPicker(selection: $pickedPhotos, maxSelectionCount: 20, matching: .images) {
                            Label("从相册上传照片（单张/批量）", systemImage: "photo.badge.plus")
                        }
                        PhotosPicker(selection: $pickedVideos, maxSelectionCount: 6, matching: .videos) {
                            Label("从相册上传视频", systemImage: "video.badge.plus")
                        }
                        Button { showPhotoCamera = true } label: {
                            Label("相机拍照", systemImage: "camera")
                        }
                        Button { showVideoCamera = true } label: {
                            Label("相机录制视频", systemImage: "video")
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }

                    Button("选择") {
                        isSelecting = true
                        selectedIDs.removeAll()
                    }

                    NavigationLink {
                        MediaTrashView(child: child)
                    } label: {
                        Image(systemName: "trash")
                    }
                }
            }
        }
        .onChange(of: pickedPhotos) { newItems in
            guard !newItems.isEmpty else { return }
            Task {
                for item in newItems {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let img = UIImage(data: data) {
                        await MainActor.run {
                            _ = try? MediaService.importPhoto(
                                image: img,
                                rawData: data,
                                child: child,
                                title: "导入照片",
                                context: viewContext
                            )
                        }
                    }
                }
                await MainActor.run {
                    pickedPhotos = []
                    appState.triggerRefresh()
                    appState.showToast("照片已保存到本地档案")
                }
            }
        }
        .onChange(of: pickedVideos) { newItems in
            guard !newItems.isEmpty else { return }
            Task {
                for item in newItems {
                    if let movie = try? await item.loadTransferable(type: VideoTransferable.self) {
                        await MainActor.run {
                            _ = try? MediaService.importVideo(
                                from: movie.url,
                                child: child,
                                title: "导入视频",
                                context: viewContext
                            )
                            try? FileManager.default.removeItem(at: movie.url)
                        }
                    }
                }
                await MainActor.run {
                    pickedVideos = []
                    appState.triggerRefresh()
                    appState.showToast("视频已永久保存到本地档案")
                }
            }
        }
        .sheet(isPresented: $showPhotoCamera) {
            CameraPicker(mediaTypes: ["public.image"]) { image in
                _ = try? MediaService.importPhoto(image: image, child: child, title: "相机拍摄", context: viewContext)
                appState.triggerRefresh()
                appState.showToast("照片已保存")
            }
        }
        .sheet(isPresented: $showVideoCamera) {
            CameraPicker(mediaTypes: ["public.movie"]) { _ in } onVideoCaptured: { url in
                _ = try? MediaService.importVideo(from: url, child: child, title: "相机录制", context: viewContext)
                appState.triggerRefresh()
                appState.showToast("视频已保存")
            }
        }
        .sheet(item: $inspectingAsset) { asset in
            MediaDetailSheet(asset: asset, child: child)
        }
        .confirmationDialog("确认将选中的 \(selectedIDs.count) 项影像移入回收站？", isPresented: $showBatchDeleteConfirm, titleVisibility: .visible) {
            Button("移入回收站（可恢复）", role: .destructive) {
                let targets = allMedia.filter { selectedIDs.contains($0.id) }
                try? MediaService.softDelete(targets, context: viewContext)
                isSelecting = false
                selectedIDs.removeAll()
                appState.triggerRefresh()
                appState.showToast("已批量移入回收站")
            }
            Button("取消", role: .cancel) {}
        }
    }

    @ViewBuilder
    private func mediaGridTile(_ asset: MediaAsset) -> some View {
        let thumb = FileStorageManager.shared.loadImage(
            relativePath: asset.thumbnailRelativePath ?? asset.originalRelativePath,
            encrypted: asset.isEncrypted
        )
        let isSelected = selectedIDs.contains(asset.id)

        Button {
            if isSelecting {
                if isSelected {
                    selectedIDs.remove(asset.id)
                } else {
                    selectedIDs.insert(asset.id)
                }
            } else {
                inspectingAsset = asset
            }
        } label: {
            ZStack {
                if let thumb {
                    Image(uiImage: thumb)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 112, height: 112)
                        .clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                } else {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(MimiTheme.subtleFill)
                        .frame(width: 112, height: 112)
                        .overlay {
                            Image(systemName: asset.mediaType == "video" ? "video.fill" : "photo")
                        }
                }

                VStack {
                    HStack {
                        if asset.isCover {
                            Text("封面")
                                .font(.system(size: 9, weight: .bold))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(MimiTheme.accentGold)
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
                        }
                        Spacer()
                        if isSelecting {
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(isSelected ? MimiTheme.primary : .white)
                        }
                    }
                    Spacer()
                    HStack {
                        if asset.mediaType == "video" {
                            Label("\(Int(asset.durationSeconds))s", systemImage: "play.fill")
                                .font(.system(size: 10, weight: .semibold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.black.opacity(0.6))
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
                        }
                        Spacer()
                        if asset.isFavorite {
                            Image(systemName: "heart.fill")
                                .font(.caption)
                                .foregroundStyle(.red)
                        }
                    }
                }
                .padding(6)
            }
        }
        .buttonStyle(.plain)
    }

    private func filteredMedia() -> [MediaAsset] {
        var base: [MediaAsset] = Array(allMedia)

        switch selectedFilter {
        case .allPhotos:
            base = base.filter { $0.mediaType == "photo" }
        case .allVideos:
            base = base.filter { $0.mediaType == "video" }
        case .recent:
            base = base.sorted { $0.createdAt > $1.createdAt }
        case .byYearMonth:
            base = base.filter { asset in
                let y = Calendar.current.component(.year, from: asset.eventDate)
                let m = Calendar.current.component(.month, from: asset.eventDate)
                let yOK = (selectedYear == 0 || y == selectedYear)
                let mOK = (selectedMonth == 0 || m == selectedMonth)
                return yOK && mOK
            }
        case .byStage:
            if selectedStage != "全部阶段" {
                base = base.filter { $0.growthStage == selectedStage }
            }
        case .favorites:
            base = base.filter(\.isFavorite)
        }

        if !searchText.isEmpty {
            base = base.filter { asset in
                asset.title.localizedCaseInsensitiveContains(searchText) ||
                (asset.caption?.localizedCaseInsensitiveContains(searchText) ?? false) ||
                (asset.growthStage?.localizedCaseInsensitiveContains(searchText) ?? false) ||
                (asset.tagsJSON?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }

        return base
    }
}
