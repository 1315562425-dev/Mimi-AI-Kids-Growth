import SwiftUI

struct AIGrowthTabView: View {
    @EnvironmentObject private var appState: AppState
    @State private var quickPrompt = ""
    @State private var navigateToQA = false

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: MimiTheme.cardSpacing) {
                    Text("AI 成长")
                        .mimiLargeTitleStyle()
                        .padding(.bottom, 2)

                    if let child = appState.activeChild {
                        // 顶部薰衣草紫渐变「AI 成长伙伴」核心互动卡片
                        aiHeroCard(child: child)

                        // 双列图文能力卡片
                        LazyVGrid(columns: columns, spacing: 12) {
                            aiGridCard(
                                title: "AI 月度与年度报告",
                                subtitle: "真实数据汇总 · PDF 导出",
                                icon: "doc.richtext.fill",
                                tint: MimiTheme.softPurple,
                                softBg: MimiTheme.softPurpleSoft
                            ) {
                                AIReportsView(child: child)
                            }

                            aiGridCard(
                                title: "趋势分析与活动",
                                subtitle: "客观趋势 · 适龄活动建议",
                                icon: "chart.line.uptrend.xyaxis",
                                tint: MimiTheme.secondary,
                                softBg: MimiTheme.secondarySoft
                            ) {
                                AITrendAndActivityView(child: child)
                            }

                            aiGridCard(
                                title: "亲子故事与故事书",
                                subtitle: "专属童话 · 明确区分虚构",
                                icon: "book.closed.fill",
                                tint: MimiTheme.primary,
                                softBg: MimiTheme.primarySoft
                            ) {
                                AIStoryBookView(child: child)
                            }

                            aiGridCard(
                                title: "AI 自动整理草稿",
                                subtitle: "先生成草稿 · 家长确认写入",
                                icon: "wand.and.stars",
                                tint: MimiTheme.accentGold,
                                softBg: MimiTheme.accentGoldSoft
                            ) {
                                AIAutoOrganizeView(child: child)
                            }

                            aiGridCard(
                                title: "待确认与补全提醒",
                                subtitle: "审核建议 · 记忆空白检测",
                                icon: "checkmark.seal.fill",
                                tint: MimiTheme.softPurple,
                                softBg: MimiTheme.softPurpleSoft
                            ) {
                                AIReviewCenterView(child: child)
                            }

                            aiGridCard(
                                title: "AI 亲子活动管家",
                                subtitle: "周末游戏 · 加入家庭计划",
                                icon: "figure.2.and.child.holdinghands",
                                tint: MimiTheme.softBlue,
                                softBg: MimiTheme.softBlueSoft
                            ) {
                                AIActivityPlannerView(child: child)
                            }
                        }
                    } else {
                        MimiEmptyStateView(
                            icon: "sparkles",
                            title: "请先创建宝宝档案",
                            subtitle: "创建宝宝档案后，AI 成长伙伴即可基于真实记录为您提供问答、报告与故事创作。"
                        )
                    }

                    // 底部独立设置条
                    NavigationLink {
                        AISettingsView()
                    } label: {
                        HStack(spacing: 12) {
                            MimiIconBadge(
                                systemName: "key.fill",
                                tint: MimiTheme.softPurple,
                                softBackground: MimiTheme.softPurpleSoft,
                                size: 38,
                                iconFontSize: 16,
                                cornerRadius: 11
                            )
                            VStack(alignment: .leading, spacing: 2) {
                                Text("DeepSeek / OpenAI 配置与隐私")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                Text("API Key 保存于 Keychain · 上传前家长确认")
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
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(MimiTheme.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $navigateToQA) {
                if let child = appState.activeChild {
                    AIQAView(child: child)
                }
            }
        }
    }

    private func aiHeroCard(child: ChildProfile) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.white.opacity(0.22))
                        .frame(width: 40, height: 40)
                    Image(systemName: "bubble.left.and.sparkles.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("AI 成长伙伴")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.white)
                    Text("基于 \(child.name) 的真实档案回答 · 可追溯来源")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.85))
                }
                Spacer()
                NavigationLink {
                    AIMemorySearchView(child: child)
                } label: {
                    Image(systemName: "magnifyingglass")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(8)
                        .background(Color.white.opacity(0.2))
                        .clipShape(Circle())
                }
            }

            HStack(spacing: 8) {
                TextField("问问宝宝过去真实发生的事...", text: $quickPrompt)
                    .font(.subheadline)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(Color.white.opacity(0.94))
                    .foregroundStyle(.black)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                NavigationLink {
                    AIQAView(child: child)
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(.white)
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    NavigationLink("回顾最近成长变化") {
                        AIQAView(child: child)
                    }
                    .font(.caption.weight(.medium))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.22))
                    .foregroundStyle(.white)
                    .clipShape(Capsule())

                    NavigationLink("整理本周日常草稿") {
                        AIAutoOrganizeView(child: child)
                    }
                    .font(.caption.weight(.medium))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.22))
                    .foregroundStyle(.white)
                    .clipShape(Capsule())

                    NavigationLink("自然语言检索记忆") {
                        AIMemorySearchView(child: child)
                    }
                    .font(.caption.weight(.medium))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.22))
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
                }
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [Color(hex: "6B5CE7"), Color(hex: "9284F8")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: MimiTheme.cornerRadiusLarge, style: .continuous))
        .shadow(color: Color(hex: "6B5CE7").opacity(0.24), radius: 14, x: 0, y: 6)
    }

    private func aiGridCard<Destination: View>(
        title: String,
        subtitle: String,
        icon: String,
        tint: Color,
        softBg: Color,
        @ViewBuilder destination: @escaping () -> Destination
    ) -> some View {
        NavigationLink {
            destination()
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                MimiIconBadge(
                    systemName: icon,
                    tint: tint,
                    softBackground: softBg,
                    size: 40,
                    iconFontSize: 18,
                    cornerRadius: 12
                )
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
            .mimiCard(padding: 14)
        }
        .buttonStyle(.plain)
    }
}
