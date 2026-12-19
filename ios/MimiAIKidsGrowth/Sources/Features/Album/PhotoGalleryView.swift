import CoreData
import PhotosUI
import SwiftUI

struct PhotoGalleryView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    @State private var selectedItems: [PhotosPickerItem] = []
    @State private var showCamera = false
    @State private var onlyFavorites = false
    @State private var searchText = ""
    @State private var selectedPhoto: MediaAsset?

    @State private var isSelecting = false
    @State private var selectedIDs: Set<UUID> = []
    @State private var showBatchDeleteConfirm = false

    @FetchRequest private var photos: FetchedResults<MediaAsset>

    init(child: ChildProfile) {
        self.child = child
        _photos = FetchRequest<MediaAsset>(
            entity: MediaAsset.entity(),
            sortDescriptors: [NSSortDescriptor(key: "eventDate", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND mediaType == 'photo' AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    private let columns = [GridItem(.adaptive(minimum: 105), spacing: 8)]

    var body: some View {
        let filtered = photos.filter { asset in
            let favOK = !onlyFavorites || asset.isFavorite
            let searchOK = searchText.isEmpty ||
                asset.title.localizedCaseInsensitiveContains(searchText) ||
                (asset.caption?.localizedCaseInsensitiveContains(searchText) ?? false) ||
                (asset.growthStage?.localizedCaseInsensitiveContains(searchText) ?? false) ||
                asset.category.localizedCaseInsensitiveContains(searchText)
            return favOK && searchOK
        }

        ScrollView {
            if filtered.isEmpty {
                MimiEmptyStateView(
                    icon: "photo.on.rectangle.angled",
                    title: "还没有成长照片",
                    subtitle: "支持单张/批量导入或直接拍照，原图将安全保存在本地文件系统。"
                )
            } else {
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(filtered) { asset in
                        let img = FileStorageManager.shared.loadImage(
                            relativePath: asset.thumbnailRelativePath ?? asset.originalRelativePath,
                            encrypted: asset.isEncrypted
                        )
                        let isSelected = selectedIDs.contains(asset.id)
                        Button {
                            if isSelecting {
                                if isSelected { selectedIDs.remove(asset.id) } else { selectedIDs.insert(asset.id) }
                            } else {
                                selectedPhoto = asset
                            }
                        } label: {
                            ZStack {
                                if let img {
                                    Image(uiImage: img)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 112, height: 112)
                                        .clipped()
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                } else {
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(MimiTheme.subtleFill)
                                        .frame(width: 112, height: 112)
                                        .overlay { Image(systemName: "photo") }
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
                    }
                }
                .padding()
            }
        }
        .searchable(text: $searchText, prompt: "搜索照片标题、说明、阶段或分类")
        .navigationTitle("照片管理")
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
                    Button { onlyFavorites.toggle() } label: {
                        Image(systemName: onlyFavorites ? "heart.fill" : "heart")
                    }

                    PhotosPicker(selection: $selectedItems, maxSelectionCount: 20, matching: .images) {
                        Image(systemName: "photo.badge.plus")
                    }

                    Button { showCamera = true } label: {
                        Image(systemName: "camera")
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
        .onChange(of: selectedItems) { newItems in
            guard !newItems.isEmpty else { return }
            Task {
                await importPickedPhotos(newItems)
                await MainActor.run {
                    selectedItems = []
                }
            }
        }
        .sheet(isPresented: $showCamera) {
            CameraPicker(mediaTypes: ["public.image"]) { image in
                savePhoto(image, rawData: nil, title: "随手拍")
            }
        }
        .sheet(item: $selectedPhoto) { asset in
            MediaDetailSheet(asset: asset, child: child)
        }
        .confirmationDialog("确认将选中的 \(selectedIDs.count) 张照片移入回收站？", isPresented: $showBatchDeleteConfirm, titleVisibility: .visible) {
            Button("移入回收站（可恢复）", role: .destructive) {
                let targets = photos.filter { selectedIDs.contains($0.id) }
                try? MediaService.softDelete(targets, context: viewContext)
                isSelecting = false
                selectedIDs.removeAll()
                appState.triggerRefresh()
                appState.showToast("已批量移入回收站")
            }
            Button("取消", role: .cancel) {}
        }
    }

    private func importPickedPhotos(_ items: [PhotosPickerItem]) async {
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self),
               let image = UIImage(data: data) {
                await MainActor.run {
                    savePhoto(image, rawData: data, title: "导入照片")
                }
            }
        }
        await MainActor.run {
            appState.showToast("已成功导入 \(items.count) 张照片")
        }
    }

    private func savePhoto(_ image: UIImage, rawData: Data?, title: String) {
        do {
            _ = try MediaService.importPhoto(
                image: image,
                rawData: rawData,
                child: child,
                title: title,
                context: viewContext
            )
            appState.triggerRefresh()
        } catch let error as AppError {
            appState.activeError = error
        } catch {
            appState.activeError = .storageFailure(error.localizedDescription)
        }
    }
}

/// 统一回收站（支持照片与视频恢复、单条彻底删除及清空回收站，彻底删除时同步清理原文件与关联）
struct MediaTrashView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState
    let child: ChildProfile

    @State private var showEmptyConfirm = false
    @State private var pendingPermanentAsset: MediaAsset?

    @FetchRequest private var deletedMedia: FetchedResults<MediaAsset>

    init(child: ChildProfile) {
        self.child = child
        _deletedMedia = FetchRequest<MediaAsset>(
            entity: MediaAsset.entity(),
            sortDescriptors: [NSSortDescriptor(key: "deletedAt", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == YES", child.id as CVarArg)
        )
    }

    var body: some View {
        List {
            if deletedMedia.isEmpty {
                Text("回收站为空").foregroundStyle(.secondary)
            } else {
                ForEach(deletedMedia) { asset in
                    HStack(spacing: 12) {
                        Image(systemName: asset.mediaType == "video" ? "video.fill" : "photo.fill")
                            .foregroundStyle(MimiTheme.primary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(asset.title).font(.headline)
                            Text("\(asset.mediaType == "video" ? "视频" : "照片") · 原件保留中，可恢复或彻底删除")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("恢复") {
                            try? MediaService.restore([asset], context: viewContext)
                            appState.triggerRefresh()
                            appState.showToast("已恢复")
                        }
                        .buttonStyle(.bordered)
                    }
                    .swipeActions(edge: .trailing) {
                        Button("彻底删除", role: .destructive) {
                            pendingPermanentAsset = asset
                        }
                    }
                }
            }
        }
        .navigationTitle("影像回收站")
        .toolbar {
            if !deletedMedia.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("清空", role: .destructive) {
                        showEmptyConfirm = true
                    }
                }
            }
        }
        .confirmationDialog("确认彻底删除？删除后将无法恢复，原始文件与数据库关联将一并清理。", isPresented: Binding(
            get: { pendingPermanentAsset != nil },
            set: { if !$0 { pendingPermanentAsset = nil } }
        ), titleVisibility: .visible) {
            Button("彻底删除", role: .destructive) {
                if let asset = pendingPermanentAsset {
                    try? MediaService.permanentlyDelete([asset], context: viewContext)
                    pendingPermanentAsset = nil
                    appState.showToast("已彻底删除并清理文件")
                }
            }
            Button("取消", role: .cancel) { pendingPermanentAsset = nil }
        }
        .confirmationDialog("确认清空回收站？所有已删除的照片和视频将被永久移除。", isPresented: $showEmptyConfirm, titleVisibility: .visible) {
            Button("全部彻底删除", role: .destructive) {
                try? MediaService.permanentlyDelete(Array(deletedMedia), context: viewContext)
                appState.showToast("已清空回收站")
            }
            Button("取消", role: .cancel) {}
        }
    }
}
