import CoreData
import XCTest
@testable import MimiAIKidsGrowth

final class Phase2RecordsTests: XCTestCase {
    func testChildGrowthStandardsEvaluateWithAgeAndGender() {
        // 36个月（3岁）男童标准中位数约 96.8 cm / 14.7 kg
        let evalNormal = GrowthStandardsService.evaluate(heightCm: 97.0, weightKg: 14.8, ageMonths: 36, gender: "男")
        XCTAssertTrue(evalNormal.alerts.isEmpty)
        XCTAssertTrue(evalNormal.bmiNote.contains("正常区间"))
        XCTAssertTrue(evalNormal.bmiNote.contains("非成人标准"))

        // 明显偏低应触发提醒
        let evalLow = GrowthStandardsService.evaluate(heightCm: 75.0, weightKg: 9.0, ageMonths: 36, gender: "男")
        XCTAssertFalse(evalLow.alerts.isEmpty)
    }

    func testVaccinationScheduleSeedingRecordsOfficialSource() throws {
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
        child.name = "豆豆"
        child.gender = "男"
        child.birthday = Date()
        try persistence.save()

        VaccinationScheduleService.seedScheduleIfNeeded(for: child, context: context)

        let req = NSFetchRequest<VaccinationRecord>(entityName: "VaccinationRecord")
        req.predicate = NSPredicate(format: "childId == %@", child.id as CVarArg)
        let vaccines = try context.fetch(req)
        XCTAssertEqual(vaccines.count, VaccinationScheduleService.standardSchedule.count)
        XCTAssertEqual(vaccines.first?.officialSource, VaccinationScheduleService.officialSource)
        XCTAssertEqual(vaccines.first?.sourceUpdatedAt, VaccinationScheduleService.sourceUpdatedAt)
    }

    func testGlobalSearchAndCategoryStats() throws {
        let persistence = PersistenceController(inMemory: true)
        let context = persistence.viewContext
        let childId = UUID()
        let now = Date()

        let learning = LearningRecord(context: context)
        learning.id = UUID()
        learning.childId = childId
        learning.createdAt = now
        learning.updatedAt = now
        learning.eventDate = now
        learning.dataSource = "manual"
        learning.isDeletedFlag = false
        learning.schemaVersion = 1
        learning.category = "阅读"
        learning.title = "读完绘本猜猜我有多爱你"
        learning.learningContent = "亲子共读20分钟"

        let life = LifeEvent(context: context)
        life.id = UUID()
        life.childId = childId
        life.createdAt = now
        life.updatedAt = now
        life.eventDate = now
        life.dataSource = "manual"
        life.isDeletedFlag = false
        life.schemaVersion = 1
        life.category = "旅行"
        life.title = "第一次去海边"
        life.detail = "在青岛沙滩堆城堡"
        life.locationName = "青岛"

        try persistence.save()

        let searchResults = SearchService.search(query: "青岛", childId: childId, context: context)
        XCTAssertEqual(searchResults.count, 1)
        XCTAssertEqual(searchResults.first?.category, "生活成长")

        let stats = SearchService.categoryStats(childId: childId, context: context)
        let learningStat = stats.first(where: { $0.category == "学习成长" })
        XCTAssertEqual(learningStat?.count, 1)
    }
}
