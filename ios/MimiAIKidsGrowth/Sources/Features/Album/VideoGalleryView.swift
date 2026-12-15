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
            let copy = FileManager.default.temporaryDirectory.appendingPathComponent("vid_\(UUID().uuidString).mp4")
            try FileManager.default.copyItem(at: received.file, to: copy)
            return Self(url: copy)
        }
    }
}

struct VideoGalleryView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState
    let child: ChildProfile

    @State private var selectedVideoItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var playingAsset: MediaAsset?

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
                Text("暂无成长视频，点击右上角导入或拍摄").foregroundStyle(.secondary)
            } else {
                ForEach(videos) { video in
                    HStack(spacing: 12) {
                        if let thumb = FileStorageManager.shared.loadImage(relativePath: video.thumbnailRelativePath) {
                            Image(uiImage: thumb)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 72, height: 54)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        } else {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(MimiTheme.subtleFill)
                                .frame(width: 72, height: 54)
                                .overlay { Image(systemName: "video.fill") }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(video.title).font(.headline)
                            Text("\(video.eventDate.formatted(date: .abbreviated, time: .omitted)) · \(Int(video.durationSeconds))秒")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button {
                            playingAsset = video
                        } label: {
                            Image(systemName: "play.circle.fill")
                                .font(.title2)
                                .foregroundStyle(MimiTheme.primary)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 4)
                }
                .onDelete { offsets in
                    for idx in offsets {
                        videos[idx].isDeletedFlag = true
                        videos[idx].deletedAt = Date()
                    }
                    try? PersistenceController.shared.save(context: viewContext)
                }
            }
        }
        .navigationTitle("视频管理")
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                PhotosPicker(selection: $selectedVideoItem, matching: .videos) {
                    Image(systemName: "video.badge.plus")
                }
                Button { showCamera = true } label: {
                    Image(systemName: "camera")
                }
            }
        }
        .onChange(of: selectedVideoItem) { newItem in
            guard let newItem else { return }
            Task {
                if let movie = try? await newItem.loadTransferable(type: VideoTransferable.self) {
                    await MainActor.run {
                        saveVideo(from: movie.url, title: "导入视频")
                    }
                }
                await MainActor.run { selectedVideoItem = nil }
            }
        }
        .sheet(isPresented: $showCamera) {
            CameraPicker(mediaTypes: ["public.movie"]) { _ in } onVideoCaptured: { url in
                saveVideo(from: url, title: "拍摄视频")
            }
        }
        .sheet(item: $playingAsset) { asset in
            VideoPlayerDetailSheet(asset: asset)
        }
    }

    private func saveVideo(from tempURL: URL, title: String) {
        let id = UUID()
        let fileName = "\(id.uuidString).mp4"
        do {
            let savedPath = try FileStorageManager.shared.copyFile(from: tempURL, subfolder: .videos, fileName: fileName, encrypt: false)
            let localURL = FileStorageManager.shared.fileURL(for: savedPath)
            var thumbPath: String?
            if let thumb = VideoExportService.generateVideoThumbnail(from: localURL) {
                thumbPath = try? FileStorageManager.shared.saveImage(thumb, subfolder: .thumbnails, baseName: "vthumb_\(id.uuidString)", encrypt: false).originalPath
            }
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
            asset.mediaType = "video"
            asset.title = title
            asset.category = "日常"
            asset.originalRelativePath = savedPath
            asset.thumbnailRelativePath = thumbPath
            asset.isEncrypted = false
            asset.durationSeconds = VideoExportService.videoDurationSeconds(from: localURL)
            asset.fileSizeBytes = FileStorageManager.shared.fileSize(relativePath: savedPath)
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

private struct VideoPlayerDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    let asset: MediaAsset

    var body: some View {
        let url = FileStorageManager.shared.fileURL(for: asset.originalRelativePath)
        NavigationStack {
            VStack(spacing: 16) {
                VideoPlayer(player: AVPlayer(url: url))
                    .frame(height: 320)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                ShareLink(item: url) {
                    Label("完整导出视频", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.borderedProminent)
                Spacer()
            }
            .padding()
            .navigationTitle(asset.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("关闭") { dismiss() } }
            }
        }
    }
}
