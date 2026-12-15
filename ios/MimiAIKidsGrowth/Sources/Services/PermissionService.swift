import CoreData
import Foundation

/// 家庭成员与模块权限控制服务（严格隔离未授权成员对私人日记、健康档案、时间胶囊的访问）
enum PermissionService {
    static func currentActiveMember(context: NSManagedObjectContext) -> FamilyMember? {
        let settings = PersistenceController.shared.ensureAppSettings()
        if let activeId = settings.activeMemberId {
            let req = NSFetchRequest<FamilyMember>(entityName: "FamilyMember")
            req.predicate = NSPredicate(format: "id == %@ AND isDeletedFlag == NO AND isRevoked == NO", activeId as CVarArg)
            req.fetchLimit = 1
            if let member = try? context.fetch(req).first {
                return member
            }
        }
        return nil
    }

    static func canViewHealth(member: FamilyMember?) -> Bool {
        guard let member else { return true } // 单设备默认父母管理者模式
        guard !member.isRevoked else { return false }
        return member.isAdmin || member.canViewHealth
    }

    static func canViewParentDiary(_ diary: ParentDiary, member: FamilyMember?) -> Bool {
        guard let member else { return true }
        guard !member.isRevoked else { return false }

        if diary.visibility == "仅自己可见" {
            return diary.authorMemberId == member.id
        }
        if diary.visibility == "父母共享" {
            return member.role == "爸爸" || member.role == "妈妈" || member.isAdmin || member.canViewPrivateDiary
        }
        // 未来交给孩子
        return member.isAdmin || diary.authorMemberId == member.id || member.canViewPrivateDiary
    }

    static func canViewTimeCapsule(_ capsule: TimeCapsule, member: FamilyMember?) -> Bool {
        guard let member else { return true }
        guard !member.isRevoked else { return false }

        if capsule.isPrivate {
            return capsule.authorMemberId == member.id
        }
        return member.isAdmin || member.canViewTimeCapsule
    }
}
