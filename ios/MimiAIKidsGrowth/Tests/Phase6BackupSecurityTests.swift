import CoreData
import XCTest
@testable import MimiAIKidsGrowth

final class Phase6BackupSecurityTests: XCTestCase {
    func testEncryptedBackupVerifyPreviewAndRestoreRoundTrip() throws {
        let sourcePersistence = PersistenceController(inMemory: true)
        let sourceCtx = sourcePersistence.viewContext
        let now = Date()

        let child = ChildProfile(context: sourceCtx)
        child.id = UUID()
        child.createdAt = now
        child.updatedAt = now
        child.eventDate = now
        child.dataSource = "manual"
        child.isDeletedFlag = false
        child.schemaVersion = 1
        child.name = "小星星"
        child.gender = "女"
        child.birthday = now
        child.birthHeightCm = 50.0
        child.birthWeightKg = 3.2

        let diary = GrowthDiary(context: sourceCtx)
        diary.id = UUID()
        diary.childId = child.id
        diary.createdAt = now
        diary.updatedAt = now
        diary.eventDate = now
        diary.dataSource = "manual"
        diary.isDeletedFlag = false
        diary.schemaVersion = 1
        diary.title = "百天纪念"
        diary.content = "今天笑得很开心"
        try sourcePersistence.save()

        // 1. 创建加密备份
        let passphrase = "MimiSecretPassphrase!2026"
        let backupResult = try BackupService.createBackup(passphrase: passphrase, context: sourceCtx)
        XCTAssertTrue(FileManager.default.fileExists(atPath: backupResult.url.path))
        XCTAssertTrue(backupResult.record.isEncrypted)

        // 2. 错误口令必须被拒绝
        XCTAssertThrowsError(try BackupService.previewBackup(at: backupResult.url, passphrase: "WrongPassword"))

        // 3. 正确口令校验并预览
        let previewed = try BackupService.previewBackup(at: backupResult.url, passphrase: passphrase)
        XCTAssertTrue(previewed.preview.checksumValid)
        XCTAssertEqual(previewed.preview.childrenCount, 1)
        XCTAssertEqual(previewed.preview.totalRecords, 2)

        // 4. 恢复到全新数据库
        let targetPersistence = PersistenceController(inMemory: true)
        let targetCtx = targetPersistence.viewContext
        let restoredCount = try BackupService.restore(payload: previewed.payload, context: targetCtx)
        XCTAssertEqual(restoredCount, 2)

        let fetchedChildren = try targetCtx.fetch(NSFetchRequest<ChildProfile>(entityName: "ChildProfile"))
        XCTAssertEqual(fetchedChildren.first?.name, "小星星")

        try? FileManager.default.removeItem(at: backupResult.url)
    }
}
