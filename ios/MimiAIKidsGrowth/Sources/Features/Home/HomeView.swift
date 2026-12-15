import CoreData
import SwiftUI

struct HomeView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    @State private var showCreateChild = false
    @State private var showCardConfig = false
    @State private var showQuickRecord = false
    @State private var showChildSwitcher = false

    @FetchRequest(
        entity: ChildProfile.entity(),
        sortDescriptors: [NSSortDescriptor(key: "createdAt", ascending: true)],
        predicate: NSPredicate(format: "isDeletedFlag == NO")
    ) private var children: FetchedResults<ChildProfile>

    var body: some View {
        NavigationStack {
            Group {
                if let child = appState.activeChild ?? children.first {
                    ScrollView {
                        LazyVStack(spacing: 16) {
                            let hidden = child.hiddenHomeCards
                            ForEach(child.orderedHomeCards.filter { !hidden.contains($0) }) { card in
                                cardView(for: card, child: child)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                    }
                    .id(appState.refreshToken)
                } else {
                    MimiEmptyStateView(
                        icon: "heart.text.square.fill",
                        title: "欢迎来到咪咪宝贝成长档案",
                        subtitle: "先为宝宝建立一份专属成长档案，记录从出生到十八岁的珍贵历程。",
                        actionTitle: "创建宝宝档案"
                    ) {
                        showCreateChild = true
                    }
                }
            }
            .background(MimiTheme.background)
            .navigationTitle("首页")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !children.isEmpty {
                        Button {
                            showChildSwitcher = true
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "person.2.circle")
                                Text(appState.activeChild?.name ?? children.first?.name ?? "宝宝")
                                    .font(.subheadline.weight(.medium))
                            }
                        }
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if appState.activeChild != nil || !children.isEmpty {
                        Button {
                            showCardConfig = true
                        } label: {
                            Image(systemName: "slider.horizontal.3")
                        }
                        Button {
                            showQuickRecord = true
                        } label: {
                            Image(systemName: "plus.circle.fill")
                        }
                    }
                }
            }
            .sheet(isPresented: $showCreateChild) {
                ChildProfileEditorView(existingChild: nil)
            }
            .sheet(isPresented: $showCardConfig) {
                if let child = appState.activeChild ?? children.first {
                    HomeCardConfigSheet(child: child)
                }
            }
            .sheet(isPresented: $showQuickRecord) {
                if let child = appState.activeChild ?? children.first {
                    QuickRecordSheet(child: child)
                }
            }
            .confirmationDialog("切换或新建宝宝档案", isPresented: $showChildSwitcher) {
                ForEach(children) { child in
                    Button(child.name) {
                        appState.selectChild(child)
                    }
                }
                Button("新建宝宝档案") {
                    showCreateChild = true
                }
                Button("取消", role: .cancel) {}
            }
        }
    }

    @ViewBuilder
    private func cardView(for card: HomeCardType, child: ChildProfile) -> some View {
        switch card {
        case .childHeader:
            ChildHeaderCard(child: child)
        case .latestMetrics:
            LatestMetricsCard(child: child, context: viewContext)
        case .quickEntry:
            QuickEntryCard {
                showQuickRecord = true
            } onSelectTab: { tab in
                appState.selectedTab = tab
            }
        case .recentRecords:
            RecentGrowthRecordsCard(child: child, context: viewContext) {
                appState.selectedTab = .records
            }
        case .recentMedia:
            RecentMediaCard(child: child, context: viewContext) {
                appState.selectedTab = .album
            }
        case .recentLearning:
            RecentLearningCard(child: child, context: viewContext) {
                appState.selectedTab = .records
            }
        case .recentHealth:
            RecentHealthCard(child: child, context: viewContext) {
                appState.selectedTab = .records
            }
        case .monthlySummary:
            MonthlySummaryCard(child: child, context: viewContext)
        case .aiReminder:
            AIReminderCard(child: child, context: viewContext) {
                appState.selectedTab = .aiGrowth
            }
        case .anniversaries:
            AnniversariesCard(child: child)
        case .pendingAITasks:
            PendingAITasksCard(child: child, context: viewContext) {
                appState.selectedTab = .aiGrowth
            }
        case .latestTravel:
            LatestTravelCard(child: child, context: viewContext) {
                appState.selectedTab = .album
            }
        case .timeCapsuleCountdown:
            TimeCapsuleCountdownCard(child: child, context: viewContext) {
                appState.selectedTab = .profile
            }
        case .aiTodaySummary:
            AITodaySummaryCard(child: child, context: viewContext) {
                appState.selectedTab = .aiGrowth
            }
        case .weeklyActivitySuggestion:
            WeeklyActivitySuggestionCard(child: child, context: viewContext) {
                appState.selectedTab = .aiGrowth
            }
        case .unorganizedReminder:
            UnorganizedReminderCard(child: child, context: viewContext) {
                appState.selectedTab = .album
            }
        }
    }
}

