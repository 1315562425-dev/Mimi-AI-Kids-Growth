import CoreData
import XCTest
@testable import MimiAIKidsGrowth

final class Phase20UpgradeTests: XCTestCase {
    func testExportServiceGeneratesValidJSONAndCSV() throws {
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
        child.schemaVersion = 2
        child.name = "小糯米"
        child.gender = "女"
        child.birthday = now

        let diary = GrowthDiary(context: context)
        diary.id = UUID()
        diary.childId = child.id
        diary.createdAt = now
        diary.updatedAt = now
        diary.eventDate = now
        diary.dataSource = "manual"
        diary.isDeletedFlag = false
        diary.schemaVersion = 2
        diary.title = "学会穿鞋子"
        diary.content = "今天独立穿好了两只小鞋子"
        try persistence.save()

        let jsonURL = try ExportService.exportChildArchiveJSON(child: child, context: context)
        let jsonData = try Data(contentsOf: jsonURL)
        let parsed = try JSONSerialization.jsonObject(with: jsonData) as? [String: Any]
        XCTAssertEqual(parsed?["format"] as? String, "MimiAIKidsGrowth-Archive-v2")
        XCTAssertEqual(parsed?["totalRecords"] as? Int, 1)

        let csvURL = try ExportService.exportChildRecordsCSV(child: child, context: context)
        let csvString = try String(contentsOf: csvURL, encoding: .utf8)
        XCTAssertTrue(csvString.contains("学会穿鞋子"))

        try? FileManager.default.removeItem(at: jsonURL)
        try? FileManager.default.removeItem(at: csvURL)
    }

    func testDataIntegrityDetectsMissingFileAndRepairsThumbnailRef() throws {
        let persistence = PersistenceController(inMemory: true)
        let context = persistence.viewContext
        let now = Date()

        let asset = MediaAsset(context: context)
        asset.id = UUID()
        asset.createdAt = now
        asset.updatedAt = now
        asset.eventDate = now
        asset.dataSource = "import"
        asset.isDeletedFlag = false
        asset.schemaVersion = 2
        asset.mediaType = "photo"
        asset.title = "测试断链照片"
        asset.category = "日常"
        asset.originalRelativePath = "Photos/nonexistent_\(UUID().uuidString).jpg"
        asset.thumbnailRelativePath = "Thumbnails/nonexistent_thumb.jpg"
        try persistence.save()

        let report = DataIntegrityService.runFullCheck(context: context)
        XCTAssertFalse(report.isHealthy)
        XCTAssertTrue(report.issues.contains(where: { $0.category == "原始媒体缺失" }))
        XCTAssertTrue(report.issues.contains(where: { $0.category == "缩略图缺失" }))

        let repaired = DataIntegrityService.repairMissingThumbnails(context: context)
        XCTAssertEqual(repaired, 1)
        XCTAssertNil(asset.thumbnailRelativePath)
    }

    func testAIMemoryGapDetectsUncaptionedPhotoAndMissingInterview() throws {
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
        child.schemaVersion = 2
        child.name = "乐乐"
        child.gender = "男"
        child.birthday = Calendar.current.date(byAdding: .year, value: -3, to: now) ?? now

        let asset = MediaAsset(context: context)
        asset.id = UUID()
        asset.childId = child.id
        asset.createdAt = now
        asset.updatedAt = now
        asset.eventDate = now
        asset.dataSource = "import"
        asset.isDeletedFlag = false
        asset.schemaVersion = 2
        asset.mediaType = "photo"
        asset.title = "未写说明的照片"
        asset.category = "日常"
        asset.originalRelativePath = "Photos/a.jpg"
        try persistence.save()

        let gaps = AIMemoryGapService.scanMemoryGaps(child: child, context: context)
        XCTAssertTrue(gaps.contains(where: { $0.title.contains("照片尚未填写说明") }))
        XCTAssertTrue(gaps.contains(where: { $0.title.contains("生日成长采访尚未记录") }))
    }
}
