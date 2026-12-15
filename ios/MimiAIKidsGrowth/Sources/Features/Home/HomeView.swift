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
            ScrollView {
                VStack(alignment: .leading, spacing: MimiTheme.cardSpacing) {
                    homeTopHeader

                    if let child = appState.activeChild ?? children.first {
                        let hidden = child.hiddenHomeCards
                        LazyVStack(spacing: MimiTheme.cardSpacing) {
                            ForEach(child.orderedHomeCards.filter { !hidden.contains($0) }) { card in
                                cardView(for: card, child: child)
                            }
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
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(MimiTheme.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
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

    private var homeTopHeader: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("成长手账")
                    .mimiLargeTitleStyle()
                if !children.isEmpty {
                    Button {
                        showChildSwitcher = true
                    } label: {
                        HStack(spacing: 4) {
                            Text(appState.activeChild?.name ?? children.first?.name ?? "宝宝")
                                .font(.subheadline.weight(.medium))
                            Image(systemName: "chevron.down.circle.fill")
                                .font(.caption)
                        }
                        .foregroundStyle(MimiTheme.primary)
                    }
                }
            }

            Spacer()

            if appState.activeChild != nil || !children.isEmpty {
                HStack(spacing: 10) {
                    Button {
                        showCardConfig = true
                    } label: {
                        MimiIconBadge(
                            systemName: "slider.horizontal.3",
                            tint: .primary,
                            softBackground: MimiTheme.cardBackground,
                            size: 38,
                            iconFontSize: 16,
                            cornerRadius: 12
                        )
                        .shadow(color: MimiTheme.warmShadow, radius: 6, x: 0, y: 2)
                    }

                    Button {
                        showQuickRecord = true
                    } label: {
                        MimiIconBadge(
                            systemName: "plus",
                            tint: .white,
                            softBackground: MimiTheme.primary,
                            size: 38,
                            iconFontSize: 17,
                            cornerRadius: 12
                        )
                        .shadow(color: MimiTheme.primary.opacity(0.3), radius: 8, x: 0, y: 3)
                    }
                }
            }
        }
        .padding(.bottom, 2)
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

// MARK: - 1. 宝贝成长名片
private struct ChildHeaderCard: View {
    let child: ChildProfile

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                avatarView

                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .center, spacing: 6) {
                        Text(child.name)
                            .font(.title2.weight(.bold))
                        if let nickname = child.nickname, !nickname.isEmpty {
                            Text("· \(nickname)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(child.formattedAge)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(MimiTheme.primary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(MimiTheme.primarySoft)
                            .clipShape(Capsule())
                    }

                    Text("生日 \(child.birthday.formatted(date: .numeric, time: .omitted))")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Image(systemName: "sun.max.fill")
                            .font(.subheadline)
                            .foregroundStyle(MimiTheme.accentGold)
                        Text("已陪伴成长第")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("\(child.growthDaysSinceBirth)")
                            .mimiMetricNumberStyle()
                            .foregroundStyle(MimiTheme.primary)
                        Text("天")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 2)
                }
            }
        }
        .padding(MimiTheme.cardPadding)
        .background(
            LinearGradient(
                colors: [MimiTheme.cardWarmGradientStart, MimiTheme.cardBackground],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: MimiTheme.cornerRadiusLarge, style: .continuous))
        .shadow(color: MimiTheme.warmShadow, radius: 12, x: 0, y: 4)
    }

    @ViewBuilder
    private var avatarView: some View {
        ZStack {
            Circle()
                .fill(Color.white)
                .frame(width: 78, height: 78)
                .overlay(
                    Circle()
                        .stroke(MimiTheme.primary.opacity(0.65), lineWidth: 2.5)
                )

            if let avatar = FileStorageManager.shared.loadImage(relativePath: child.avatarPath) {
                Image(uiImage: avatar)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 70, height: 70)
                    .clipShape(Circle())
            } else {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [MimiTheme.primarySoft, MimiTheme.accentGoldSoft],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    VStack(spacing: 2) {
                        Image(systemName: "face.smiling.inverse")
                            .font(.system(size: 26, weight: .medium))
                            .foregroundStyle(MimiTheme.primary)
                        Text(String(child.name.prefix(1)))
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(MimiTheme.primary.opacity(0.85))
                    }
                }
                .frame(width: 70, height: 70)
            }
        }
    }
}

// MARK: - 2. 最新身体发育（带出生基准徽章）
private struct LatestMetricsCard: View {
    let child: ChildProfile
    let context: NSManagedObjectContext

