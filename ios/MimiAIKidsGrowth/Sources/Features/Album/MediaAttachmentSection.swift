import CoreData
import PhotosUI
import SwiftUI

struct PendingMediaAttachment: Identifiable {
    let id = UUID()
    let mediaType: String // "photo" | "video"
    var image: UIImage?
    var rawData: Data?
    var videoURL: URL?
    var thumbnail: UIImage?
}

/// 可复用的成长记录附件选择器（新增成长记录时直接选照片/视频/拍照/录像）
struct MediaAttachmentPickerSection: View {
    @Binding var attachments: [PendingMediaAttachment]

    @State private var pickedPhotos: [PhotosPickerItem] = []
    @State private var pickedVideos: [PhotosPickerItem] = []
    @State private var showPhotoCamera = false
    @State private var showVideoCamera = false

    var body: some View {
        Section("关联照片与视频（可选，离线可用）") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    PhotosPicker(selection: $pickedPhotos, maxSelectionCount: 12, matching: .images) {
                        Label("选照片", systemImage: "photo.badge.plus")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.bordered)

                    PhotosPicker(selection: $pickedVideos, maxSelectionCount: 4, matching: .videos) {
                        Label("选视频", systemImage: "video.badge.plus")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.bordered)

                    Button { showPhotoCamera = true } label: {
                        Label("拍照", systemImage: "camera")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.bordered)

                    Button { showVideoCamera = true } label: {
                        Label("录像", systemImage: "video")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                }
            }

            if !attachments.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(attachments) { item in
                            ZStack(alignment: .topTrailing) {
                                if let thumb = item.thumbnail ?? item.image {
                                    Image(uiImage: thumb)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 74, height: 74)
                                        .clipped()
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                        .overlay(alignment: .bottomLeading) {
                                            if item.mediaType == "video" {
                                                Image(systemName: "play.circle.fill")
                                                    .foregroundStyle(.white)
                                                    .padding(4)
                                            }
                                        }
                                }
                                Button {
                                    attachments.removeAll { $0.id == item.id }
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundStyle(.white, .black.opacity(0.6))
                                }
                                .offset(x: 4, y: -4)
                            }
                        }
                    }
                    .padding(.vertical, 4)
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
                            attachments.append(PendingMediaAttachment(mediaType: "photo", image: img, rawData: data, thumbnail: img))
                        }
                    }
                }
                await MainActor.run { pickedPhotos = [] }
            }
        }
        .onChange(of: pickedVideos) { newItems in
            guard !newItems.isEmpty else { return }
            Task {
                for item in newItems {
                    if let movie = try? await item.loadTransferable(type: VideoTransferable.self) {
                        let thumb = VideoExportService.generateVideoThumbnail(from: movie.url)
                        await MainActor.run {
                            attachments.append(PendingMediaAttachment(mediaType: "video", videoURL: movie.url, thumbnail: thumb))
                        }
                    }
                }
                await MainActor.run { pickedVideos = [] }
            }
        }
        .sheet(isPresented: $showPhotoCamera) {
            CameraPicker(mediaTypes: ["public.image"]) { img in
                attachments.append(PendingMediaAttachment(mediaType: "photo", image: img, thumbnail: img))
            }
        }
        .sheet(isPresented: $showVideoCamera) {
            CameraPicker(mediaTypes: ["public.movie"]) { _ in } onVideoCaptured: { url in
                let thumb = VideoExportService.generateVideoThumbnail(from: url)
                attachments.append(PendingMediaAttachment(mediaType: "video", videoURL: url, thumbnail: thumb))
            }
        }
    }
}

/// 在成长记录详情/列表中展示关联的照片和视频缩略图，并支持点击直接查看
struct RecordMediaStripView: View {
    @Environment(\.managedObjectContext) private var viewContext
    let child: ChildProfile
    let entityName: String
    let recordId: UUID

    @State private var selectedAsset: MediaAsset?

    var body: some View {
        let items = MediaService.fetchLinkedMedia(forEntity: entityName, recordId: recordId, context: viewContext)
        if !items.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(items) { asset in
                        let thumb = FileStorageManager.shared.loadImage(
                            relativePath: asset.thumbnailRelativePath ?? asset.originalRelativePath,
                            encrypted: asset.isEncrypted
                        )
                        Button {
                            selectedAsset = asset
                        } label: {
                            ZStack(alignment: .bottomTrailing) {
                                if let thumb {
                                    Image(uiImage: thumb)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 64, height: 64)
                                        .clipped()
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                } else {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(MimiTheme.subtleFill)
                                        .frame(width: 64, height: 64)
                                        .overlay {
                                            Image(systemName: asset.mediaType == "video" ? "video.fill" : "photo")
                                        }
                                }
                                if asset.mediaType == "video" {
                                    Image(systemName: "play.circle.fill")
                                        .font(.caption)
                                        .foregroundStyle(.white)
                                        .padding(4)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .sheet(item: $selectedAsset) { asset in
                MediaDetailSheet(asset: asset, child: child)
            }
        }
    }
}
