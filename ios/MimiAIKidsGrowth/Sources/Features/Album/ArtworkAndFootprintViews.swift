import CoreData
import MapKit
import PhotosUI
import SwiftUI

// MARK: - 作品收藏馆（支持拍照/导入 + Vision OCR + 家长核对修改）
struct ArtworkCollectionView: View {
    @Environment(\.managedObjectContext) private var viewContext
    let child: ChildProfile
    @State private var showAdd = false

    @FetchRequest private var artworks: FetchedResults<ArtworkRecord>

    init(child: ChildProfile) {
        self.child = child
        _artworks = FetchRequest<ArtworkRecord>(
            entity: ArtworkRecord.entity(),
            sortDescriptors: [NSSortDescriptor(key: "eventDate", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        List {
            if artworks.isEmpty {
                Text("暂无作品收藏，支持拍照扫描绘画、奖状与试卷并自动 OCR 识别")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(artworks) { item in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("[\(item.artworkType)] \(item.title)").font(.headline)
                            Spacer()
                            Text(item.eventDate.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        if let img = FileStorageManager.shared.loadImage(relativePath: item.imageRelativePath) {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFit()
                                .frame(maxHeight: 180)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        if let ocr = item.ocrText, !ocr.isEmpty {
                            Text("OCR 识别内容：\(ocr)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if let quote = item.childQuote, !quote.isEmpty {
                            Text("孩子原话：「\(quote)」")
                                .font(.caption)
                                .foregroundStyle(MimiTheme.primary)
                        }
                        if let review = item.parentReview, !review.isEmpty {
                            Text("家长评价：\(review)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .onDelete { offsets in
                    for idx in offsets {
                        artworks[idx].isDeletedFlag = true
                        artworks[idx].deletedAt = Date()
                    }
                    try? PersistenceController.shared.save(context: viewContext)
                }
            }
        }
        .navigationTitle("作品收藏馆")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            AddArtworkSheet(child: child)
        }
    }
}

private struct AddArtworkSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    @State private var artworkType = "绘画"
    @State private var title = ""
    @State private var descriptionText = ""
    @State private var childQuote = ""
    @State private var parentReview = ""
    @State private var ocrText = ""
    @State private var selectedItem: PhotosPickerItem?
    @State private var image: UIImage?
    @State private var isRecognizing = false

    private let types = ["绘画", "手工作品", "试卷", "奖状", "作业", "学校作品", "其他纪念品"]

    var body: some View {
        NavigationStack {
            Form {
                Picker("作品类型", selection: $artworkType) {
                    ForEach(types, id: \.self) { Text($0) }
                }
                TextField("作品标题", text: $title)
                TextField("说明", text: $descriptionText)
                TextField("孩子自己的原话", text: $childQuote)
                TextField("家长评价", text: $parentReview)

                Section("作品图片与 OCR") {
                    PhotosPicker("选择作品照片", selection: $selectedItem, matching: .images)
                    if let image {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 180)
                        Button(isRecognizing ? "识别中..." : "执行 OCR 文字识别") {
                            Task {
                                isRecognizing = true
                                if let text = try? await OCRService.recognizeText(from: image) {
                                    ocrText = text
                                }
                                isRecognizing = false
                            }
                        }
                        .disabled(isRecognizing)
                    }
                    TextEditor(text: $ocrText)
                        .frame(minHeight: 80)
                }
            }
            .navigationTitle("收藏作品")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else {
                            appState.activeError = .validationFailure("请输入作品标题")
                            return
                        }
                        let id = UUID()
                        var imagePath: String?
                        if let image {
                            imagePath = try? FileStorageManager.shared.saveImage(image, subfolder: .artworks, baseName: id.uuidString).originalPath
                        }
                        let now = Date()
                        let art = ArtworkRecord(context: viewContext)
                        art.id = id
                        art.childId = child.id
                        art.createdAt = now
                        art.updatedAt = now
                        art.eventDate = now
                        art.dataSource = "manual"
                        art.isDeletedFlag = false
                        art.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
                        art.artworkType = artworkType
                        art.title = trimmed
                        art.descriptionText = descriptionText.isEmpty ? nil : descriptionText
                        art.childQuote = childQuote.isEmpty ? nil : childQuote
                        art.parentReview = parentReview.isEmpty ? nil : parentReview
                        art.ageLabel = child.formattedAge
                        art.ocrText = ocrText.isEmpty ? nil : ocrText
                        art.isOCRVerified = true
                        art.imageRelativePath = imagePath
                        try? PersistenceController.shared.save(context: viewContext)
                        dismiss()
                    }
                }
            }
            .onChange(of: selectedItem) { newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let img = UIImage(data: data) {
                        await MainActor.run { self.image = img }
                    }
                }
            }
        }
    }
}

// MARK: - 人生足迹地图（默认私密，不公开展示）
struct FootprintMapView: View {
    @Environment(\.managedObjectContext) private var viewContext
    let child: ChildProfile
    @State private var showAdd = false
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 31.2304, longitude: 121.4737),
        span: MKCoordinateSpan(latitudeDelta: 12, longitudeDelta: 12)
    )

    @FetchRequest private var travels: FetchedResults<TravelRecord>

    init(child: ChildProfile) {
        self.child = child
        _travels = FetchRequest<TravelRecord>(
            entity: TravelRecord.entity(),
            sortDescriptors: [NSSortDescriptor(key: "eventDate", ascending: false)],
            predicate: NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        )
    }

    var body: some View {
        List {
            Section {
                Map(coordinateRegion: $region, annotationItems: travels.filter { $0.latitude != 0 || $0.longitude != 0 }) { item in
                    MapMarker(coordinate: CLLocationCoordinate2D(latitude: item.latitude, longitude: item.longitude), tint: MimiTheme.primary)
                }
                .frame(height: 220)
                .clipShape(RoundedRectangle(cornerRadius: 12))

                Text("隐私保护：所有位置足迹仅保存在本地家庭档案中，绝不公开展示。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("旅行与足迹记录（\(travels.count) 处）") {
                if travels.isEmpty {
                    Text("暂无足迹记录").foregroundStyle(.secondary)
                } else {
                    ForEach(travels) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(item.tripTitle).font(.headline)
                                Spacer()
                                Text(item.eventDate.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Text("\(item.city) · \(item.spotName)")
                                .font(.subheadline)
                                .foregroundStyle(MimiTheme.primary)
                            if let diary = item.diary, !diary.isEmpty {
                                Text(diary).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .onDelete { offsets in
                        for idx in offsets {
                            travels[idx].isDeletedFlag = true
                            travels[idx].deletedAt = Date()
                        }
                        try? PersistenceController.shared.save(context: viewContext)
                    }
                }
            }
        }
        .navigationTitle("人生足迹地图")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            AddTravelSheet(child: child)
        }
    }
}

private struct AddTravelSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    @State private var city = ""
    @State private var spotName = ""
    @State private var tripTitle = ""
    @State private var diary = ""
    @State private var eventDate = Date()

    var body: some View {
        NavigationStack {
            Form {
                TextField("城市（如 青岛）", text: $city)
                TextField("景点 / 地点", text: $spotName)
                TextField("旅行主题", text: $tripTitle)
                DatePicker("日期", selection: $eventDate, displayedComponents: .date)
                TextEditor(text: $diary).frame(minHeight: 80)
            }
            .navigationTitle("新增足迹")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        guard !city.isEmpty, !tripTitle.isEmpty else {
                            appState.activeError = .validationFailure("请填写城市和旅行主题")
                            return
                        }
                        let now = Date()
                        let rec = TravelRecord(context: viewContext)
                        rec.id = UUID()
                        rec.childId = child.id
                        rec.createdAt = now
                        rec.updatedAt = now
                        rec.eventDate = eventDate
                        rec.dataSource = "manual"
                        rec.isDeletedFlag = false
                        rec.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
                        rec.city = city
                        rec.spotName = spotName
                        rec.tripTitle = tripTitle
                        rec.diary = diary.isEmpty ? nil : diary
                        rec.isPrivateLocation = true
                        try? PersistenceController.shared.save(context: viewContext)
                        dismiss()
                    }
                }
            }
        }
    }
}
