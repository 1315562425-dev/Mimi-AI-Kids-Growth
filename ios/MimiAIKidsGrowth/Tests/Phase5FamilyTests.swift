import CoreData
import XCTest
@testable import MimiAIKidsGrowth

final class Phase5FamilyTests: XCTestCase {
    func testPermissionIsolationForParentDiaryAndTimeCapsule() throws {
        let persistence = PersistenceController(inMemory: true)
        let context = persistence.viewContext
        let now = Date()

        let mom = FamilyMember(context: context)
        mom.id = UUID()
        mom.createdAt = now
        mom.updatedAt = now
        mom.eventDate = now
        mom.dataSource = "manual"
        mom.isDeletedFlag = false
        mom.schemaVersion = 1
        mom.name = "妈妈"
        mom.role = "妈妈"
        mom.isAdmin = true
        mom.canViewHealth = true
        mom.canViewPrivateDiary = true
        mom.canViewTimeCapsule = true
        mom.isRevoked = false

        let grandpa = FamilyMember(context: context)
        grandpa.id = UUID()
        grandpa.createdAt = now
        grandpa.updatedAt = now
        grandpa.eventDate = now
        grandpa.dataSource = "manual"
        grandpa.isDeletedFlag = false
        grandpa.schemaVersion = 1
        grandpa.name = "爷爷"
        grandpa.role = "爷爷"
        grandpa.isAdmin = false
        grandpa.canViewHealth = false
        grandpa.canViewPrivateDiary = false
        grandpa.canViewTimeCapsule = false
        grandpa.isRevoked = false

        let privateDiary = ParentDiary(context: context)
        privateDiary.id = UUID()
        privateDiary.authorMemberId = mom.id
        privateDiary.createdAt = now
        privateDiary.updatedAt = now
        privateDiary.eventDate = now
        privateDiary.dataSource = "manual"
        privateDiary.isDeletedFlag = false
        privateDiary.schemaVersion = 1
        privateDiary.authorRole = "妈妈"
        privateDiary.title = "给宝宝的悄悄话"
        privateDiary.content = "私密内容"
        privateDiary.visibility = "仅自己可见"
        privateDiary.allowAIProcessing = false

        let privateCapsule = TimeCapsule(context: context)
        privateCapsule.id = UUID()
        privateCapsule.authorMemberId = mom.id
        privateCapsule.createdAt = now
        privateCapsule.updatedAt = now
        privateCapsule.eventDate = now
        privateCapsule.dataSource = "manual"
        privateCapsule.isDeletedFlag = false
        privateCapsule.schemaVersion = 1
        privateCapsule.authorRole = "妈妈"
        privateCapsule.title = "18岁信件"
        privateCapsule.letterContent = "亲爱的宝贝"
        privateCapsule.targetAgeYears = 18
        privateCapsule.unlockDate = now
        privateCapsule.isPrivate = true

        try persistence.save()

        XCTAssertTrue(PermissionService.canViewParentDiary(privateDiary, member: mom))
        XCTAssertFalse(PermissionService.canViewParentDiary(privateDiary, member: grandpa))
        XCTAssertFalse(PermissionService.canViewHealth(member: grandpa))
        XCTAssertTrue(PermissionService.canViewTimeCapsule(privateCapsule, member: mom))
        XCTAssertFalse(PermissionService.canViewTimeCapsule(privateCapsule, member: grandpa))

        // 撤销权限后立即失效
        mom.isRevoked = true
        XCTAssertFalse(PermissionService.canViewParentDiary(privateDiary, member: mom))
        XCTAssertFalse(PermissionService.canViewTimeCapsule(privateCapsule, member: mom))
    }
}
