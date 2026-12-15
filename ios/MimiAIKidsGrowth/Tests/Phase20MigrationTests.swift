import CoreData
import XCTest
@testable import MimiAIKidsGrowth

final class Phase20MigrationTests: XCTestCase {
    func testCoreDataModel20ContainsAll42Entities() {
        let model = CoreDataModelBuilder.buildModel()
        let entityNames = Set(model.entities.compactMap(\.name))

        let newEntities = [
            "PhotoMetadata", "VideoMetadata", "MediaTag", "MediaRelationship",
            "AIReviewItem", "AIUsageRecord", "MemoryIndex", "RecycleBinRecord",
            "ExportRecord", "SyncMetadata"
        ]
        for name in newEntities {
            XCTAssertTrue(entityNames.contains(name), "Missing 2.0 entity: \(name)")
        }
        XCTAssertGreaterThanOrEqual(entityNames.count, 42)
    }

    func testCompatibleMigrationPreservesExistingV1Data() throws {
        let persistence = PersistenceController(inMemory: true)
        let context = persistence.viewContext
        let now = Date()

        let child = ChildProfile(context: context)
        child.id = UUID()
        child.createdAt = now
        child.updatedAt = now
        child.eventDate = now
        child.dataSource = "manual"
        child.isDeletedFlag = false
        child.schemaVersion = 1
        child.name = "v1老数据宝宝"
        child.gender = "男"
        child.birthday = now

        let diary = GrowthDiary(context: context)
        diary.id = UUID()
        diary.childId = child.id
        diary.createdAt = now
        diary.updatedAt = now
        diary.eventDate = now
        diary.dataSource = "manual"
        diary.isDeletedFlag = false
        diary.schemaVersion = 1
        diary.title = "v1旧日记"
        diary.content = "必须完整保留"
        try persistence.save()

        UserDefaults.standard.set(1, forKey: "mimi.persisted.schemaVersion")
        let report = DataMigrationService.performCompatibleMigrationIfNeeded(context: context)
        XCTAssertTrue(report.succeeded)
        XCTAssertGreaterThanOrEqual(report.postMigrationCount, report.preMigrationCount)

        let fetched = try context.fetch(NSFetchRequest<GrowthDiary>(entityName: "GrowthDiary"))
        XCTAssertEqual(fetched.first?.title, "v1旧日记")
    }
}
