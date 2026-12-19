import CoreData
import SwiftUI

struct AlbumTabView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: MimiTheme.cardSpacing) {
                    Text("成长相册")
                        .mimiLargeTitleStyle()
                        .padding(.bottom, 2)

                    if let child = appState.activeChild {
                        // 独立「成长影像」中心入口卡片
                        NavigationLink {
                            GrowthMediaCenterView(child: child)
                        } label: {
                            HStack(spacing: 14) {
                                MimiIconBadge(
                                    systemName: "photo.stack.fill",
                                    tint: .white,
                                    softBackground: MimiTheme.primary,
                                    size: 48,
                                    iconFontSize: 22,
                                    cornerRadius: 15
                                )
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("成长影像中心")
                                        .font(.headline.weight(.bold))
                                        .foregroundStyle(.primary)
                                    Text("全部照片与视频 · 年月/成长阶段浏览 · 收藏与批量管理")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                            .mimiCard()
                        }
                        .buttonStyle(.plain)

                        // 顶部「影像与声音」三联视觉入口卡片
                        mediaTripletSection(child: child)

                        // 家庭数字记忆：高低错落展馆布局
                        Text("家庭数字记忆博物馆")
                            .font(.headline.weight(.bold))
                            .padding(.top, 4)

                        // 两张大尺寸特色卡：「作品收藏馆 (OCR)」和「年龄照片对比与视频生成」
                        HStack(spacing: 12) {
                            featuredMemoryCard(
                                title: "作品收藏馆",
                                subtitle: "绘画奖状扫描 · OCR 核对",
                                badgeText: "\(countEntity("ArtworkRecord", childId: child.id)) 件",
                                icon: "paintbrush.fill",
                                tint: MimiTheme.primary,
                                softBg: MimiTheme.primarySoft
                            ) {
                                ArtworkCollectionView(child: child)
                            }

                            featuredMemoryCard(
                                title: "年龄对比视频",
                                subtitle: "并排滑动对比 · MP4 合成",
                                badgeText: "成长变化",
                                icon: "person.2.crop.square.stack.fill",
                                tint: MimiTheme.softBlue,
                                softBg: MimiTheme.softBlueSoft
                            ) {
                                AgePhotoComparisonView(child: child)
                            }
                        }

                        // 三张精简磁贴卡：「人生足迹地图」「成长采访」「统一成长时间轴」
                        HStack(spacing: 10) {
                            compactTileCard(
                                title: "足迹地图",
                                subtitle: "\(countEntity("TravelRecord", childId: child.id)) 处",
                                icon: "map.fill",
                                tint: MimiTheme.secondary,
                                softBg: MimiTheme.secondarySoft
                            ) {
                                FootprintMapView(child: child)
                            }

                            compactTileCard(
                                title: "成长采访",
                                subtitle: "\(countEntity("InterviewRecord", childId: child.id)) 条",
                                icon: "quote.bubble.fill",
                                tint: MimiTheme.accentGold,
                                softBg: MimiTheme.accentGoldSoft
                            ) {
                                GrowthInterviewView(child: child)
                            }

                            compactTileCard(
                                title: "时间轴",
                                subtitle: "按年查看",
                                icon: "clock.arrow.circlepath",
                                tint: MimiTheme.softPurple,
                                softBg: MimiTheme.softPurpleSoft
                            ) {
                                UnifiedTimelineView(child: child)
                            }
                        }

                        // 2.0 扩展展馆：家庭故事博物馆 & 成长纪录片工坊
                        HStack(spacing: 12) {
                            featuredMemoryCard(
                                title: "家庭故事博物馆",
                                subtitle: "长辈童年与老故事",
                                badgeText: "\(countEntity("FamilyRelationship", childId: child.id)) 篇",
                                icon: "house.and.flag.fill",
                                tint: MimiTheme.accentGold,
                                softBg: MimiTheme.accentGoldSoft
                            ) {
                                FamilyStoryMuseumView(child: child)
                            }

                            featuredMemoryCard(
                                title: "成长纪录片工坊",
                                subtitle: "主题模板 · 导出纪念片",
                                badgeText: "MP4",
                                icon: "film.stack.fill",
                                tint: MimiTheme.softPurple,
                                softBg: MimiTheme.softPurpleSoft
                            ) {
                                DocumentaryBuilderView(child: child)
                            }
                        }
                    } else {
                        MimiEmptyStateView(
                            icon: "photo.on.rectangle.angled",
                            title: "请先创建宝宝档案",
                            subtitle: "在首页创建宝宝档案后，即可管理照片、视频、声音与家庭数字记忆。"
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

    private func mediaTripletSection(child: ChildProfile) -> some View {
        let photoCount = countMedia(type: "photo", childId: child.id)
        let videoCount = countMedia(type: "video", childId: child.id)
        let voiceCount = countEntity("VoiceRecord", childId: child.id)

        return VStack(spacing: 12) {
            // 重点突出：声音成长档案（带声波视觉装饰）
            NavigationLink {
                VoiceArchiveView(child: child)
            } label: {
                HStack(spacing: 14) {
                    MimiIconBadge(
                        systemName: "waveform",
                        tint: .white,
                        softBackground: MimiTheme.softPurple,
                        size: 48,
                        iconFontSize: 22,
                        cornerRadius: 15
                    )
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text("声音成长档案")
                                .font(.headline.weight(.bold))
                                .foregroundStyle(.primary)
                            Text("重点")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(MimiTheme.softPurple)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(MimiTheme.softPurpleSoft)
                                .clipShape(Capsule())
                        }
                        Text("宝宝说话、唱歌、父母寄语 · 原始录音永久保留")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        HStack(spacing: 2.5) {
                            ForEach([8.0, 15.0, 11.0, 18.0, 9.0], id: \.self) { h in
                                Capsule()
                                    .fill(MimiTheme.softPurple.opacity(0.75))
                                    .frame(width: 2.5, height: h)
                            }
                        }
                        Text("\(voiceCount) 段")
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(MimiTheme.softPurple)
                    }
                }
                .mimiCard()
            }
            .buttonStyle(.plain)

            // 照片管理 & 视频档案 双列卡
            HStack(spacing: 12) {
                NavigationLink {
                    PhotoGalleryView(child: child)
                } label: {
                    HStack(spacing: 10) {
                        MimiIconBadge(
                            systemName: "photo.on.rectangle.angled",
                            tint: MimiTheme.accentGold,
                            softBackground: MimiTheme.accentGoldSoft,
                            size: 42,
                            iconFontSize: 18,
                            cornerRadius: 13
                        )
                        VStack(alignment: .leading, spacing: 2) {
                            Text("照片馆")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.primary)
                            Text("\(photoCount) 张 · 回收站")
                                .font(.caption)
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .mimiCard(padding: 14)
                }
                .buttonStyle(.plain)

                NavigationLink {
                    VideoGalleryView(child: child)
                } label: {
                    HStack(spacing: 10) {
                        MimiIconBadge(
                            systemName: "video.fill",
                            tint: MimiTheme.softBlue,
                            softBackground: MimiTheme.softBlueSoft,
                            size: 42,
                            iconFontSize: 18,
                            cornerRadius: 13
                        )
                        VStack(alignment: .leading, spacing: 2) {
                            Text("视频馆")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.primary)
                            Text("\(videoCount) 段 · 完整导出")
                                .font(.caption)
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .mimiCard(padding: 14)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func featuredMemoryCard<Destination: View>(
        title: String,
        subtitle: String,
        badgeText: String,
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
                        size: 42,
                        iconFontSize: 19,
                        cornerRadius: 13
                    )
                    Spacer()
                    Text(badgeText)
                        .font(.caption2.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(tint)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(softBg)
                        .clipShape(Capsule())
                }
                Text(title)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, minHeight: 122, alignment: .topLeading)
            .mimiCard(padding: 14)
        }
        .buttonStyle(.plain)
    }

    private func compactTileCard<Destination: View>(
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
            VStack(spacing: 8) {
                MimiIconBadge(
                    systemName: icon,
                    tint: tint,
                    softBackground: softBg,
                    size: 36,
                    iconFontSize: 16,
                    cornerRadius: 11
                )
                Text(title)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.caption2)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .mimiCard(padding: 12)
        }
        .buttonStyle(.plain)
    }

    private func countEntity(_ name: String, childId: UUID) -> Int {
        let req = NSFetchRequest<NSFetchRequestResult>(entityName: name)
        req.predicate = NSPredicate(format: "childId == %@ AND isDeletedFlag == NO", childId as CVarArg)
        return (try? viewContext.count(for: req)) ?? 0
    }

    private func countMedia(type: String, childId: UUID) -> Int {
        let req = NSFetchRequest<NSFetchRequestResult>(entityName: "MediaAsset")
        req.predicate = NSPredicate(format: "childId == %@ AND mediaType == %@ AND isDeletedFlag == NO", childId as CVarArg, type)
        return (try? viewContext.count(for: req)) ?? 0
    }
}