    var body: some View {
        let latest = fetchLatestMeasurement()
        let height = latest?.heightCm ?? child.birthHeightCm
        let weight = latest?.weightKg ?? child.birthWeightKg
        let isBirthBaseline = (latest == nil)

        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                MimiIconBadge(
                    systemName: "ruler.fill",
                    tint: MimiTheme.secondary,
                    softBackground: MimiTheme.secondarySoft,
                    size: 30,
                    iconFontSize: 14,
                    cornerRadius: 9
                )
                Text("最新身体发育")
                    .font(.headline.weight(.bold))
                Spacer()
                Text(isBirthBaseline ? "出生基准" : (latest?.eventDate.formatted(date: .abbreviated, time: .omitted) ?? ""))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(isBirthBaseline ? MimiTheme.accentGold : MimiTheme.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(isBirthBaseline ? MimiTheme.accentGoldSoft : MimiTheme.secondarySoft)
                    .clipShape(Capsule())
            }

            HStack(spacing: 10) {
                metricBox(
                    title: "身高",
                    value: height > 0 ? String(format: "%.1f", height) : "--",
                    unit: "cm",
                    tint: MimiTheme.secondary,
                    bg: MimiTheme.secondarySoft
                )
                metricBox(
                    title: "体重",
                    value: weight > 0 ? String(format: "%.2f", weight) : "--",
                    unit: "kg",
                    tint: MimiTheme.softBlue,
                    bg: MimiTheme.softBlueSoft
                )
                metricBox(
                    title: "BMI",
                    value: (latest?.bmi ?? 0) > 0 ? String(format: "%.1f", latest?.bmi ?? 0) : "--",
                    unit: "儿童参考",
                    tint: MimiTheme.accentGold,
                    bg: MimiTheme.accentGoldSoft
                )
            }

            if isBirthBaseline {
                Text("当前展示出生基础数据，点击右上角 + 添加最新测量记录")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .mimiCard()
    }

    private func metricBox(title: String, value: String, unit: String, tint: Color, bg: Color) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            Text(value)
                .mimiMetricNumberStyle()
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(unit)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(bg)
        .clipShape(RoundedRectangle(cornerRadius: MimiTheme.cornerRadiusMedium, style: .continuous))
    }

    private func fetchLatestMeasurement() -> GrowthMeasurement? {
        let req = NSFetchRequest<GrowthMeasurement>(entityName: "GrowthMeasurement")
        req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        req.sortDescriptors = [NSSortDescriptor(key: "eventDate", ascending: false)]
        req.fetchLimit = 1
        return try? context.fetch(req).first
    }
}

// MARK: - 3. 快捷记录入口（悬浮图标底座）
private struct QuickEntryCard: View {
    let onQuickRecord: () -> Void
    let onSelectTab: (AppTab) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            MimiSectionHeader(
                title: "快捷记录",
                icon: "bolt.heart.fill",
                tint: MimiTheme.primary,
                softBackground: MimiTheme.primarySoft
            )

