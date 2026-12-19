import CoreData
import UIKit
import XCTest
@testable import MimiAIKidsGrowth

final class MediaUploadAndLinkingTests: XCTestCase {
    private func makeSampleImage(color: UIColor = .systemOrange) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 80, height: 80))
        return renderer.image { ctx in
            color.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 80, height: 80))
        }
    }

    private func makeChild(in context: NSManagedObjectContext) -> ChildProfile {
        let child = ChildProfile(context: context)
        let now = Date()
        child.id = UUID()
        child.createdAt = now
        child.updatedAt = now
        child.eventDate = now
        child.dataSource = "manual"
        child.isDeletedFlag = false
        child.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
        child.name = "陈乐鑫"
        child.gender = "男"
        child.birthday = Calendar.current.date(byAdding: .year, value: -5, to: now) ?? now
        return child
    }

    func testBatchPhotoImportLinkingCoverAndPersistence() throws {
        let persistence = PersistenceController(inMemory: true)
        let context = persistence.viewContext
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let storage = FileStorageManager(rootURL: tempDir)

        let child = makeChild(in: context)
        let diary = GrowthDiary(context: context)
        diary.id = UUID()
        diary.childId = child.id
        diary.createdAt = Date()
        diary.updatedAt = Date()
        diary.eventDate = Date()
        diary.dataSource = "manual"
        diary.isDeletedFlag = false
        diary.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
        diary.title = "公园秋游"
        diary.content = "捡了很多落叶"
        try persistence.save()

        // 单张及批量上传照片并关联到同一条成长记录
        let asset1 = try MediaService.importPhoto(
            image: makeSampleImage(color: .red),
            child: child,
            title: "照片1",
            linkedEntity: "GrowthDiary",
            linkedRecordId: diary.id,
            context: context,
            storage: storage
        )
        let asset2 = try MediaService.importPhoto(
            image: makeSampleImage(color: .blue),
            child: child,
            title: "照片2",
            context: context,
            storage: storage
        )
        try MediaService.linkMedia(asset2, toEntity: "GrowthDiary", recordId: diary.id, context: context)

        // 验证关联查询
        let linked = MediaService.fetchLinkedMedia(forEntity: "GrowthDiary", recordId: diary.id, context: context)
        XCTAssertEqual(linked.count, 2)

        // 验证设置封面互斥
        try MediaService.setAsCover(asset1, childId: child.id, context: context)
        XCTAssertTrue(asset1.isCover)
        try MediaService.setAsCover(asset2, childId: child.id, context: context)
        XCTAssertFalse(asset1.isCover)
        XCTAssertTrue(asset2.isCover)

        // 验证文件持久化存在
        XCTAssertTrue(FileManager.default.fileExists(atPath: storage.fileURL(for: asset1.originalRelativePath).path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: storage.fileURL(for: asset2.originalRelativePath).path))

        try? FileManager.default.removeItem(at: tempDir)
    }

    func testVideoImportSoftDeleteRestoreAndPermanentCleanup() throws {
        let persistence = PersistenceController(inMemory: true)
        let context = persistence.viewContext
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let storage = FileStorageManager(rootURL: tempDir)

        let child = makeChild(in: context)
        try persistence.save()

        // 模拟从相册/相机导出的临时视频文件
        let tempVideoURL = tempDir.appendingPathComponent("temp_capture.mp4")
        try Data("mock-mp4-binary-payload".utf8).write(to: tempVideoURL)

        let videoAsset = try MediaService.importVideo(
            from: tempVideoURL,
            child: child,
            title: "骑自行车视频",
            caption: "第一次独立骑行",
            growthStage: "学龄前 (3-6岁)",
            context: context,
            storage: storage
        )

        // 删除原始临时文件后，持久化目录中的视频副本必须依然存在
        try FileManager.default.removeItem(at: tempVideoURL)
        let persistedPath = storage.fileURL(for: videoAsset.originalRelativePath).path
        XCTAssertTrue(FileManager.default.fileExists(atPath: persistedPath))
        XCTAssertEqual(videoAsset.growthStage, "学龄前 (3-6岁)")

        // 软删除 -> 仍在回收站，文件未丢失
        try MediaService.softDelete([videoAsset], context: context)
        XCTAssertTrue(videoAsset.isDeletedFlag)
        XCTAssertTrue(FileManager.default.fileExists(atPath: persistedPath))

        // 恢复
        try MediaService.restore([videoAsset], context: context)
        XCTAssertFalse(videoAsset.isDeletedFlag)

        // 彻底删除 -> 文件与数据库记录同步清理
        try MediaService.permanentlyDelete([videoAsset], context: context, storage: storage)
        XCTAssertFalse(FileManager.default.fileExists(atPath: persistedPath))

        let remaining = try context.fetch(NSFetchRequest<MediaAsset>(entityName: "MediaAsset"))
        XCTAssertTrue(remaining.isEmpty)

        try? FileManager.default.removeItem(at: tempDir)
    }
}
