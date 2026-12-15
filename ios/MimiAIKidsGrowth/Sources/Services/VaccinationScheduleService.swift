import CoreData
import Foundation

/// 官方儿童疫苗接种参考程序服务（记录官方来源与更新时间）
enum VaccinationScheduleService {
    static let officialSource = "国家卫生健康委《国家免疫规划疫苗儿童免疫程序及说明（2021年版）》"
    static let sourceUpdatedAt = "2021-03"

    struct VaccineTemplate {
        let name: String
        let dose: Int32
        let ageMonths: Int32
    }

    static let standardSchedule: [VaccineTemplate] = [
        VaccineTemplate(name: "乙肝疫苗", dose: 1, ageMonths: 0),
        VaccineTemplate(name: "卡介苗", dose: 1, ageMonths: 0),
        VaccineTemplate(name: "乙肝疫苗", dose: 2, ageMonths: 1),
        VaccineTemplate(name: "脊灰灭活疫苗 (IPV)", dose: 1, ageMonths: 2),
        VaccineTemplate(name: "脊灰灭活疫苗 (IPV)", dose: 2, ageMonths: 3),
        VaccineTemplate(name: "百白破疫苗 (DTaP)", dose: 1, ageMonths: 3),
        VaccineTemplate(name: "百白破疫苗 (DTaP)", dose: 2, ageMonths: 4),
        VaccineTemplate(name: "脊灰减毒活疫苗 (bOPV)", dose: 3, ageMonths: 4),
        VaccineTemplate(name: "百白破疫苗 (DTaP)", dose: 3, ageMonths: 5),
        VaccineTemplate(name: "乙肝疫苗", dose: 3, ageMonths: 6),
        VaccineTemplate(name: "A群流脑多糖疫苗", dose: 1, ageMonths: 6),
        VaccineTemplate(name: "麻腮风疫苗 (MMR)", dose: 1, ageMonths: 8),
        VaccineTemplate(name: "乙脑减毒活疫苗", dose: 1, ageMonths: 8),
        VaccineTemplate(name: "A群流脑多糖疫苗", dose: 2, ageMonths: 9),
        VaccineTemplate(name: "百白破疫苗 (DTaP)", dose: 4, ageMonths: 18),
        VaccineTemplate(name: "麻腮风疫苗 (MMR)", dose: 2, ageMonths: 18),
        VaccineTemplate(name: "甲肝减毒活疫苗", dose: 1, ageMonths: 18),
        VaccineTemplate(name: "乙脑减毒活疫苗", dose: 2, ageMonths: 24),
        VaccineTemplate(name: "A群C群流脑多糖疫苗", dose: 1, ageMonths: 36),
        VaccineTemplate(name: "脊灰减毒活疫苗 (bOPV)", dose: 4, ageMonths: 48),
        VaccineTemplate(name: "白破疫苗 (DT)", dose: 1, ageMonths: 72),
        VaccineTemplate(name: "A群C群流脑多糖疫苗", dose: 2, ageMonths: 72)
    ]

    /// 为指定宝宝初始化官方疫苗计划（若尚未生成）
    static func seedScheduleIfNeeded(for child: ChildProfile, context: NSManagedObjectContext) {
        let req = NSFetchRequest<NSFetchRequestResult>(entityName: "VaccinationRecord")
        req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        let existingCount = (try? context.count(for: req)) ?? 0
        guard existingCount == 0 else { return }

        let now = Date()
        for item in standardSchedule {
            let record = VaccinationRecord(context: context)
            record.id = UUID()
            record.childId = child.id
            record.createdAt = now
            record.updatedAt = now
            record.eventDate = Calendar.current.date(byAdding: .month, value: Int(item.ageMonths), to: child.birthday) ?? now
            record.dataSource = "official_schedule"
            record.isDeletedFlag = false
            record.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
            record.vaccineName = item.name
            record.doseNumber = item.dose
            record.recommendedAgeMonths = item.ageMonths
            record.isCompleted = false
            record.officialSource = officialSource
            record.sourceUpdatedAt = sourceUpdatedAt
        }

        // 记录数据源条目
        let dsReq = NSFetchRequest<NSFetchRequestResult>(entityName: "DataSource")
        dsReq.predicate = NSPredicate(format: "sourceName == %@", officialSource)
        if ((try? context.count(for: dsReq)) ?? 0) == 0 {
            let ds = DataSource(context: context)
            ds.id = UUID()
            ds.createdAt = now
            ds.updatedAt = now
            ds.eventDate = now
            ds.dataSource = "system"
            ds.isDeletedFlag = false
            ds.schemaVersion = CoreDataModelBuilder.currentSchemaVersion
            ds.sourceName = officialSource
            ds.sourceType = "官方疫苗免疫程序"
            ds.region = "中国大陆"
            ds.publishedVersion = sourceUpdatedAt
        }

        try? PersistenceController.shared.save(context: context)
    }
}
