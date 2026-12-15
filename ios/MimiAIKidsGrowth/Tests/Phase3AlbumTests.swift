import CoreData
import UIKit
import XCTest
@testable import MimiAIKidsGrowth

final class Phase3AlbumTests: XCTestCase {
    func testPhotoOriginalPreservationAndSoftDeleteRestore() throws {
        let persistence = PersistenceController(inMemory: true)
        let context = persistence.viewContext
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let storage = FileStorageManager(rootURL: tempDir)

        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 40))
        let img = renderer.image { ctx in
            UIColor.orange.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 40, height: 40))
        }

        let saved = try storage.saveImage(img, subfolder: .photos, baseName: "test_photo", encrypt: true)
        let loaded = storage.loadImage(relativePath: saved.originalPath, encrypted: true)
        XCTAssertNotNil(loaded)

        let asset = MediaAsset(context: context)
        asset.id = UUID()
        asset.createdAt = Date()
        asset.updatedAt = Date()
        asset.eventDate = Date()
        asset.dataSource = "import"
        asset.isDeletedFlag = false
        asset.schemaVersion = 1
        asset.mediaType = "photo"
        asset.title = "测试照片"
        asset.category = "日常"
        asset.originalRelativePath = saved.originalPath
        asset.thumbnailRelativePath = saved.thumbnailPath
        asset.isEncrypted = true
        try persistence.save()

        // 软删除进回收站后原件仍在
        asset.isDeletedFlag = true
        asset.deletedAt = Date()
        try persistence.save()
        XCTAssertNotNil(storage.loadImage(relativePath: saved.originalPath, encrypted: true))

        // 恢复
        asset.isDeletedFlag = false
        asset.deletedAt = nil
        try persistence.save()
        XCTAssertFalse(asset.isDeletedFlag)

        try? FileManager.default.removeItem(at: tempDir)
    }

    func testVoiceRecordPreservationIndependentOfTranscription() throws {
        let persistence = PersistenceController(inMemory: true)
        let context = persistence.viewContext
        let voice = VoiceRecord(context: context)
        voice.id = UUID()
        voice.createdAt = Date()
        voice.updatedAt = Date()
        voice.eventDate = Date()
        voice.dataSource = "manual"
        voice.isDeletedFlag = false
        voice.schemaVersion = 1
        voice.speakerRole = "宝宝说话"
        voice.title = "第一次叫妈妈"
        voice.audioRelativePath = "Voices/sample.m4a"
        voice.durationSeconds = 4.2
        voice.transcriptStatus = "转写失败（原始录音已保留）"
        try persistence.save()

        XCTAssertEqual(voice.audioRelativePath, "Voices/sample.m4a")
        XCTAssertNil(voice.transcript)
    }
}
