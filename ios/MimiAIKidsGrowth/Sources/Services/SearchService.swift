import CoreData
import Foundation

struct GlobalSearchResult: Identifiable {
    let id: UUID
    let entityName: String
    let category: String
    let title: String
    let snippet: String
    let eventDate: Date
    let people: String?
    let place: String?
}

struct CategoryStatItem: Identifiable {
    let id: String
    let category: String
    let count: Int
}

struct MonthlyCountStat: Identifiable {
    let id: String
    let monthLabel: String
    let count: Int
}

/// 全局搜索与真实数据统计服务
enum SearchService {
    static func search(
        query: String,
        categoryFilter: String? = nil,
        childId: UUID,
        context: NSManagedObjectContext
    ) -> [GlobalSearchResult] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var results: [GlobalSearchResult] = []

        func matches(_ texts: [String?], date: Date) -> Bool {
            if q.isEmpty { return true }
            let dateStr = date.formatted(date: .numeric, time: .omitted).lowercased()
            if dateStr.contains(q) { return true }
            return texts.compactMap { $0?.lowercased() }.contains { $0.contains(q) }
        }

        // 1. 成长日记
        if categoryFilter == nil || categoryFilter == "成长日记" {
            let req = NSFetchRequest<GrowthDiary>(entityName: "GrowthDiary")
            req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", childId as CVarArg)
            for item in (try? context.fetch(req)) ?? [] {
                if matches([item.title, item.content, item.mood, item.weather], date: item.eventDate) {
                    results.append(GlobalSearchResult(id: item.id, entityName: "GrowthDiary", category: "成长日记", title: item.title, snippet: item.content, eventDate: item.eventDate, people: nil, place: nil))
                }
            }
        }

        // 2. 学习成长
        if categoryFilter == nil || categoryFilter == "学习成长" {
            let req = NSFetchRequest<LearningRecord>(entityName: "LearningRecord")
            req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", childId as CVarArg)
            for item in (try? context.fetch(req)) ?? [] {
                if matches([item.title, item.category, item.learningContent, item.parentObservation], date: item.eventDate) {
                    results.append(GlobalSearchResult(id: item.id, entityName: "LearningRecord", category: "学习成长", title: "[\(item.category)] \(item.title)", snippet: item.learningContent, eventDate: item.eventDate, people: nil, place: nil))
                }
            }
        }

        // 3. 健康档案
        if categoryFilter == nil || categoryFilter == "健康档案" {
            let req = NSFetchRequest<HealthRecord>(entityName: "HealthRecord")
            req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", childId as CVarArg)
            for item in (try? context.fetch(req)) ?? [] {
                if matches([item.title, item.recordType, item.symptoms, item.hospital, item.doctorAdvice], date: item.eventDate) {
                    results.append(GlobalSearchResult(id: item.id, entityName: "HealthRecord", category: "健康档案", title: "[\(item.recordType)] \(item.title)", snippet: item.doctorAdvice ?? item.symptoms ?? "", eventDate: item.eventDate, people: nil, place: item.hospital))
                }
            }
        }

        // 4. 生活事件
        if categoryFilter == nil || categoryFilter == "生活成长" {
            let req = NSFetchRequest<LifeEvent>(entityName: "LifeEvent")
            req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", childId as CVarArg)
            for item in (try? context.fetch(req)) ?? [] {
                if matches([item.title, item.category, item.detail, item.participants, item.locationName], date: item.eventDate) {
                    results.append(GlobalSearchResult(id: item.id, entityName: "LifeEvent", category: "生活成长", title: item.title, snippet: item.detail, eventDate: item.eventDate, people: item.participants, place: item.locationName))
                }
            }
        }

        // 5. 里程碑
        if categoryFilter == nil || categoryFilter == "里程碑" {
            let req = NSFetchRequest<MilestoneRecord>(entityName: "MilestoneRecord")
            req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", childId as CVarArg)
            for item in (try? context.fetch(req)) ?? [] {
                if matches([item.title, item.category, item.detail, item.ageDescription], date: item.eventDate) {
                    results.append(GlobalSearchResult(id: item.id, entityName: "MilestoneRecord", category: "里程碑", title: item.title, snippet: item.detail ?? "", eventDate: item.eventDate, people: nil, place: nil))
                }
            }
        }

        // 6. 情绪观察
        if categoryFilter == nil || categoryFilter == "情绪观察" {
            let req = NSFetchRequest<EmotionObservation>(entityName: "EmotionObservation")
            req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", childId as CVarArg)
            for item in (try? context.fetch(req)) ?? [] {
                if matches([item.emotionType, item.objectiveEvent, item.triggerReason, item.parentInteraction], date: item.eventDate) {
                    results.append(GlobalSearchResult(id: item.id, entityName: "EmotionObservation", category: "情绪观察", title: item.emotionType, snippet: item.objectiveEvent, eventDate: item.eventDate, people: item.parentInteraction, place: nil))
                }
            }
        }

        // 7. 声音与媒体
        if categoryFilter == nil || categoryFilter == "声音档案" {
            let req = NSFetchRequest<VoiceRecord>(entityName: "VoiceRecord")
            req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", childId as CVarArg)
            for item in (try? context.fetch(req)) ?? [] {
                if matches([item.title, item.speakerRole, item.transcript, item.notes], date: item.eventDate) {
                    results.append(GlobalSearchResult(id: item.id, entityName: "VoiceRecord", category: "声音档案", title: item.title, snippet: item.transcript ?? item.notes ?? "", eventDate: item.eventDate, people: item.speakerRole, place: nil))
                }
            }
        }

        // 8. 足迹地图
        if categoryFilter == nil || categoryFilter == "足迹旅行" {
            let req = NSFetchRequest<TravelRecord>(entityName: "TravelRecord")
            req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", childId as CVarArg)
            for item in (try? context.fetch(req)) ?? [] {
                if matches([item.tripTitle, item.city, item.spotName, item.diary], date: item.eventDate) {
                    results.append(GlobalSearchResult(id: item.id, entityName: "TravelRecord", category: "足迹旅行", title: item.tripTitle, snippet: "\(item.city) · \(item.spotName)", eventDate: item.eventDate, people: nil, place: "\(item.city) \(item.spotName)"))
                }
            }
        }

        return results.sorted { $0.eventDate > $1.eventDate }
    }

    static func categoryStats(childId: UUID, context: NSManagedObjectContext) -> [CategoryStatItem] {
        let pairs: [(String, String)] = [
            ("GrowthMeasurement", "身体发育"),
            ("HealthRecord", "健康档案"),
            ("VaccinationRecord", "疫苗接种"),
            ("LearningRecord", "学习成长"),
            ("LifeEvent", "生活事件"),
            ("MilestoneRecord", "里程碑"),
            ("EmotionObservation", "情绪观察"),
            ("SkillRecord", "兴趣技能"),
            ("HabitRecord", "生活习惯"),
            ("GrowthDiary", "成长日记")
        ]

        return pairs.map { entity, label in
            let req = NSFetchRequest<NSFetchRequestResult>(entityName: entity)
            req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", childId as CVarArg)
            let count = (try? context.count(for: req)) ?? 0
            return CategoryStatItem(id: entity, category: label, count: count)
        }
    }
}
