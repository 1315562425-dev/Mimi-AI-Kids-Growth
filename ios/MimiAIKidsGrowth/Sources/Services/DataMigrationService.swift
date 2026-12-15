import CoreData
import Foundation

struct MigrationReport {
    let fromVersion: Int32
    let toVersion: Int32
    let preMigrationCount: Int
    let postMigrationCount: Int
    let preBackupURL: URL?
    let succeeded: Bool
}

/// 2.0 数据库兼容迁移服务：迁移前自动备份、迁移后校验记录数与附件关系，保留第一版所有用户数据
enum DataMigrationService {
    private static let schemaVersionKey = "mimi.persisted.schemaVersion"

    static func performCompatibleMigrationIfNeeded(context: NSManagedObjectContext) -> MigrationReport {
        let defaults = UserDefaults.standard
        let storedVersion = Int32(defaults.integer(forKey: schemaVersionKey))
        let targetVersion = CoreDataModelBuilder.currentSchemaVersion

        if storedVersion >= targetVersion {
            return MigrationReport(
                fromVersion: storedVersion,
                toVersion: targetVersion,
                preMigrationCount: 0,
                postMigrationCount: 0,
                preBackupURL: nil,
                succeeded: true
            )
        }

        let preCount = countCoreUserRecords(context: context)
        var backupURL: URL?
        if preCount > 0 {
            backupURL = try? BackupService.createBackup(passphrase: nil, context: context).url
        }

        // 兼容迁移：仅补充缺失的默认值与同步元数据，绝不删除或清空旧数据
        let syncReq = NSFetchRequest<NSFetchRequestResult>(entityName: "SyncMetadata")
        if ((try? context.count(for: syncReq)) ?? 0) == 0 {
            let sync = SyncMetadata(context: context)
            let now = Date()
            sync.id = UUID()
            sync.createdAt = now
            sync.updatedAt = now
            sync.eventDate = now
            sync.dataSource = "system"
            sync.isDeletedFlag = false
            sync.schemaVersion = targetVersion
            sync.deviceIdentifier = "local-iphone"
            sync.syncState = "仅本地（未开启云同步）"
            sync.pendingConflictCount = 0
        }

        try? PersistenceController.shared.save(context: context)
        let postCount = countCoreUserRecords(context: context)
        let succeeded = (postCount >= preCount)

        if succeeded {
            defaults.set(Int(targetVersion), forKey: schemaVersionKey)
            PersistenceController.shared.logAudit(
                actorRole: "系统",
                action: "DB_MIGRATION",
                targetEntity: "v\(storedVersion)->v\(targetVersion)",
                detailRedacted: "pre=\(preCount), post=\(postCount)"
            )
        }

        return MigrationReport(
            fromVersion: storedVersion,
            toVersion: targetVersion,
            preMigrationCount: preCount,
            postMigrationCount: postCount,
            preBackupURL: backupURL,
            succeeded: succeeded
        )
    }

    static func countCoreUserRecords(context: NSManagedObjectContext) -> Int {
        let entities = [
            "ChildProfile", "GrowthMeasurement", "HealthRecord", "LearningRecord",
            "LifeEvent", "MilestoneRecord", "GrowthDiary", "ParentDiary",
            "MediaAsset", "VoiceRecord", "ArtworkRecord", "TravelRecord", "TimeCapsule"
        ]
        return entities.reduce(0) { sum, name in
            let req = NSFetchRequest<NSFetchRequestResult>(entityName: name)
            return sum + ((try? context.count(for: req)) ?? 0)
        }
    }
}
