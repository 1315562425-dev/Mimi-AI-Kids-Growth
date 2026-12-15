import CoreData
import SwiftUI

struct RecordsTabView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: MimiTheme.cardSpacing) {
                    Text("成长记录")
                        .mimiLargeTitleStyle()
                        .padding(.bottom, 2)

                    if let child = appState.activeChild {
                        // 顶部圆角搜索栏入口
                        NavigationLink {
                            GlobalSearchStatsView(child: child)
                        } label: {
                            HStack(spacing: 12) {
                                MimiIconBadge(
                                    systemName: "magnifyingglass",
                                    tint: MimiTheme.primary,
                                    softBackground: MimiTheme.primarySoft,
                                    size: 36,
                                    iconFontSize: 16,
                                    cornerRadius: 11
                                )
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("全局搜索与统计")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text("按日期、关键词、事件、人物与地点检索")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                            .mimiCard(padding: 14)
                        }
                        .buttonStyle(.plain)

                        // 2×4 Bento 网格卡片
                        LazyVGrid(columns: columns, spacing: 12) {
                            bentoCard(
                                title: "身体发育",
                                subtitle: "身高体重曲线记录",
                                icon: "ruler.fill",
                                tint: MimiTheme.secondary,
                                softBg: MimiTheme.secondarySoft,
                                count: countEntity("GrowthMeasurement", childId: child.id)
                            ) {
                                PhysicalGrowthView(child: child)
                            }

                            bentoCard(
                                title: "健康档案",
                                subtitle: "疫苗接种与病历",
                                icon: "cross.case.fill",
                                tint: MimiTheme.secondary,
                                softBg: MimiTheme.secondarySoft,
                                count: countEntity("HealthRecord", childId: child.id)
                            ) {
                                HealthArchiveView(child: child)
                            }

                            bentoCard(
                                title: "学习成长",
                                subtitle: "阅读识字与探索",
                                icon: "graduationcap.fill",
                                tint: MimiTheme.softBlue,
                                softBg: MimiTheme.softBlueSoft,
                                count: countEntity("LearningRecord", childId: child.id)
                            ) {
                                LearningGrowthView(child: child)
                            }

                            bentoCard(
                                title: "生活成长",
                                subtitle: "第一次与日常事件",
                                icon: "sun.max.fill",
                                tint: MimiTheme.accentGold,
                                softBg: MimiTheme.accentGoldSoft,
                                count: countEntity("LifeEvent", childId: child.id)
                            ) {
                                LifeEventsView(child: child)
                            }

                            bentoCard(
                                title: "成长里程碑",
                                subtitle: "珍贵时刻印记",
                                icon: "flag.fill",
                                tint: MimiTheme.primary,
                                softBg: MimiTheme.primarySoft,
                                count: countEntity("MilestoneRecord", childId: child.id)
                            ) {
                                MilestonesView(child: child)
                            }

                            bentoCard(
                                title: "性格与情绪",
                                subtitle: "客观事件与互动观察",
                                icon: "heart.fill",
                                tint: MimiTheme.primary,
                                softBg: MimiTheme.primarySoft,
                                count: countEntity("EmotionObservation", childId: child.id)
                            ) {
                                EmotionObservationView(child: child)
                            }

                            bentoCard(
                                title: "兴趣技能树",
                                subtitle: "兴趣发展与阶段成果",
                                icon: "sparkles",
                                tint: MimiTheme.softBlue,
                                softBg: MimiTheme.softBlueSoft,
                                count: countEntity("SkillRecord", childId: child.id)
                            ) {
                                SkillTreeView(child: child)
                            }

                            bentoCard(
                                title: "生活习惯",
                                subtitle: "温和打卡与趋势",
                                icon: "checkmark.seal.fill",
                                tint: MimiTheme.softPurple,
                                softBg: MimiTheme.softPurpleSoft,
                                count: countEntity("HabitRecord", childId: child.id)
                            ) {
                                HabitsView(child: child)
                            }
                        }

                        // 成长日记独立入口卡片
                        NavigationLink {
                            GrowthDiaryView(child: child)
                        } label: {
                            HStack(spacing: 14) {
                                MimiIconBadge(
                                    systemName: "note.text",
                                    tint: MimiTheme.primary,
                                    softBackground: MimiTheme.primarySoft,
                                    size: 44,
                                    iconFontSize: 20,
                                    cornerRadius: 14
                                )
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("成长日记")
                                        .font(.headline.weight(.bold))
                                        .foregroundStyle(.primary)
                                    Text("文字、天气、心情、标签与日常点滴记录")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("\(countEntity("GrowthDiary", childId: child.id)) 篇")
                                    .font(.subheadline.weight(.semibold))
                                    .monospacedDigit()
                                    .foregroundStyle(MimiTheme.primary)
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                            .mimiCard()
                        }
                        .buttonStyle(.plain)
                    } else {
                        MimiEmptyStateView(
                            icon: "person.crop.circle.badge.plus",
                            title: "请先创建宝宝档案",
                            subtitle: "在首页创建宝宝档案后，即可开始记录身体发育、健康、学习与生活成长。"
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(MimiTheme.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private func bentoCard<Destination: View>(
        title: String,
        subtitle: String,
        icon: String,
        tint: Color,
        softBg: Color,
        count: Int,
        @ViewBuilder destination: @escaping () -> Destination
    ) -> some View {
        NavigationLink {
            destination()
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    MimiIconBadge(
                        systemName: icon,
                        tint: tint,
                        softBackground: softBg,
                        size: 40,
                        iconFontSize: 18,
                        cornerRadius: 12
                    )
                    Spacer()
                    Text("\(count)")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(tint)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(softBg)
                        .clipShape(Capsule())
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .mimiCard(padding: 14)
        }
        .buttonStyle(.plain)
    }

    private func countEntity(_ entityName: String, childId: UUID) -> Int {
        let req = NSFetchRequest<NSFetchRequestResult>(entityName: entityName)
        req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", childId as CVarArg)
        return (try? viewContext.count(for: req)) ?? 0
    }
}
