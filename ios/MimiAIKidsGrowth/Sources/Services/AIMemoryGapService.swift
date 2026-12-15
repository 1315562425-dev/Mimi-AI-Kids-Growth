import BackgroundTasks
import CoreData
import Foundation

struct MemoryGapSuggestion: Identifiable {
    let id = UUID()
    let title: String
    let detail: String
}

/// 2.0 AI 记忆补全温和提醒 & iOS BGTaskScheduler 后台任务恢复机制
enum AIMemoryGapService {
    static let refreshTaskIdentifier = "com.mimikids.MimiAIKidsGrowth.aiRefresh"

    static func scanMemoryGaps(child: ChildProfile, context: NSManagedObjectContext) -> [MemoryGapSuggestion] {
        var gaps: [MemoryGapSuggestion] = []

        let photoReq = NSFetchRequest<NSFetchRequestResult>(entityName: "MediaAsset")
        photoReq.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO AND (caption == nil OR caption == '')", child.id as CVarArg)
        let uncaptionedPhotos = (try? context.count(for: photoReq)) ?? 0
        if uncaptionedPhotos > 0 {
            gaps.append(MemoryGapSuggestion(
                title: "有 \(uncaptionedPhotos) 张照片尚未填写说明",
                detail: "补充几句当时的故事，未来孩子长大后翻看会更有画面感。"
            ))
        }

        let voiceReq = NSFetchRequest<NSFetchRequestResult>(entityName: "VoiceRecord")
        voiceReq.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO AND (transcript == nil OR transcript == '')", child.id as CVarArg)
        let untranscribedVoices = (try? context.count(for: voiceReq)) ?? 0
        if untranscribedVoices > 0 {
            gaps.append(MemoryGapSuggestion(
                title: "有 \(untranscribedVoices) 段声音档案尚未转写",
                detail: "可在「声音成长档案」中一键本地语音转文字，方便日后搜索。"
            ))
        }

        let currentYear = max(1, child.ageInMonthsNow / 12)
        let interviewReq = NSFetchRequest<NSFetchRequestResult>(entityName: "InterviewRecord")
        interviewReq.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO AND ageYear == %d", child.id as CVarArg, currentYear)
        if ((try? context.count(for: interviewReq)) ?? 0) == 0 {
            gaps.append(MemoryGapSuggestion(
                title: "\(currentYear) 岁生日成长采访尚未记录",
                detail: "趁着孩子当前的童言童语，去「成长采访馆」录下今年的回答吧。"
            ))
        }

        return gaps
    }

    static func registerBackgroundTasks() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: refreshTaskIdentifier, using: nil) { task in
            guard let refreshTask = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            handleAppRefresh(task: refreshTask)
        }
    }

    static func scheduleNextBackgroundRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: refreshTaskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 60 * 60 * 6)
        try? BGTaskScheduler.shared.submit(request)
    }

    private static func handleAppRefresh(task: BGAppRefreshTask) {
        scheduleNextBackgroundRefresh()
        task.expirationHandler = {
            task.setTaskCompleted(success: false)
        }
        // 在系统允许的时间窗口内检查未完成的索引与提醒，若中断下次打开 App 自动继续
        let context = PersistenceController.shared.viewContext
        let req = NSFetchRequest<TimeCapsule>(entityName: "TimeCapsule")
        req.predicate = NSPredicate(format: "isDeletedFlag == NO AND isUnlocked == NO AND unlockDate <= %@", Date() as NSDate)
        if let dueCapsules = try? context.fetch(req), !dueCapsules.isEmpty {
            for cap in dueCapsules {
                cap.isUnlocked = true
                cap.updatedAt = Date()
            }
            try? PersistenceController.shared.save(context: context)
        }
        task.setTaskCompleted(success: true)
    }
}
