import CoreData
import SwiftUI

/// 2.0 成长纪录片生成器：按主题推荐素材、自由勾选与排序、合成预览与导出（不修改原始媒体）
struct DocumentaryBuilderView: View {
    @EnvironmentObject private var appState: AppState
    let child: ChildProfile

    @FetchRequest private var photos: FetchedResults<MediaAsset>
    @State private var selectedTheme = "出生至今成长纪录片"
    @State private var selectedPhotoIDs: [UUID] = []
    @State private var subtitleText = ""
    @State private var isGenerating = false
    @State private var exportedURL: URL?

    private let themes = [
        "一岁成长纪录片",
        "五岁成长纪录片",
        "幼儿园成长纪录片",
        "生日纪念片",
        "家庭旅行纪录片",
        "出生至今成长纪录片"
    ]

    init(child: ChildProfile) {
        self.child = child
        _photos = FetchRequest<MediaAsset>(
            entity: MediaAsset.entity(),
            sortDescriptors: [NSSortDescriptor(key: "eventDate", ascending: true)],
            predicate: NSPredicate(format: "childId == %@ AND mediaType == 'photo' AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        List {
            Section("纪录片主题与片头字幕") {
                Picker("主题模板", selection: $selectedTheme) {
                    ForEach(themes, id: \.self) { Text($0) }
                }
                TextField("片头/字幕寄语（可选）", text: $subtitleText)
                Button("智能推荐素材") {
                    selectedPhotoIDs = Array(photos.prefix(8).map(\.id))
                }
            }

            Section("选择并排序素材（已选 \(selectedPhotoIDs.count) 张，绝不修改原图）") {
                if photos.isEmpty {
                    Text("请先在「照片管理」中导入成长照片").foregroundStyle(.secondary)
                } else {
                    ForEach(photos) { asset in
                        HStack {
                            Button {
                                if let idx = selectedPhotoIDs.firstIndex(of: asset.id) {
                                    selectedPhotoIDs.remove(at: idx)
                                } else {
                                    selectedPhotoIDs.append(asset.id)
                                }
                            } label: {
                                Image(systemName: selectedPhotoIDs.contains(asset.id) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(selectedPhotoIDs.contains(asset.id) ? MimiTheme.primary : .secondary)
                            }
                            .buttonStyle(.plain)

                            VStack(alignment: .leading) {
                                Text(asset.title).font(.subheadline)
                                Text("\(asset.eventDate.formatted(date: .abbreviated, time: .omitted)) · \(asset.ageMonthsAtCapture)个月")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }

            Section {
                Button {
                    Task { await buildDocumentary() }
                } label: {
                    HStack {
                        if isGenerating { ProgressView() }
                        Text(isGenerating ? "正在合成成长纪录片..." : "生成成长纪录片 (MP4)")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(selectedPhotoIDs.isEmpty || isGenerating)

                if let exportedURL {
                    ShareLink(item: exportedURL) {
                        Label("导出成长纪录片", systemImage: "film.stack")
                    }
                }
            }
        }
        .navigationTitle("成长纪录片")
    }

    private func buildDocumentary() async {
        isGenerating = true
        defer { isGenerating = false }

        let orderedImages: [UIImage] = selectedPhotoIDs.compactMap { id in
            guard let asset = photos.first(where: { $0.id == id }) else { return nil }
            return FileStorageManager.shared.loadImage(relativePath: asset.originalRelativePath, encrypted: asset.isEncrypted)
        }

        do {
            let url = try await VideoExportService.createSlideshowVideo(images: orderedImages, secondsPerPhoto: 2.2)
            exportedURL = url
            appState.showToast("「\(selectedTheme)」已生成")
        } catch let err as AppError {
            appState.activeError = err
        } catch {
            appState.activeError = .storageFailure(error.localizedDescription)
        }
    }
}