            HStack(spacing: 10) {
                quickButton(title: "写记录", icon: "square.and.pencil", tint: MimiTheme.primary, bg: MimiTheme.primarySoft, action: onQuickRecord)
                quickButton(title: "成长档案", icon: "list.bullet.clipboard", tint: MimiTheme.secondary, bg: MimiTheme.secondarySoft) {
                    onSelectTab(.records)
                }
                quickButton(title: "相册声音", icon: "mic.circle.fill", tint: MimiTheme.accentGold, bg: MimiTheme.accentGoldSoft) {
                    onSelectTab(.album)
                }
                quickButton(title: "问 AI", icon: "sparkles", tint: MimiTheme.softPurple, bg: MimiTheme.softPurpleSoft) {
                    onSelectTab(.aiGrowth)
                }
            }
        }
        .mimiCard()
    }

    private func quickButton(title: String, icon: String, tint: Color, bg: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                MimiIconBadge(
                    systemName: icon,
                    tint: tint,
                    softBackground: bg,
                    size: 44,
                    iconFontSize: 20,
                    cornerRadius: 14
                )
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(MimiTheme.background.opacity(0.65))
            .clipShape(RoundedRectangle(cornerRadius: MimiTheme.cornerRadiusMedium, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 4. 照片、视频与声音（左右双列视觉卡）
private struct RecentMediaCard: View {
    let child: ChildProfile
    let context: NSManagedObjectContext
    let onViewAll: () -> Void

    var body: some View {
        let mediaCount = countEntity("MediaAsset")
        let voiceCount = countEntity("VoiceRecord")

        VStack(alignment: .leading, spacing: 12) {
            MimiSectionHeader(
                title: "照片、视频与声音",
                icon: "photo.stack.fill",
                tint: MimiTheme.accentGold,
                softBackground: MimiTheme.accentGoldSoft,
                trailingText: "进入相册",
                onTrailingTap: onViewAll
            )

            HStack(spacing: 12) {
                Button(action: onViewAll) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            MimiIconBadge(
                                systemName: "photo.on.rectangle.angled",
                                tint: MimiTheme.accentGold,
                                softBackground: .white.opacity(0.85),
                                size: 34,
                                iconFontSize: 16,
                                cornerRadius: 10
                            )
                            Spacer()
                            Image(systemName: "viewfinder")
                                .font(.caption)
                                .foregroundStyle(MimiTheme.accentGold.opacity(0.75))
                        }
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("\(mediaCount)")
                                .mimiMetricNumberStyle()
                                .foregroundStyle(.primary)
                            Text("份")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Text("影像资料")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(MimiTheme.accentGoldSoft)
                    .clipShape(RoundedRectangle(cornerRadius: MimiTheme.cornerRadiusMedium, style: .continuous))
                }
                .buttonStyle(.plain)

                Button(action: onViewAll) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            MimiIconBadge(
                                systemName: "waveform",
                                tint: MimiTheme.softPurple,
                                softBackground: .white.opacity(0.85),
                                size: 34,
                                iconFontSize: 16,
                                cornerRadius: 10
                            )
                            Spacer()
                            soundWaveDecoration
                        }
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("\(voiceCount)")
                                .mimiMetricNumberStyle()
                                .foregroundStyle(.primary)
                            Text("段")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Text("声音档案")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(MimiTheme.softPurpleSoft)
                    .clipShape(RoundedRectangle(cornerRadius: MimiTheme.cornerRadiusMedium, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .mimiCard()
    }

    private var soundWaveDecoration: some View {
        HStack(spacing: 2.5) {
            ForEach([8.0, 14.0, 10.0, 16.0, 7.0], id: \.self) { h in
                Capsule()
                    .fill(MimiTheme.softPurple.opacity(0.6))
                    .frame(width: 2.5, height: h)
            }
        }
    }

    private func countEntity(_ name: String) -> Int {
        let req = NSFetchRequest<NSFetchRequestResult>(entityName: name)
        req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", child.id as CVarArg)
        return (try? context.count(for: req)) ?? 0
    }
}

// MARK: - 其余首页卡片（统一温暖手账卡片风格）
private struct RecentGrowthRecordsCard: View {
    let child: ChildProfile
    let context: NSManagedObjectContext
    let onViewAll: () -> Void

    var body: some View {
        let diaries = fetchRecentDiaries()
        let milestones = fetchRecentMilestones()

        VStack(alignment: .leading, spacing: 10) {
            MimiSectionHeader(title: "最近成长记录", icon: "book.pages.fill", tint: MimiTheme.primary, softBackground: MimiTheme.primarySoft, trailingText: "查看全部", onTrailingTap: onViewAll)
            if diaries.isEmpty && milestones.isEmpty {
                Text("暂无成长日记或里程碑记录，点击右上角 + 写下第一条吧。")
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

private struct RecentLearningCard: View {
    let child: ChildProfile
    let context: NSManagedObjectContext
    let onViewAll: () -> Void

    var body: some View {
        let items = fetchLearning()
        VStack(alignment: .leading, spacing: 10) {
            MimiSectionHeader(title: "最近学习成果", icon: "graduationcap.fill", tint: MimiTheme.softBlue, softBackground: MimiTheme.softBlueSoft, trailingText: "详情", onTrailingTap: onViewAll)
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
            MimiSectionHeader(title: "最近健康记录", icon: "cross.case.fill", tint: MimiTheme.secondary, softBackground: MimiTheme.secondarySoft, trailingText: "详情", onTrailingTap: onViewAll)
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
            MimiSectionHeader(title: "本月成长摘要", icon: "calendar.badge.clock", tint: MimiTheme.secondary, softBackground: MimiTheme.secondarySoft)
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
            MimiSectionHeader(title: "AI 与成长提醒", icon: "bell.badge.fill", tint: MimiTheme.accentGold, softBackground: MimiTheme.accentGoldSoft, trailingText: "AI 成长", onTrailingTap: onOpenAI)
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
            MimiSectionHeader(title: "生日与纪念日", icon: "gift.fill", tint: MimiTheme.primary, softBackground: MimiTheme.primarySoft)
            HStack(alignment: .firstTextBaseline) {
                Text("距离下一次生日还有")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(child.daysUntilNextBirthday)")
                    .mimiMetricNumberStyle()
                    .foregroundStyle(MimiTheme.primary)
                Text("天")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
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
            MimiSectionHeader(title: "待确认 AI 整理任务", icon: "checkmark.seal", tint: MimiTheme.softPurple, softBackground: MimiTheme.softPurpleSoft, trailingText: "去确认", onTrailingTap: onOpenAI)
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
            MimiSectionHeader(title: "最近一次家庭旅行", icon: "airplane.departure", tint: MimiTheme.softBlue, softBackground: MimiTheme.softBlueSoft, trailingText: "足迹地图", onTrailingTap: onOpenAlbum)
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
            MimiSectionHeader(title: "时间胶囊倒计时", icon: "hourglass", tint: MimiTheme.softPurple, softBackground: MimiTheme.softPurpleSoft, trailingText: "查看信箱", onTrailingTap: onOpenProfile)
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
            MimiSectionHeader(title: "AI 今日成长摘要", icon: "sparkles.rectangle.stack", tint: MimiTheme.softPurple, softBackground: MimiTheme.softPurpleSoft, trailingText: "AI 问答", onTrailingTap: onOpenAI)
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
            MimiSectionHeader(title: "本周家庭活动建议", icon: "figure.2.and.child.holdinghands", tint: MimiTheme.secondary, softBackground: MimiTheme.secondarySoft, trailingText: "活动管家", onTrailingTap: onOpenAI)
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
            MimiSectionHeader(title: "未整理资料提醒", icon: "tray.full", tint: MimiTheme.accentGold, softBackground: MimiTheme.accentGoldSoft, trailingText: "去整理", onTrailingTap: onOpenAlbum)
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
