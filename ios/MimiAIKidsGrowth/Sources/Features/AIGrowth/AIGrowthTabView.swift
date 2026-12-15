import SwiftUI

struct AIGrowthTabView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        NavigationStack {
            List {
                if let child = appState.activeChild {
                    Section("核心 AI 能力") {
                        NavigationLink {
                            AIQAView(child: child)
                        } label: {
                            Label("AI 成长问答（可追溯来源）", systemImage: "bubble.left.and.sparkles")
                        }

                        NavigationLink {
                            AIAutoOrganizeView(child: child)
                        } label: {
                            Label("AI 自动整理草稿", systemImage: "wand.and.stars")
                        }

                        NavigationLink {
                            AIReviewCenterView(child: child)
                        } label: {
                            Label("AI 待确认中心与补全提醒", systemImage: "checkmark.seal.fill")
                        }

                        NavigationLink {
                            AIActivityPlannerView(child: child)
                        } label: {
                            Label("AI 亲子活动管家", systemImage: "figure.2.and.child.holdinghands")
                        }

                        NavigationLink {
                            AIMemorySearchView(child: child)
                        } label: {
                            Label("AI 成长记忆自然语言检索", systemImage: "magnifyingglass")
                        }
                    }

                    Section("报告、分析与故事") {
                        NavigationLink {
                            AIReportsView(child: child)
                        } label: {
                            Label("AI 月度与年度报告 (PDF)", systemImage: "doc.richtext")
                        }

                        NavigationLink {
                            AITrendAndActivityView(child: child)
                        } label: {
                            Label("成长趋势分析与活动建议", systemImage: "chart.line.uptrend.xyaxis")
                        }

                        NavigationLink {
                            AIStoryBookView(child: child)
                        } label: {
                            Label("AI 亲子故事与人生故事书", systemImage: "book.pages")
                        }
                    }
                }

                Section("模型与隐私控制") {
                    NavigationLink {
                        AISettingsView()
                    } label: {
                        Label("DeepSeek / OpenAI 配置与隐私", systemImage: "key.fill")
                    }
                }
            }
            .navigationTitle("AI 成长")
        }
    }
}
