import CoreData
import Foundation

struct IntegrityIssue: Identifiable {
    let id = UUID()
    let category: String
    let description: String
    let canAutoRepair: Bool
}

struct IntegrityCheckReport {
    let checkedAt: Date
    let schemaVersion: Int32
    let totalMediaChecked: Int
    let issues: [IntegrityIssue]

    var isHealthy: Bool { issues.isEmpty }
}

/// 2.0 数据完整性检查服务：检查文件缺失、缩略图缺失、附件断链、备份状态与版本
enum DataIntegrityService {
    static func runFullCheck(context: NSManagedObjectContext) -> IntegrityCheckReport {
        var issues: [IntegrityIssue] = []
        let fm = FileManager.default

        let mediaReq = NSFetchRequest<MediaAsset>(entityName: "MediaAsset")
        mediaReq.predicate = NSPredicate(format: "isDeletedFlag == NO")
        let mediaItems = (try? context.fetch(mediaReq)) ?? []

        for item in mediaItems {
            let origURL = FileStorageManager.shared.fileURL(for: item.originalRelativePath)
            if !fm.fileExists(atPath: origURL.path) {
                issues.append(IntegrityIssue(
                    category: "原始媒体缺失",
                    description: "媒体「\(item.title)」原文件不存在：\(item.originalRelativePath)",
                    canAutoRepair: false
                ))
            }
            if let thumb = item.thumbnailRelativePath, !thumb.isEmpty {
                let thumbURL = FileStorageManager.shared.fileURL(for: thumb)
                if !fm.fileExists(atPath: thumbURL.path) {
                    issues.append(IntegrityIssue(
                        category: "缩略图缺失",
                        description: "媒体「\(item.title)」缩略图缺失，可安全重建或清理引用。",
                        canAutoRepair: true
                    ))
                }
            }
        }

        let voiceReq = NSFetchRequest<VoiceRecord>(entityName: "VoiceRecord")
        voiceReq.predicate = NSPredicate(format: "isDeletedFlag == NO")
        let voices = (try? context.fetch(voiceReq)) ?? []
        for voice in voices {
            let url = FileStorageManager.shared.fileURL(for: voice.audioRelativePath)
            if !fm.fileExists(atPath: url.path) {
                issues.append(IntegrityIssue(
                    category: "原始录音缺失",
                    description: "声音「\(voice.title)」音频文件缺失：\(voice.audioRelativePath)",
                    canAutoRepair: false
                ))
            }
        }

        let backupReq = NSFetchRequest<NSFetchRequestResult>(entityName: "BackupRecord")
        if ((try? context.count(for: backupReq)) ?? 0) == 0 {
            issues.append(IntegrityIssue(
                category: "备份状态提示",
                description: "尚未创建任何本地备份，建议立即创建加密备份以防数据意外丢失。",
                canAutoRepair: false
            ))
        }

        return IntegrityCheckReport(
            checkedAt: Date(),
            schemaVersion: CoreDataModelBuilder.currentSchemaVersion,
            totalMediaChecked: mediaItems.count + voices.count,
            issues: issues
        )
    }

    static func repairMissingThumbnails(context: NSManagedObjectContext) -> Int {
        let fm = FileManager.default
        let mediaReq = NSFetchRequest<MediaAsset>(entityName: "MediaAsset")
        mediaReq.predicate = NSPredicate(format: "isDeletedFlag == NO AND thumbnailRelativePath != nil")
        let mediaItems = (try? context.fetch(mediaReq)) ?? []
        var repaired = 0
        for item in mediaItems {
            if let thumb = item.thumbnailRelativePath, !thumb.isEmpty {
                let thumbURL = FileStorageManager.shared.fileURL(for: thumb)
                if !fm.fileExists(atPath: thumbURL.path) {
                    item.thumbnailRelativePath = nil
                    item.updatedAt = Date()
                    repaired += 1
                }
            }
        }
        if repaired > 0 {
            try? PersistenceController.shared.save(context: context)
        }
        return repaired
    }
}
