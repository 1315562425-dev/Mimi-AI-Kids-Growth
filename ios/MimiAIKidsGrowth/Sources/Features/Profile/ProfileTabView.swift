import SwiftUI

struct ProfileTabView: View {
    @EnvironmentObject private var appState: AppState
    @State private var showEditChild = false
    @State private var showNewChild = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: MimiTheme.cardSpacing) {
                    Text("我的")
                        .mimiLargeTitleStyle()
                        .padding(.bottom, 2)

                    if let child = appState.activeChild {
                        // 宝贝档案光晕卡
                        childGlowCard(child: child)

                        // 双列印章质感情感纪念卡片：「未来时间胶囊」&「十八岁纪念册」
                        HStack(spacing: 12) {
                            keepsakeStampCard(
                                title: "未来时间胶囊",
                                subtitle: "写给10/18/20岁的信",
                                stampText: "封存",
                                icon: "hourglass",
                                tint: MimiTheme.accentGold,
                                softBg: MimiTheme.accentGoldSoft
                            ) {
                                TimeCapsuleView(child: child)
                            }

                            keepsakeStampCard(
                                title: "十八岁纪念册",
                                subtitle: "年度记忆 · PDF 导出",
                                stampText: "典藏",
                                icon: "books.vertical.fill",
                                tint: MimiTheme.primary,
                                softBg: MimiTheme.primarySoft
                            ) {
                                MemorialBooksView(child: child)
                            }
                        }

                        // 2.0 独立情感仪式入口：「给未来的自己」&「生日成长仪式」
                        HStack(spacing: 12) {
                            keepsakeStampCard(
                                title: "给未来的自己",
                                subtitle: "每年写给未来的一段话",
                                stampText: "年度",
                                icon: "person.wave.2.fill",
                                tint: MimiTheme.softPurple,
                                softBg: MimiTheme.softPurpleSoft
                            ) {
                                FutureSelfView(child: child)
                            }

                            keepsakeStampCard(
                                title: "生日成长仪式",
                                subtitle: "年度总结与生日纪念册",
                                stampText: "仪式",
                                icon: "birthday.cake.fill",
                                tint: MimiTheme.secondary,
                                softBg: MimiTheme.secondarySoft
                            ) {
                                BirthdayCeremonyView(child: child)
                            }
                        }

                        // 家庭与隐私管理分组卡片
                        VStack(spacing: 0) {
                            profileRowLink(
                                title: "家庭成员与权限管理",
                                subtitle: "精细权限隔离 · 退出即撤销",
                                icon: "person.3.fill",
                                tint: MimiTheme.softBlue,
                                softBg: MimiTheme.softBlueSoft
                            ) {
                                FamilyManagementView()
                            }
                            Divider().padding(.leading, 58)
                            profileRowLink(
                                title: "家庭人物关系档案",
                                subtitle: "爸爸妈妈、爷爷奶奶与外公外婆",
                                icon: "figure.2.and.child.holdinghands",
                                tint: MimiTheme.secondary,
                                softBg: MimiTheme.secondarySoft
                            ) {
                                FamilyRelationshipsView(child: child)
                            }
                            Divider().padding(.leading, 58)
                            profileRowLink(
                                title: "父母私人日记",
                                subtitle: "仅自己/父母可见 · 默认不进 AI",
                                icon: "lock.doc.fill",
                                tint: MimiTheme.softPurple,
                                softBg: MimiTheme.softPurpleSoft
                            ) {
                                ParentDiaryView(child: child)
                            }
                        }
                        .mimiCard(padding: 6)
                    }

                    // 档案与系统设置分组卡片
                    VStack(spacing: 0) {
                        Button {
                            showNewChild = true
                        } label: {
                            HStack(spacing: 12) {
                                MimiIconBadge(
                                    systemName: "plus.circle.fill",
                                    tint: MimiTheme.primary,
                                    softBackground: MimiTheme.primarySoft,
                                    size: 36,
                                    iconFontSize: 16,
                                    cornerRadius: 11
                                )
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("新建宝贝档案")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text("支持多宝贝独立档案与切换")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                        }
                        .buttonStyle(.plain)

                        Divider().padding(.leading, 58)

                        profileRowLink(
                            title: "数据备份与恢复",
                            subtitle: "AES-GCM 加密备份 · JSON/CSV 导出 · 体检",
                            icon: "externaldrive.badge.checkmark",
                            tint: MimiTheme.secondary,
                            softBg: MimiTheme.secondarySoft
                        ) {
                            BackupAndDataView()
                        }

                        Divider().padding(.leading, 58)

                        profileRowLink(
                            title: "基础设置与隐私",
                            subtitle: "深浅色模式 · 安全策略 · 关于软件",
                            icon: "gearshape.fill",
                            tint: MimiTheme.accentGold,
                            softBg: MimiTheme.accentGoldSoft
                        ) {
                            SettingsView()
                        }
                    }
                    .mimiCard(padding: 6)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(MimiTheme.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showEditChild) {
                if let child = appState.activeChild {
                    ChildProfileEditorView(existingChild: child)
                }
            }
            .sheet(isPresented: $showNewChild) {
                ChildProfileEditorView(existingChild: nil)
            }
        }
    }

    private func childGlowCard(child: ChildProfile) -> some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.white)
                    .frame(width: 64, height: 64)
                    .overlay(Circle().stroke(MimiTheme.primary.opacity(0.6), lineWidth: 2))
                if let avatar = FileStorageManager.shared.loadImage(relativePath: child.avatarPath) {
                    Image(uiImage: avatar)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 58, height: 58)
                        .clipShape(Circle())
                } else {
                    Circle()
                        .fill(MimiTheme.primarySoft)
                        .frame(width: 58, height: 58)
                        .overlay {
                            Text(String(child.name.prefix(1)))
                                .font(.title2.bold())
                                .foregroundStyle(MimiTheme.primary)
                        }
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(child.name)
                    .font(.title3.weight(.bold))
                Text("\(child.formattedAge) · 已成长 \(child.growthDaysSinceBirth) 天")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                showEditChild = true
            } label: {
                Text("编辑资料")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(MimiTheme.primary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(MimiTheme.primarySoft)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(MimiTheme.cardPadding)
        .background(
            ZStack(alignment: .topTrailing) {
                LinearGradient(
                    colors: [MimiTheme.cardWarmGradientStart, MimiTheme.cardBackground],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                Circle()
                    .fill(MimiTheme.primary.opacity(0.08))
                    .frame(width: 110, height: 110)
                    .offset(x: 24, y: -32)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: MimiTheme.cornerRadiusLarge, style: .continuous))
        .shadow(color: MimiTheme.warmShadow, radius: 12, x: 0, y: 4)
    }

    private func keepsakeStampCard<Destination: View>(
        title: String,
        subtitle: String,
        stampText: String,
        icon: String,
        tint: Color,
        softBg: Color,
        @ViewBuilder destination: @escaping () -> Destination
    ) -> some View {
        NavigationLink {
            destination()
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    MimiIconBadge(
                        systemName: icon,
                        tint: tint,
                        softBackground: softBg,
                        size: 40,
                        iconFontSize: 18,
                        cornerRadius: 12
                    )
                    Spacer()
                    Text(stampText)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(tint)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .stroke(tint.opacity(0.45), lineWidth: 1)
                        )
                }
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, minHeight: 114, alignment: .topLeading)
            .mimiCard(padding: 14)
        }
        .buttonStyle(.plain)
    }

    private func profileRowLink<Destination: View>(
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
            HStack(spacing: 12) {
                MimiIconBadge(
                    systemName: icon,
                    tint: tint,
                    softBackground: softBg,
                    size: 36,
                    iconFontSize: 16,
                    cornerRadius: 11
                )
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
        .buttonStyle(.plain)
    }
}
