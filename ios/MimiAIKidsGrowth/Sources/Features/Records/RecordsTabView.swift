import SwiftUI

struct RecordsTabView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        NavigationStack {
            Group {
                if let child = appState.activeChild {
                    List {
                        Section("检索与统计") {
                            NavigationLink {
                                GlobalSearchStatsView(child: child)
                            } label: {
                                Label("全局搜索与统计", systemImage: "magnifyingglass.circle.fill")
                            }
                        }

                        Section("成长档案模块") {
                            NavigationLink {
                                PhysicalGrowthView(child: child)
                            } label: {
                                Label("身体发育与生长曲线", systemImage: "ruler.fill")
                            }

                            NavigationLink {
                                HealthArchiveView(child: child)
                            } label: {
                                Label("健康档案、用药与疫苗", systemImage: "cross.case.fill")
                            }

                            NavigationLink {
                                LearningGrowthView(child: child)
                            } label: {
                                Label("学习成长", systemImage: "graduationcap.fill")
                            }

                            NavigationLink {
                                LifeEventsView(child: child)
                            } label: {
                                Label("生活成长", systemImage: "sun.max.fill")
                            }

                            NavigationLink {
                                MilestonesView(child: child)
                            } label: {
                                Label("成长里程碑", systemImage: "flag.fill")
                            }

                            NavigationLink {
                                EmotionObservationView(child: child)
                            } label: {
                                Label("性格与情绪观察", systemImage: "heart.fill")
                            }

                            NavigationLink {
                                SkillTreeView(child: child)
                            } label: {
                                Label("兴趣技能树", systemImage: "sparkles")
                            }

                            NavigationLink {
                                HabitsView(child: child)
                            } label: {
                                Label("生活习惯", systemImage: "checkmark.seal.fill")
                            }

                            NavigationLink {
                                GrowthDiaryView(child: child)
                            } label: {
                                Label("成长日记", systemImage: "note.text")
                            }
                        }
                    }
                } else {
                    MimiEmptyStateView(
                        icon: "person.crop.circle.badge.plus",
                        title: "请先创建宝宝档案",
                        subtitle: "在首页创建宝宝档案后，即可开始记录身体发育、健康、学习与生活成长。"
                    )
                }
            }
            .navigationTitle("成长记录")
        }
    }
}
