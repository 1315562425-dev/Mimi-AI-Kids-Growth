import CoreData
import SwiftUI

enum AppTab: Int, CaseIterable, Identifiable {
    case home = 0
    case records = 1
    case aiGrowth = 2
    case album = 3
    case profile = 4

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .home: return "首页"
        case .records: return "成长记录"
        case .aiGrowth: return "AI 成长"
        case .album: return "成长相册"
        case .profile: return "我的"
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "house.fill"
        case .records: return "book.closed.fill"
        case .aiGrowth: return "sparkles"
        case .album: return "photo.on.rectangle.angled"
        case .profile: return "person.crop.circle.fill"
        }
    }
}

enum HomeCardType: String, CaseIterable, Codable, Identifiable {
    case childHeader = "childHeader"
    case latestMetrics = "latestMetrics"
    case quickEntry = "quickEntry"
    case recentRecords = "recentRecords"
    case recentMedia = "recentMedia"
    case recentLearning = "recentLearning"
    case recentHealth = "recentHealth"
    case monthlySummary = "monthlySummary"
    case aiReminder = "aiReminder"
    case anniversaries = "anniversaries"
    case pendingAITasks = "pendingAITasks"
    case latestTravel = "latestTravel"
    case timeCapsuleCountdown = "timeCapsuleCountdown"
    case aiTodaySummary = "aiTodaySummary"
    case weeklyActivitySuggestion = "weeklyActivitySuggestion"
    case unorganizedReminder = "unorganizedReminder"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .childHeader: return "宝贝档案概览"
        case .latestMetrics: return "最新身高体重"
        case .quickEntry: return "快捷记录入口"
        case .recentRecords: return "最近成长记录"
        case .recentMedia: return "最近照片视频声音"
        case .recentLearning: return "最近学习成果"
        case .recentHealth: return "最近健康记录"
        case .monthlySummary: return "本月成长摘要"
        case .aiReminder: return "AI 成长提醒"
        case .anniversaries: return "生日与纪念日"
        case .pendingAITasks: return "待确认 AI 整理任务"
        case .latestTravel: return "最近一次家庭旅行"
        case .timeCapsuleCountdown: return "时间胶囊倒计时"
        case .aiTodaySummary: return "AI 今日成长摘要"
        case .weeklyActivitySuggestion: return "本周家庭活动建议"
        case .unorganizedReminder: return "未整理资料提醒"
        }
    }
}

@MainActor
final class AppState: ObservableObject {
    @Published var selectedTab: AppTab = .home
    @Published var activeChild: ChildProfile?
    @Published var appearanceMode: String = "system"
    @Published var activeError: AppError?
    @Published var toastMessage: String?
    @Published var refreshToken: UUID = UUID()

    private let persistence: PersistenceController

    init(persistence: PersistenceController = .shared) {
        self.persistence = persistence
        loadInitialState()
    }

    var colorScheme: ColorScheme? {
        switch appearanceMode {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }

    func loadInitialState() {
        _ = DataMigrationService.performCompatibleMigrationIfNeeded(context: persistence.viewContext)
        let settings = persistence.ensureAppSettings()
        appearanceMode = settings.appearanceMode

        let request = NSFetchRequest<ChildProfile>(entityName: "ChildProfile")
        request.predicate = NSPredicate(format: "isDeletedFlag == NO")
        request.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: true)]

        if let children = try? persistence.viewContext.fetch(request) {
            if let activeId = settings.activeChildId,
               let matched = children.first(where: { $0.id == activeId }) {
                activeChild = matched
            } else {
                activeChild = children.first
            }
        }
    }

    func selectChild(_ child: ChildProfile) {
        activeChild = child
        let settings = persistence.ensureAppSettings()
        settings.activeChildId = child.id
        settings.updatedAt = Date()
        try? persistence.save()
        refreshToken = UUID()
    }

    func setAppearance(_ mode: String) {
        appearanceMode = mode
        let settings = persistence.ensureAppSettings()
        settings.appearanceMode = mode
        settings.updatedAt = Date()
        try? persistence.save()
    }

    func triggerRefresh() {
        refreshToken = UUID()
    }

    func showToast(_ message: String) {
        toastMessage = message
        Task {
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            if self.toastMessage == message {
                self.toastMessage = nil
            }
        }
    }
}
