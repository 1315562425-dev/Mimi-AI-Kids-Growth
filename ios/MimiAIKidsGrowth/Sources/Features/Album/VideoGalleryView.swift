import AVKit
import CoreData
import PhotosUI
import SwiftUI

struct VideoTransferable: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { movie in
            SentTransferredFile(movie.url)
        } importing: { received in
            let ext = received.file.pathExtension.isEmpty ? "mp4" : received.file.pathExtension
            let copy = FileManager.default.temporaryDirectory.appendingPathComponent("vid_\(UUID().uuidString).\(ext)")
            try FileManager.default.copyItem(at: received.file, to: copy)
            return Self(url: copy)
        }
    }
}

struct VideoGalleryView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState
    let child: ChildProfile

    @State private var selectedVideoItems: [PhotosPickerItem] = []
    @State private var showCamera = false
    @State private var inspectingAsset: MediaAsset?

    @State private var isSelecting = false
    @State private var selectedIDs: Set<UUID> = []
    @State private var showBatchDeleteConfirm = false
    @State private var pendingDeleteAsset: MediaAsset?

    @FetchRequest private var videos: FetchedResults<MediaAsset>

    init(child: ChildProfile) {
        self.child = child
        _videos = FetchRequest<MediaAsset>(
            entity: MediaAsset.entity(),
            sortDescriptors: [NSSortDescriptor(key: "eventDate", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND mediaType == 'video' AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        List {
            if videos.isEmpty {
                Text("暂无成长视频，点击右上角从相册导入或相机录制").foregroundStyle(.secondary)
            } else {
                ForEach(videos) { video in
                    let isSelected = selectedIDs.contains(video.id)
                    HStack(spacing: 12) {
                        if isSelecting {
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(isSelected ? MimiTheme.primary : .secondary)
                        }

                        if let thumb = FileStorageManager.shared.loadImage(relativePath: video.thumbnailRelativePath) {
                            Image(uiImage: thumb)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 78, height: 56)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .overlay {
                                    Image(systemName: "play.circle.fill")
                                        .foregroundStyle(.white)
                                }
                        } else {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(MimiTheme.subtleFill)
                                .frame(width: 78, height: 56)
                                .overlay { Image(systemName: "video.fill") }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(video.title).font(.headline)
                            Text("\(video.eventDate.formatted(date: .abbreviated, time: .omitted)) · \(Int(video.durationSeconds))秒 · \(video.growthStage ?? "日常")")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if isSelecting {
                            if isSelected { selectedIDs.remove(video.id) } else { selectedIDs.insert(video.id) }
                        } else {
                            inspectingAsset = video
                        }
                    }
                    .swipeActions(edge: .trailing) {
                        Button("删除", role: .destructive) {
                            pendingDeleteAsset = video
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle("视频管理")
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
                    PhotosPicker(selection: $selectedVideoItems, maxSelectionCount: 6, matching: .videos) {
                        Image(systemName: "video.badge.plus")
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
        .onChange(of: selectedVideoItems) { newItems in
            guard !newItems.isEmpty else { return }
            Task {
                for item in newItems {
                    if let movie = try? await item.loadTransferable(type: VideoTransferable.self) {
                        await MainActor.run {
                            saveVideo(from: movie.url, title: "导入视频")
                            try? FileManager.default.removeItem(at: movie.url)
                        }
                    }
                }
                await MainActor.run {
                    selectedVideoItems = []
                    appState.showToast("视频已永久保存到本地档案")
                }
            }
        }
        .sheet(isPresented: $showCamera) {
            CameraPicker(mediaTypes: ["public.movie"]) { _ in } onVideoCaptured: { url in
                saveVideo(from: url, title: "拍摄视频")
            }
        }
        .sheet(item: $inspectingAsset) { asset in
            MediaDetailSheet(asset: asset, child: child)
        }
        .confirmationDialog("确认删除此视频？", isPresented: Binding(
            get: { pendingDeleteAsset != nil },
            set: { if !$0 { pendingDeleteAsset = nil } }
        ), titleVisibility: .visible) {
            Button("移入回收站（可恢复）", role: .destructive) {
                if let target = pendingDeleteAsset {
                    try? MediaService.softDelete([target], context: viewContext)
                    pendingDeleteAsset = nil
                    appState.triggerRefresh()
                    appState.showToast("已移入回收站")
                }
            }
            Button("取消", role: .cancel) { pendingDeleteAsset = nil }
        }
        .confirmationDialog("确认将选中的 \(selectedIDs.count) 个视频移入回收站？", isPresented: $showBatchDeleteConfirm, titleVisibility: .visible) {
            Button("移入回收站（可恢复）", role: .destructive) {
                let targets = videos.filter { selectedIDs.contains($0.id) }
                try? MediaService.softDelete(targets, context: viewContext)
                isSelecting = false
                selectedIDs.removeAll()
                appState.triggerRefresh()
                appState.showToast("已批量移入回收站")
            }
            Button("取消", role: .cancel) {}
        }
    }

    private func saveVideo(from tempURL: URL, title: String) {
        do {
            _ = try MediaService.importVideo(
                from: tempURL,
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
