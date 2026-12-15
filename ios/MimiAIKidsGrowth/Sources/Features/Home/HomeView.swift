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
