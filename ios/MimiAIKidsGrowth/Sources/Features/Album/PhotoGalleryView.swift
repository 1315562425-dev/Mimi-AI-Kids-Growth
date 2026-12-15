import CoreData
import PhotosUI
import SwiftUI

struct PhotoGalleryView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    @State private var selectedItems: [PhotosPickerItem] = []
    @State private var showCamera = false
    @State private var showTrash = false
    @State private var onlyFavorites = false
    @State private var searchText = ""
    @State private var selectedPhoto: MediaAsset?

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
                asset.category.localizedCaseInsensitiveContains(searchText)
            return favOK && searchOK
        }

        ScrollView {
            if filtered.isEmpty {
                MimiEmptyStateView(
                    icon: "photo.on.rectangle.angled",
                    title: "还没有成长照片",
                    subtitle: "支持批量导入或直接拍摄，原图将安全保存在本地文件系统。"
                )
            } else {
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(filtered) { asset in
                        let img = FileStorageManager.shared.loadImage(
                            relativePath: asset.thumbnailRelativePath ?? asset.originalRelativePath,
                            encrypted: asset.isEncrypted
                        )
                        Button {
                            selectedPhoto = asset
                        } label: {
                            ZStack(alignment: .bottomTrailing) {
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
                                if asset.isFavorite {
                                    Image(systemName: "heart.fill")
                                        .font(.caption)
                                        .foregroundStyle(.red)
                                        .padding(6)
                                }
                            }
                        }
                    }
                }
                .padding()
            }
        }
        .searchable(text: $searchText, prompt: "搜索照片标题、说明或分类")
        .navigationTitle("照片管理")
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    onlyFavorites.toggle()
                } label: {
                    Image(systemName: onlyFavorites ? "heart.fill" : "heart")
                }

                PhotosPicker(selection: $selectedItems, maxSelectionCount: 20, matching: .images) {
                    Image(systemName: "photo.badge.plus")
                }

                Button {
                    showCamera = true
                } label: {
                    Image(systemName: "camera")
                }

                NavigationLink {
                    PhotoTrashView(child: child)
                } label: {
                    Image(systemName: "trash")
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
                savePhoto(image, title: "随手拍")
            }
        }
        .sheet(item: $selectedPhoto) { asset in
            PhotoDetailSheet(asset: asset)
        }
    }

    private func importPickedPhotos(_ items: [PhotosPickerItem]) async {
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self),
               let image = UIImage(data: data) {
                await MainActor.run {
                    savePhoto(image, title: "导入照片")
                }
            }
        }
    }

    private func savePhoto(_ image: UIImage, title: String) {
        let settings = PersistenceController.shared.ensureAppSettings()
        let encrypt = settings.encryptMediaFiles
        let id = UUID()
        do {
            let saved = try FileStorageManager.shared.saveImage(image, subfolder: .photos, baseName: id.uuidString, encrypt: encrypt)
            let now = Date()
            let asset = MediaAsset(context: viewContext)
            asset.id = id
            asset.childId = child.id
            asset.createdAt = now
            asset.updatedAt = now
            asset.eventDate = now
            asset.dataSource = "import"
            asset.isDeletedFlag = false
            asset.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
            asset.mediaType = "photo"
            asset.title = title
            asset.category = "日常"
            asset.originalRelativePath = saved.originalPath
            asset.thumbnailRelativePath = saved.thumbnailPath
            asset.isEncrypted = encrypt
            asset.isFavorite = false
            asset.fileSizeBytes = FileStorageManager.shared.fileSize(relativePath: saved.originalPath)
            asset.ageMonthsAtCapture = Int32(child.ageInMonthsNow)
            try PersistenceController.shared.save(context: viewContext)
            appState.triggerRefresh()
        } catch let error as AppError {
            appState.activeError = error
        } catch {
            appState.activeError = .storageFailure(error.localizedDescription)
        }
    }
}

private struct PhotoDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    @ObservedObject var asset: MediaAsset
    @State private var title: String = ""
    @State private var caption: String = ""
    @State private var category: String = "日常"
    @State private var tags: String = ""

    var body: some View {
        NavigationStack {
            Form {
                if let img = FileStorageManager.shared.loadImage(relativePath: asset.originalRelativePath, encrypted: asset.isEncrypted) {
                    Section {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 260)
                            .frame(maxWidth: .infinity)
                    }
                }
                Section("照片信息") {
                    TextField("标题", text: $title)
                    TextField("说明", text: $caption)
                    TextField("分类", text: $category)
                    TextField("标签（逗号分隔）", text: $tags)
                    Toggle("收藏", isOn: $asset.isFavorite)
                }
                Section {
                    Button("移入回收站", role: .destructive) {
                        asset.isDeletedFlag = true
                        asset.deletedAt = Date()
                        try? PersistenceController.shared.save(context: viewContext)
                        appState.triggerRefresh()
                        dismiss()
                    }
                }
            }
            .navigationTitle("照片详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("关闭") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        asset.title = title
                        asset.caption = caption.isEmpty ? nil : caption
                        asset.category = category
                        asset.tagsJSON = tags.isEmpty ? nil : tags
                        asset.updatedAt = Date()
                        try? PersistenceController.shared.save(context: viewContext)
                        dismiss()
                    }
                }
            }
            .onAppear {
                title = asset.title
                caption = asset.caption ?? ""
                category = asset.category
                tags = asset.tagsJSON ?? ""
            }
        }
    }
}

struct PhotoTrashView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState
    let child: ChildProfile

    @FetchRequest private var deletedPhotos: FetchedResults<MediaAsset>

    init(child: ChildProfile) {
        self.child = child
        _deletedPhotos = FetchRequest<MediaAsset>(
            entity: MediaAsset.entity(),
            sortDescriptors: [NSSortDescriptor(key: "deletedAt", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == YES", child.id as CVarArg)
        )
    }

    var body: some View {
        List {
            if deletedPhotos.isEmpty {
                Text("回收站为空").foregroundStyle(.secondary)
            } else {
                ForEach(deletedPhotos) { asset in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(asset.title).font(.headline)
                            Text("原件保留中，可恢复或彻底删除").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("恢复") {
                            asset.isDeletedFlag = false
                            asset.deletedAt = nil
                            try? PersistenceController.shared.save(context: viewContext)
                            appState.triggerRefresh()
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .onDelete { offsets in
                    for idx in offsets {
                        let asset = deletedPhotos[idx]
                        FileStorageManager.shared.deleteFile(relativePath: asset.originalRelativePath)
                        FileStorageManager.shared.deleteFile(relativePath: asset.thumbnailRelativePath)
                        viewContext.delete(asset)
                    }
                    try? PersistenceController.shared.save(context: viewContext)
                }
            }
        }
        .navigationTitle("相册回收站")
        .toolbar {
            if !deletedPhotos.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("清空", role: .destructive) {
                        for asset in deletedPhotos {
                            FileStorageManager.shared.deleteFile(relativePath: asset.originalRelativePath)
                            FileStorageManager.shared.deleteFile(relativePath: asset.thumbnailRelativePath)
                            viewContext.delete(asset)
                        }
                        try? PersistenceController.shared.save(context: viewContext)
                    }
                }
            }
        }
    }
}
