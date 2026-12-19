import CoreData
import Foundation
import ImageIO
import UIKit

/// 统一照片与视频管理服务：离线可用、EXIF 拍摄时间读取、持久化文件存储、成长记录双向关联、安全回收站清理
enum MediaService {
    static let growthStages: [String] = [
        "出生与新生儿",
        "婴儿期 (0-1岁)",
        "幼儿期 (1-3岁)",
        "学龄前 (3-6岁)",
        "小学时光",
        "初中时光",
        "高中时光",
        "成年纪念"
    ]

    static func defaultGrowthStage(forAgeMonths months: Int) -> String {
        switch months {
        case ..<1: return "出生与新生儿"
        case 1..<12: return "婴儿期 (0-1岁)"
        case 12..<36: return "幼儿期 (1-3岁)"
        case 36..<72: return "学龄前 (3-6岁)"
        case 72..<144: return "小学时光"
        case 144..<180: return "初中时光"
        case 180..<216: return "高中时光"
        default: return "成年纪念"
        }
    }

    static func extractCaptureDate(from imageData: Data) -> Date? {
        guard let source = CGImageSourceCreateWithData(imageData as CFData, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let exif = props[kCGImagePropertyExifDictionary] as? [CFString: Any],
              let dateStr = exif[kCGImagePropertyExifDateTimeOriginal] as? String else {
            return nil
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy:MM:dd HH:mm:ss"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.date(from: dateStr)
    }

    @discardableResult
    static func importPhoto(
        image: UIImage,
        rawData: Data? = nil,
        child: ChildProfile,
        title: String = "成长照片",
        caption: String? = nil,
        growthStage: String? = nil,
        captureDate: Date? = nil,
        linkedEntity: String? = nil,
        linkedRecordId: UUID? = nil,
        context: NSManagedObjectContext,
        storage: FileStorageManager = .shared
    ) throws -> MediaAsset {
        let settings = PersistenceController.shared.ensureAppSettings()
        let encrypt = settings.encryptMediaFiles
        let id = UUID()

        let resolvedDate = captureDate ?? (rawData.flatMap { extractCaptureDate(from: $0) }) ?? Date()
        let saved = try storage.saveImage(image, subfolder: .photos, baseName: id.uuidString, encrypt: encrypt)

        let months = max(0, Calendar.current.dateComponents([.month], from: child.birthday, to: resolvedDate).month ?? 0)
        let now = Date()
        let asset = MediaAsset(context: context)
        asset.id = id
        asset.childId = child.id
        asset.createdAt = now
        asset.updatedAt = now
        asset.eventDate = resolvedDate
        asset.dataSource = "import"
        asset.isDeletedFlag = false
        asset.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
        asset.mediaType = "photo"
        asset.title = title
        asset.caption = caption
        asset.category = "日常"
        asset.originalRelativePath = saved.originalPath
        asset.thumbnailRelativePath = saved.thumbnailPath
        asset.isEncrypted = encrypt
        asset.isFavorite = false
        asset.isCover = false
        asset.fileSizeBytes = storage.fileSize(relativePath: saved.originalPath)
        asset.ageMonthsAtCapture = Int32(months)
        asset.growthStage = growthStage ?? defaultGrowthStage(forAgeMonths: months)
        asset.linkedRecordId = linkedRecordId
        asset.linkedRecordType = linkedEntity

        let meta = PhotoMetadata(context: context)
        meta.id = UUID()
        meta.createdAt = now
        meta.updatedAt = now
        meta.eventDate = resolvedDate
        meta.dataSource = "import"
        meta.isDeletedFlag = false
        meta.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
        meta.mediaAssetId = id
        meta.capturedAt = resolvedDate
        meta.pixelWidth = Int32(image.size.width * image.scale)
        meta.pixelHeight = Int32(image.size.height * image.scale)

        if let linkedEntity, let linkedRecordId {
            createRelationship(mediaId: id, targetEntity: linkedEntity, targetRecordId: linkedRecordId, context: context)
        }

        try PersistenceController.shared.save(context: context)
        return asset
    }

    @discardableResult
    static func importVideo(
        from sourceURL: URL,
        child: ChildProfile,
        title: String = "成长视频",
        caption: String? = nil,
        growthStage: String? = nil,
        captureDate: Date? = nil,
        linkedEntity: String? = nil,
        linkedRecordId: UUID? = nil,
        context: NSManagedObjectContext,
        storage: FileStorageManager = .shared
    ) throws -> MediaAsset {
        let id = UUID()
        let ext = sourceURL.pathExtension.isEmpty ? "mp4" : sourceURL.pathExtension.lowercased()
        let fileName = "\(id.uuidString).\(ext)"
        let savedPath = try storage.copyFile(from: sourceURL, subfolder: .videos, fileName: fileName, encrypt: false)
        let localURL = storage.fileURL(for: savedPath)

        var thumbPath: String?
        if let thumb = VideoExportService.generateVideoThumbnail(from: localURL) {
            thumbPath = try? storage.saveImage(thumb, subfolder: .thumbnails, baseName: "vthumb_\(id.uuidString)", encrypt: false).originalPath
        }

        let resolvedDate = captureDate ?? Date()
        let months = max(0, Calendar.current.dateComponents([.month], from: child.birthday, to: resolvedDate).month ?? 0)
        let duration = VideoExportService.videoDurationSeconds(from: localURL)
        let now = Date()

        let asset = MediaAsset(context: context)
        asset.id = id
        asset.childId = child.id
        asset.createdAt = now
        asset.updatedAt = now
        asset.eventDate = resolvedDate
        asset.dataSource = "import"
        asset.isDeletedFlag = false
        asset.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
        asset.mediaType = "video"
        asset.title = title
        asset.caption = caption
        asset.category = "日常"
        asset.originalRelativePath = savedPath
        asset.thumbnailRelativePath = thumbPath
        asset.isEncrypted = false
        asset.isFavorite = false
        asset.isCover = false
        asset.durationSeconds = duration.isNaN ? 0 : duration
        asset.fileSizeBytes = storage.fileSize(relativePath: savedPath)
        asset.ageMonthsAtCapture = Int32(months)
        asset.growthStage = growthStage ?? defaultGrowthStage(forAgeMonths: months)
        asset.linkedRecordId = linkedRecordId
        asset.linkedRecordType = linkedEntity

        let meta = VideoMetadata(context: context)
        meta.id = UUID()
        meta.createdAt = now
        meta.updatedAt = now
        meta.eventDate = resolvedDate
        meta.dataSource = "import"
        meta.isDeletedFlag = false
        meta.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
        meta.mediaAssetId = id
        meta.durationSeconds = asset.durationSeconds
        meta.hasAudioTrack = true

        if let linkedEntity, let linkedRecordId {
            createRelationship(mediaId: id, targetEntity: linkedEntity, targetRecordId: linkedRecordId, context: context)
        }

        try PersistenceController.shared.save(context: context)
        return asset
    }

    static func linkMedia(_ asset: MediaAsset, toEntity entityName: String, recordId: UUID, context: NSManagedObjectContext) throws {
        asset.linkedRecordType = entityName
        asset.linkedRecordId = recordId
        asset.updatedAt = Date()

        let req = NSFetchRequest<MediaRelationship>(entityName: "MediaRelationship")
        req.predicate = NSPredicate(
            format: "mediaAssetId == %@ AND targetEntity == %@ AND targetRecordId == %@ AND isDeletedFlag == NO",
            asset.id as CVarArg, entityName, recordId as CVarArg
        )
        if ((try? context.count(for: req)) ?? 0) == 0 {
            createRelationship(mediaId: asset.id, targetEntity: entityName, targetRecordId: recordId, context: context)
        }
        try PersistenceController.shared.save(context: context)
    }

    static func fetchLinkedMedia(forEntity entityName: String, recordId: UUID, context: NSManagedObjectContext) -> [MediaAsset] {
        let relReq = NSFetchRequest<MediaRelationship>(entityName: "MediaRelationship")
        relReq.predicate = NSPredicate(
            format: "targetEntity == %@ AND targetRecordId == %@ AND isDeletedFlag == NO",
            entityName, recordId as CVarArg
        )
        let relIDs = ((try? context.fetch(relReq)) ?? []).compactMap(\.mediaAssetId)

        let assetReq = NSFetchRequest<MediaAsset>(entityName: "MediaAsset")
        assetReq.sortDescriptors = [NSSortDescriptor(key: "eventDate", ascending: false)]
        if relIDs.isEmpty {
            assetReq.predicate = NSPredicate(format: "linkedRecordId == %@ AND isDeletedFlag == NO", recordId as CVarArg)
        } else {
            assetReq.predicate = NSPredicate(format: "(id IN %@ OR linkedRecordId == %@) AND isDeletedFlag == NO", relIDs, recordId as CVarArg)
        }
        return (try? context.fetch(assetReq)) ?? []
    }

    static func setAsCover(_ asset: MediaAsset, childId: UUID, context: NSManagedObjectContext) throws {
        let req = NSFetchRequest<MediaAsset>(entityName: "MediaAsset")
        req.predicate = NSPredicate(format: "childId == %@ AND isCover == YES AND isDeletedFlag == NO", childId as CVarArg)
        for existing in (try? context.fetch(req)) ?? [] {
            existing.isCover = false
        }
        asset.isCover = true
        asset.updatedAt = Date()
        try PersistenceController.shared.save(context: context)
    }

    static func softDelete(_ assets: [MediaAsset], context: NSManagedObjectContext) throws {
        let now = Date()
        for asset in assets {
            asset.isDeletedFlag = true
            asset.deletedAt = now
            asset.updatedAt = now
        }
        try PersistenceController.shared.save(context: context)
    }

    static func restore(_ assets: [MediaAsset], context: NSManagedObjectContext) throws {
        let now = Date()
        for asset in assets {
            asset.isDeletedFlag = false
            asset.deletedAt = nil
            asset.updatedAt = now
        }
        try PersistenceController.shared.save(context: context)
    }

    static func permanentlyDelete(_ assets: [MediaAsset], context: NSManagedObjectContext, storage: FileStorageManager = .shared) throws {
        for asset in assets {
            storage.deleteFile(relativePath: asset.originalRelativePath)
            storage.deleteFile(relativePath: asset.thumbnailRelativePath)

            let relReq = NSFetchRequest<MediaRelationship>(entityName: "MediaRelationship")
            relReq.predicate = NSPredicate(format: "mediaAssetId == %@", asset.id as CVarArg)
            for rel in (try? context.fetch(relReq)) ?? [] {
                context.delete(rel)
            }

            let photoMetaReq = NSFetchRequest<PhotoMetadata>(entityName: "PhotoMetadata")
            photoMetaReq.predicate = NSPredicate(format: "mediaAssetId == %@", asset.id as CVarArg)
            for m in (try? context.fetch(photoMetaReq)) ?? [] {
                context.delete(m)
            }

            let videoMetaReq = NSFetchRequest<VideoMetadata>(entityName: "VideoMetadata")
            videoMetaReq.predicate = NSPredicate(format: "mediaAssetId == %@", asset.id as CVarArg)
            for m in (try? context.fetch(videoMetaReq)) ?? [] {
                context.delete(m)
            }

            context.delete(asset)
        }
        try PersistenceController.shared.save(context: context)
    }

    private static func createRelationship(mediaId: UUID, targetEntity: String, targetRecordId: UUID, context: NSManagedObjectContext) {
        let now = Date()
        let rel = MediaRelationship(context: context)
        rel.id = UUID()
        rel.createdAt = now
        rel.updatedAt = now
        rel.eventDate = now
        rel.dataSource = "manual"
        rel.isDeletedFlag = false
        rel.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
        rel.mediaAssetId = mediaId
        rel.targetEntity = targetEntity
        rel.targetRecordId = targetRecordId
    }
}
