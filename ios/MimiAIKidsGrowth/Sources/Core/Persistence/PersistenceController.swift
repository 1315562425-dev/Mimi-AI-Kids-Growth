import CoreData
import Foundation

/// Core Data 持久化控制器，支持轻量级迁移、内存测试存储与安全保存
final class PersistenceController {
    static let shared = PersistenceController()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        let model = CoreDataModelBuilder.buildModel()
        container = NSPersistentContainer(name: "MimiAIKidsGrowth", managedObjectModel: model)

        if inMemory {
            let description = NSPersistentStoreDescription()
            description.type = NSInMemoryStoreType
            container.persistentStoreDescriptions = [description]
        } else if let description = container.persistentStoreDescriptions.first {
            description.shouldMigrateStoreAutomatically = true
            description.shouldInferMappingModelAutomatically = true
            description.setOption(FileProtectionType.completeUntilFirstUserAuthentication as NSObject,
                                  forKey: NSPersistentStoreFileProtectionKey)
        }

        container.loadPersistentStores { _, error in
            if let error {
                AppLogger.persistence.error("Core Data store failed to load: \(error.localizedDescription)")
            }
        }

        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }

    var viewContext: NSManagedObjectContext {
        container.viewContext
    }

    func save(context: NSManagedObjectContext? = nil) throws {
        let targetContext = context ?? viewContext
        guard targetContext.hasChanges else { return }
        do {
            try targetContext.save()
        } catch {
            AppLogger.persistence.error("Save error: \(error.localizedDescription)")
            throw AppError.persistenceFailure(error.localizedDescription)
        }
    }

    /// 确保存在全局 AppSettings 单例记录
    func ensureAppSettings() -> AppSettings {
        let request = NSFetchRequest<AppSettings>(entityName: "AppSettings")
        request.fetchLimit = 1
        if let existing = try? viewContext.fetch(request).first {
            return existing
        }
        let settings = AppSettings(context: viewContext)
        let now = Date()
        settings.id = UUID()
        settings.createdAt = now
        settings.updatedAt = now
        settings.eventDate = now
        settings.dataSource = "system"
        settings.isDeletedFlag = false
        settings.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
        settings.appearanceMode = "system"
        settings.aiEnabled = true
        settings.aiProvider = "deepseek"
        settings.aiEndpoint = "https://api.deepseek.com/v1/chat/completions"
        settings.aiModelName = "deepseek-chat"
        settings.requireConfirmBeforeAIUpload = true
        settings.encryptMediaFiles = true
        settings.totalAITokensUsed = 0
        settings.estimatedAICostRMB = 0
        try? save()
        return settings
    }

    /// 记录脱敏审计日志
    func logAudit(actorRole: String, action: String, targetEntity: String, detailRedacted: String) {
        let log = AuditLog(context: viewContext)
        let now = Date()
        log.id = UUID()
        log.createdAt = now
        log.updatedAt = now
        log.eventDate = now
        log.dataSource = "system"
        log.isDeletedFlag = false
        log.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
        log.actorRole = actorRole
        log.action = action
        log.targetEntity = targetEntity
        log.detailRedacted = detailRedacted
        try? save()
    }
}
