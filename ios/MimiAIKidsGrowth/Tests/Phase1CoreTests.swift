import CoreData
import CryptoKit
import XCTest
@testable import MimiAIKidsGrowth

final class Phase1CoreTests: XCTestCase {
    func testCoreDataModelContainsAll32Entities() {
        let model = CoreDataModelBuilder.buildModel()
        let entityNames = Set(model.entities.compactMap(\.name))

        let requiredEntities: [String] = [
            "ChildProfile", "GrowthMeasurement", "HealthRecord", "MedicationRecord",
            "VaccinationRecord", "LearningRecord", "LifeEvent", "MilestoneRecord",
            "EmotionObservation", "GrowthDiary", "ParentDiary", "MediaAsset",
            "VoiceRecord", "ArtworkRecord", "TravelRecord", "SkillRecord",
            "HabitRecord", "InterviewRecord", "FamilyMember", "FamilyRelationship",
            "AIReport", "AITask", "AIAssistantConversation", "ReminderRecord",
            "TimeCapsule", "FamilyMemory", "StoryBook", "SearchIndex",
            "DataSource", "BackupRecord", "AuditLog", "AppSettings"
        ]

        for name in requiredEntities {
            XCTAssertTrue(entityNames.contains(name), "Missing Core Data entity: \(name)")
        }
        XCTAssertGreaterThanOrEqual(entityNames.count, 32)
    }

    func testChildProfilePersistenceAndHelpers() throws {
        let persistence = PersistenceController(inMemory: true)
        let context = persistence.viewContext

        let child = ChildProfile(context: context)
        let now = Date()
        child.id = UUID()
        child.createdAt = now
        child.updatedAt = now
        child.eventDate = now
        child.dataSource = "manual"
        child.isDeletedFlag = false
        child.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
        child.name = "小咪咪"
        child.nickname = "咪咪"
        child.gender = "女"
        child.birthday = Calendar.current.date(byAdding: .day, value: -100, to: now) ?? now
        child.birthHeightCm = 50.5
        child.birthWeightKg = 3.35

        try persistence.save()

        let fetch = NSFetchRequest<ChildProfile>(entityName: "ChildProfile")
        let results = try context.fetch(fetch)
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.name, "小咪咪")
        XCTAssertEqual(results.first?.growthDaysSinceBirth, 100)
    }

    func testHomeCardOrderAndVisibilityPersistence() throws {
        let persistence = PersistenceController(inMemory: true)
        let context = persistence.viewContext
        let child = ChildProfile(context: context)
        child.id = UUID()
        child.createdAt = Date()
        child.updatedAt = Date()
        child.eventDate = Date()
        child.dataSource = "manual"
        child.isDeletedFlag = false
        child.schemaVersion = 1
        child.name = "测试宝宝"
        child.gender = "男"
        child.birthday = Date()

        let customOrder: [HomeCardType] = [.quickEntry, .childHeader, .latestMetrics]
        let hidden: Set<HomeCardType> = [.anniversaries]
        child.updateHomeCardConfig(order: customOrder, hidden: hidden)
        try persistence.save()

        XCTAssertEqual(child.orderedHomeCards.first, .quickEntry)
        XCTAssertTrue(child.hiddenHomeCards.contains(.anniversaries))
    }

    func testCryptoKitEncryptionRoundTrip() throws {
        let key = SymmetricKey(size: .bits256)
        let original = "宝宝成长隐私数据-2026"
        let encrypted = try CryptoService.shared.encryptString(original, using: key)
        XCTAssertNotEqual(String(data: encrypted, encoding: .utf8), original)

        let decrypted = try CryptoService.shared.decryptString(encrypted, using: key)
        XCTAssertEqual(decrypted, original)
    }

    func testFileStorageSaveLoadAndDelete() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let storage = FileStorageManager(rootURL: tempDir)
        let sample = Data("hello-mimi".utf8)

        let path = try storage.saveData(sample, subfolder: .photos, fileName: "sample.dat", encrypt: false)
        let loaded = try storage.loadData(relativePath: path, encrypted: false)
        XCTAssertEqual(loaded, sample)

        storage.deleteFile(relativePath: path)
        XCTAssertThrowsError(try storage.loadData(relativePath: path, encrypted: false))
        try? FileManager.default.removeItem(at: tempDir)
    }
}
