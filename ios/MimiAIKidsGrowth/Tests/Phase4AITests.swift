import CoreData
import XCTest
@testable import MimiAIKidsGrowth

final class Phase4AITests: XCTestCase {
    @MainActor
    func testGroundedArchiveContextIncludesRealRecordsAndNeverFabricates() throws {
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
        child.name = "乐乐"
        child.gender = "男"
        child.birthday = now

        let milestone = MilestoneRecord(context: context)
        milestone.id = UUID()
        milestone.childId = child.id
        milestone.createdAt = now
        milestone.updatedAt = now
        milestone.eventDate = now
        milestone.dataSource = "manual"
        milestone.isDeletedFlag = false
        milestone.schemaVersion = 1
        milestone.title = "第一次叫爸爸"
        milestone.category = "语言"
        milestone.detail = "清晰地叫出了爸爸"
        try persistence.save()

        let grounded = AIService.shared.buildGroundedArchiveContext(child: child, query: "爸爸", context: context)
        XCTAssertTrue(grounded.contextText.contains("第一次叫爸爸"))
        XCTAssertFalse(grounded.citations.isEmpty)

        // 当查询不存在的记录时，citations 应基于已有记录或为空（此处无“火星”记录）
        let emptyChild = ChildProfile(context: context)
        emptyChild.id = UUID()
        emptyChild.createdAt = now
        emptyChild.updatedAt = now
        emptyChild.eventDate = now
        emptyChild.dataSource = "manual"
        emptyChild.isDeletedFlag = false
        emptyChild.schemaVersion = 1
        emptyChild.name = "新宝宝"
        emptyChild.gender = "女"
        emptyChild.birthday = now
        let emptyGrounded = AIService.shared.buildGroundedArchiveContext(child: emptyChild, query: "第一次坐火箭", context: context)
        XCTAssertTrue(emptyGrounded.citations.isEmpty)
        XCTAssertTrue(emptyGrounded.contextText.contains("暂无任何匹配"))
    }

    func testPDFExportProducesValidPDFFile() throws {
        let url = try PDFExportService.exportMarkdownPDF(
            title: "测试月度成长报告",
            subtitle: "宝宝：测试",
            bodyText: "本月身高增长 1.2 cm。\n亲子共读 12 次。",
            fileNamePrefix: "TestReport"
        )
        let data = try Data(contentsOf: url)
        XCTAssertGreaterThan(data.count, 500)
        // PDF header %PDF-
        let header = String(data: data.prefix(5), encoding: .ascii)
        XCTAssertEqual(header, "%PDF-")
        try? FileManager.default.removeItem(at: url)
    }
}