// MARK: - Home Cards

private struct ChildHeaderCard: View {
    let child: ChildProfile

    var body: some View {
        HStack(spacing: 16) {
            if let avatar = FileStorageManager.shared.loadImage(relativePath: child.avatarPath) {
                Image(uiImage: avatar)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 72, height: 72)
                    .clipShape(Circle())
            } else {
                ZStack {
                    Circle()
                        .fill(MimiTheme.primary.opacity(0.16))
                    Text(String(child.name.prefix(1)))
                        .font(.title.bold())
                        .foregroundStyle(MimiTheme.primary)
                }
                .frame(width: 72, height: 72)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(child.name)
                        .font(.title2.bold())
                    if let nickname = child.nickname, !nickname.isEmpty {
                        Text("(\(nickname))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Text("年龄：\(child.formattedAge) · 生日：\(child.birthday.formatted(date: .numeric, time: .omitted))")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack(spacing: 6) {
                    Image(systemName: "sun.max.fill")
                        .foregroundStyle(MimiTheme.accentGold)
                    Text("已陪伴成长第 \(child.growthDaysSinceBirth) 天")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(MimiTheme.primary)
                }
            }
            Spacer()
        }
        .mimiCard()
    }
}

private struct LatestMetricsCard: View {
    let child: ChildProfile
    let context: NSManagedObjectContext

    var body: some View {
        let latest = fetchLatestMeasurement()
        let height = latest?.heightCm ?? child.birthHeightCm
        let weight = latest?.weightKg ?? child.birthWeightKg

        VStack(alignment: .leading, spacing: 12) {
            MimiSectionHeader(title: "最新身体发育", icon: "ruler.fill", tint: MimiTheme.secondary)
            HStack(spacing: 12) {
                metricBox(
                    title: "身高",
                    value: height > 0 ? String(format: "%.1f cm", height) : "未记录",
                    color: MimiTheme.secondary
                )
                metricBox(
                    title: "体重",
                    value: weight > 0 ? String(format: "%.2f kg", weight) : "未记录",
                    color: MimiTheme.softBlue
                )
                metricBox(
                    title: "BMI",
                    value: (latest?.bmi ?? 0) > 0 ? String(format: "%.1f", latest?.bmi ?? 0) : "--",
                    color: MimiTheme.accentGold
                )
            }
            if let latest {
                Text("最近测量：\(latest.eventDate.formatted(date: .abbreviated, time: .omitted))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("当前展示出生基础数据，点击右上角 + 添加最新测量")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .mimiCard()
    }

    private func metricBox(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline)
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(color.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: MimiTheme.cornerRadiusSmall))
    }

    private func fetchLatestMeasurement() -> GrowthMeasurement? {
        let req = NSFetchRequest<GrowthMeasurement>(entityName: "GrowthMeasurement")
        req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        req.sortDescriptors = [NSSortDescriptor(key: "eventDate", ascending: false)]
        req.fetchLimit = 1
        return try? context.fetch(req).first
    }
}

private struct QuickEntryCard: View {
    let onQuickRecord: () -> Void
    let onSelectTab: (AppTab) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            MimiSectionHeader(title: "快捷记录", icon: "bolt.heart.fill", tint: MimiTheme.primary)
            HStack(spacing: 12) {
                quickButton(title: "写记录", icon: "square.and.pencil", color: MimiTheme.primary, action: onQuickRecord)
                quickButton(title: "成长档案", icon: "list.bullet.clipboard", color: MimiTheme.secondary) {
                    onSelectTab(.records)
                }
                quickButton(title: "相册声音", icon: "mic.circle.fill", color: MimiTheme.softPurple) {
                    onSelectTab(.album)
                }
                quickButton(title: "问 AI", icon: "sparkles", color: MimiTheme.accentGold) {
                    onSelectTab(.aiGrowth)
                }
            }
        }
        .mimiCard()
    }

    private func quickButton(title: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(color)
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(MimiTheme.subtleFill)
            .clipShape(RoundedRectangle(cornerRadius: MimiTheme.cornerRadiusSmall))
        }
        .buttonStyle(.plain)
    }
}

private struct RecentGrowthRecordsCard: View {
    let child: ChildProfile
    let context: NSManagedObjectContext
    let onViewAll: () -> Void

    var body: some View {
        let diaries = fetchRecentDiaries()
        let milestones = fetchRecentMilestones()

        VStack(alignment: .leading, spacing: 10) {
            MimiSectionHeader(title: "最近成长记录", icon: "book.pages.fill", tint: MimiTheme.primary, trailingText: "查看全部", onTrailingTap: onViewAll)
            if diaries.isEmpty && milestones.isEmpty {
                Text("暂无成长日记或里程碑记录，快去写下第一条吧。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(diaries.prefix(2)) { diary in
                    HStack {
                        Image(systemName: "note.text")
                            .foregroundStyle(MimiTheme.primary)
                        Text(diary.title)
                            .font(.subheadline)
                            .lineLimit(1)
                        Spacer()
                        Text(diary.eventDate.formatted(date: .abbreviated, time: .omitted))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                ForEach(milestones.prefix(2)) { milestone in
                    HStack {
                        Image(systemName: "flag.fill")
                            .foregroundStyle(MimiTheme.accentGold)
                        Text(milestone.title)
                            .font(.subheadline)
                            .lineLimit(1)
                        Spacer()
                        Text(milestone.eventDate.formatted(date: .abbreviated, time: .omitted))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .mimiCard()
    }

    private func fetchRecentDiaries() -> [GrowthDiary] {
        let req = NSFetchRequest<GrowthDiary>(entityName: "GrowthDiary")
        req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        req.sortDescriptors = [NSSortDescriptor(key: "eventDate", ascending: false)]
        req.fetchLimit = 3
        return (try? context.fetch(req)) ?? []
    }

    private func fetchRecentMilestones() -> [MilestoneRecord] {
        let req = NSFetchRequest<MilestoneRecord>(entityName: "MilestoneRecord")
        req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        req.sortDescriptors = [NSSortDescriptor(key: "eventDate", ascending: false)]
        req.fetchLimit = 3
        return (try? context.fetch(req)) ?? []
    }
}

private struct RecentMediaCard: View {
    let child: ChildProfile
    let context: NSManagedObjectContext
    let onViewAll: () -> Void

    var body: some View {
        let mediaCount = countEntity("MediaAsset")
        let voiceCount = countEntity("VoiceRecord")

        VStack(alignment: .leading, spacing: 10) {
            MimiSectionHeader(title: "照片、视频与声音", icon: "photo.stack.fill", tint: MimiTheme.softPurple, trailingText: "进入相册", onTrailingTap: onViewAll)
            HStack(spacing: 12) {
                Label("影像资料 \(mediaCount) 份", systemImage: "photo.on.rectangle")
                    .font(.subheadline)
                Spacer()
                Label("声音档案 \(voiceCount) 段", systemImage: "waveform")
                    .font(.subheadline)
            }
            .foregroundStyle(.secondary)
        }
        .mimiCard()
    }

    private func countEntity(_ name: String) -> Int {
        let req = NSFetchRequest<NSFetchRequestResult>(entityName: name)
        req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        return (try? context.count(for: req)) ?? 0
    }
}

private struct RecentLearningCard: View {
    let child: ChildProfile
    let context: NSManagedObjectContext
    let onViewAll: () -> Void

    var body: some View {
        let items = fetchLearning()
        VStack(alignment: .leading, spacing: 10) {
            MimiSectionHeader(title: "最近学习成果", icon: "graduationcap.fill", tint: MimiTheme.softBlue, trailingText: "详情", onTrailingTap: onViewAll)
            if items.isEmpty {
                Text("暂无学习记录")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(items) { item in
                    HStack {
                        Text("[\(item.category)] \(item.title)")
                            .font(.subheadline)
                            .lineLimit(1)
                        Spacer()
                        Text(item.eventDate.formatted(date: .abbreviated, time: .omitted))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .mimiCard()
    }

    private func fetchLearning() -> [LearningRecord] {
        let req = NSFetchRequest<LearningRecord>(entityName: "LearningRecord")
        req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        req.sortDescriptors = [NSSortDescriptor(key: "eventDate", ascending: false)]
        req.fetchLimit = 3
        return (try? context.fetch(req)) ?? []
    }
}

private struct RecentHealthCard: View {
    let child: ChildProfile
    let context: NSManagedObjectContext
    let onViewAll: () -> Void

    var body: some View {
        let items = fetchHealth()
        VStack(alignment: .leading, spacing: 10) {
            MimiSectionHeader(title: "最近健康记录", icon: "cross.case.fill", tint: .red.opacity(0.8), trailingText: "详情", onTrailingTap: onViewAll)
            if items.isEmpty {
                Text("暂无健康或就诊记录")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(items) { item in
                    HStack {
                        Text("[\(item.recordType)] \(item.title)")
                            .font(.subheadline)
                            .lineLimit(1)
                        Spacer()
                        Text(item.eventDate.formatted(date: .abbreviated, time: .omitted))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .mimiCard()
    }

    private func fetchHealth() -> [HealthRecord] {
        let req = NSFetchRequest<HealthRecord>(entityName: "HealthRecord")
        req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        req.sortDescriptors = [NSSortDescriptor(key: "eventDate", ascending: false)]
        req.fetchLimit = 3
        return (try? context.fetch(req)) ?? []
    }
}

private struct MonthlySummaryCard: View {
    let child: ChildProfile
    let context: NSManagedObjectContext

    var body: some View {
        let monthStart = Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: Date())) ?? Date()
        let diaryCount = countThisMonth("GrowthDiary", since: monthStart)
        let learningCount = countThisMonth("LearningRecord", since: monthStart)
        let mediaCount = countThisMonth("MediaAsset", since: monthStart)

        VStack(alignment: .leading, spacing: 8) {
            MimiSectionHeader(title: "本月成长摘要", icon: "calendar.badge.clock", tint: MimiTheme.secondary)
            Text("本月已真实记录：成长日记 \(diaryCount) 篇 · 学习 \(learningCount) 次 · 影像 \(mediaCount) 份")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .mimiCard()
    }

    private func countThisMonth(_ entity: String, since start: Date) -> Int {
        let req = NSFetchRequest<NSFetchRequestResult>(entityName: entity)
        req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO AND eventDate >= %@", child.id as CVarArg, start as NSDate)
        return (try? context.count(for: req)) ?? 0
    }
}

private struct AIReminderCard: View {
    let child: ChildProfile
    let context: NSManagedObjectContext
    let onOpenAI: () -> Void

    var body: some View {
        let reminders = fetchPendingReminders()
        VStack(alignment: .leading, spacing: 10) {
            MimiSectionHeader(title: "AI 与成长提醒", icon: "bell.badge.fill", tint: MimiTheme.accentGold, trailingText: "AI 成长", onTrailingTap: onOpenAI)
            if reminders.isEmpty {
                Text("暂无待处理提醒，可前往「AI 成长」配置 DeepSeek API 并生成本月成长洞察。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(reminders) { reminder in
                    HStack {
                        Text(reminder.title)
                            .font(.subheadline)
                        Spacer()
                        Text(reminder.dueDate.formatted(date: .abbreviated, time: .omitted))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .mimiCard()
    }

    private func fetchPendingReminders() -> [ReminderRecord] {
        let req = NSFetchRequest<ReminderRecord>(entityName: "ReminderRecord")
        req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO AND isCompleted == NO", child.id as CVarArg)
        req.sortDescriptors = [NSSortDescriptor(key: "dueDate", ascending: true)]
        req.fetchLimit = 2
        return (try? context.fetch(req)) ?? []
    }
}

private struct AnniversariesCard: View {
    let child: ChildProfile

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            MimiSectionHeader(title: "生日与纪念日", icon: "gift.fill", tint: MimiTheme.primary)
            HStack {
                Text("距离下一次生日还有")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(child.daysUntilNextBirthday) 天")
                    .font(.headline)
                    .foregroundStyle(MimiTheme.primary)
            }
        }
        .mimiCard()
    }
}

private struct PendingAITasksCard: View {
    let child: ChildProfile
    let context: NSManagedObjectContext
    let onOpenAI: () -> Void

    var body: some View {
        let req = NSFetchRequest<NSFetchRequestResult>(entityName: "AIReviewItem")
        let _ = req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO AND reviewStatus == '待确认'", child.id as CVarArg)
        let pendingReviews = (try? context.count(for: req)) ?? 0

        let taskReq = NSFetchRequest<NSFetchRequestResult>(entityName: "AITask")
        let _ = taskReq.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO AND isConfirmedByParent == NO", child.id as CVarArg)
        let pendingTasks = (try? context.count(for: taskReq)) ?? 0
        let total = pendingReviews + pendingTasks

        VStack(alignment: .leading, spacing: 8) {
            MimiSectionHeader(title: "待确认 AI 整理任务", icon: "checkmark.seal", tint: MimiTheme.accentGold, trailingText: "去确认", onTrailingTap: onOpenAI)
            Text(total > 0 ? "有 \(total) 条 AI 整理建议等待家长确认后写入档案。" : "当前没有待确认的 AI 整理任务。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .mimiCard()
    }
}

private struct LatestTravelCard: View {
    let child: ChildProfile
    let context: NSManagedObjectContext
    let onOpenAlbum: () -> Void

    var body: some View {
        let req = NSFetchRequest<TravelRecord>(entityName: "TravelRecord")
        let _ = req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        let _ = req.sortDescriptors = [NSSortDescriptor(key: "eventDate", ascending: false)]
        let _ = req.fetchLimit = 1
        let latest = (try? context.fetch(req))?.first

        VStack(alignment: .leading, spacing: 8) {
            MimiSectionHeader(title: "最近一次家庭旅行", icon: "airplane.departure", tint: MimiTheme.softBlue, trailingText: "足迹地图", onTrailingTap: onOpenAlbum)
            if let latest {
                Text("\(latest.tripTitle) · \(latest.city)\(latest.spotName.isEmpty ? "" : "(\(latest.spotName))")")
                    .font(.subheadline.weight(.medium))
                Text(latest.eventDate.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("暂无家庭旅行记录，可在「成长相册 -> 人生足迹地图」添加。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .mimiCard()
    }
}

private struct TimeCapsuleCountdownCard: View {
    let child: ChildProfile
    let context: NSManagedObjectContext
    let onOpenProfile: () -> Void

    var body: some View {
        let req = NSFetchRequest<TimeCapsule>(entityName: "TimeCapsule")
        let _ = req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        let _ = req.sortDescriptors = [NSSortDescriptor(key: "unlockDate", ascending: true)]
        let capsules = (try? context.fetch(req)) ?? []
        let nextCap = capsules.first(where: { $0.unlockDate > Date() }) ?? capsules.first

        VStack(alignment: .leading, spacing: 8) {
            MimiSectionHeader(title: "时间胶囊倒计时", icon: "hourglass", tint: MimiTheme.softPurple, trailingText: "查看信箱", onTrailingTap: onOpenProfile)
            if let nextCap {
                let days = max(0, Calendar.current.dateComponents([.day], from: Date(), to: nextCap.unlockDate).day ?? 0)
                Text("「\(nextCap.title)」(\(nextCap.targetAgeYears)岁开启)")
                    .font(.subheadline.weight(.medium))
                Text(days == 0 ? "已到开启日期，可前往阅读" : "距离开启还有 \(days) 天")
                    .font(.caption)
                    .foregroundStyle(MimiTheme.softPurple)
            } else {
                Text("还没有封存的时间胶囊，给未来的孩子写一封信吧。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .mimiCard()
    }
}

private struct AITodaySummaryCard: View {
    let child: ChildProfile
    let context: NSManagedObjectContext
    let onOpenAI: () -> Void

    var body: some View {
        let todayStart = Calendar.current.startOfDay(for: Date())
        let diaryReq = NSFetchRequest<NSFetchRequestResult>(entityName: "GrowthDiary")
        let _ = diaryReq.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO AND eventDate >= %@", child.id as CVarArg, todayStart as NSDate)
        let todayDiaries = (try? context.count(for: diaryReq)) ?? 0

        let mediaReq = NSFetchRequest<NSFetchRequestResult>(entityName: "MediaAsset")
        let _ = mediaReq.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO AND eventDate >= %@", child.id as CVarArg, todayStart as NSDate)
        let todayMedia = (try? context.count(for: mediaReq)) ?? 0

        VStack(alignment: .leading, spacing: 8) {
            MimiSectionHeader(title: "AI 今日成长摘要", icon: "sparkles.rectangle.stack", tint: MimiTheme.primary, trailingText: "AI 问答", onTrailingTap: onOpenAI)
            Text("今日已真实记录 \(todayDiaries) 篇成长日记、\(todayMedia) 份影像资料。随时可向 AI 询问宝宝过往经历。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .mimiCard()
    }
}

private struct WeeklyActivitySuggestionCard: View {
    let child: ChildProfile
    let context: NSManagedObjectContext
    let onOpenAI: () -> Void

    var body: some View {
        let req = NSFetchRequest<ReminderRecord>(entityName: "ReminderRecord")
        let _ = req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO AND reminderType == '亲子活动' AND isCompleted == NO", child.id as CVarArg)
        let _ = req.sortDescriptors = [NSSortDescriptor(key: "dueDate", ascending: true)]
        let _ = req.fetchLimit = 1
        let planned = (try? context.fetch(req))?.first

        VStack(alignment: .leading, spacing: 8) {
            MimiSectionHeader(title: "本周家庭活动建议", icon: "figure.2.and.child.holdinghands", tint: MimiTheme.secondary, trailingText: "活动管家", onTrailingTap: onOpenAI)
            if let planned {
                Text("已加入计划：\(planned.title)")
                    .font(.subheadline.weight(.medium))
            } else {
                Text("点击「活动管家」结合宝宝当前月龄（\(child.ageInMonthsNow)个月）生成适龄周末亲子活动。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .mimiCard()
    }
}

private struct UnorganizedReminderCard: View {
    let child: ChildProfile
    let context: NSManagedObjectContext
    let onOpenAlbum: () -> Void

    var body: some View {
        let photoReq = NSFetchRequest<NSFetchRequestResult>(entityName: "MediaAsset")
        let _ = photoReq.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO AND (caption == nil OR caption == '')", child.id as CVarArg)
        let uncaptionedPhotos = (try? context.count(for: photoReq)) ?? 0

        let voiceReq = NSFetchRequest<NSFetchRequestResult>(entityName: "VoiceRecord")
        let _ = voiceReq.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO AND (transcript == nil OR transcript == '')", child.id as CVarArg)
        let untranscribedVoices = (try? context.count(for: voiceReq)) ?? 0

        VStack(alignment: .leading, spacing: 8) {
            MimiSectionHeader(title: "未整理资料提醒", icon: "tray.full", tint: MimiTheme.accentGold, trailingText: "去整理", onTrailingTap: onOpenAlbum)
            if uncaptionedPhotos == 0 && untranscribedVoices == 0 {
                Text("太棒了，当前所有照片与录音都已有说明或转写！")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text("温和提醒：有 \(uncaptionedPhotos) 张照片尚未写说明、\(untranscribedVoices) 段录音尚未转写文字，有空时可以慢慢补充。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .mimiCard()
    }
}
