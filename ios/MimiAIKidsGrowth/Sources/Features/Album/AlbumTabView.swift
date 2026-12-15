import SwiftUI

struct AlbumTabView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        NavigationStack {
            Group {
                if let child = appState.activeChild {
                    List {
                        Section("影像与声音") {
                            NavigationLink {
                                PhotoGalleryView(child: child)
                            } label: {
                                Label("照片管理与回收站", systemImage: "photo.on.rectangle")
                            }

                            NavigationLink {
                                VideoGalleryView(child: child)
                            } label: {
                                Label("视频档案与导出", systemImage: "video.fill")
                            }

                            NavigationLink {
                                VoiceArchiveView(child: child)
                            } label: {
                                Label("声音成长档案（重点）", systemImage: "waveform")
                            }
                        }

                        Section("家庭数字记忆") {
                            NavigationLink {
                                ArtworkCollectionView(child: child)
                            } label: {
                                Label("作品收藏馆 (OCR)", systemImage: "paintbrush.fill")
                            }

                            NavigationLink {
                                FootprintMapView(child: child)
                            } label: {
                                Label("人生足迹地图", systemImage: "map.fill")
                            }

                            NavigationLink {
                                GrowthInterviewView(child: child)
                            } label: {
                                Label("成长采访", systemImage: "quote.bubble.fill")
                            }

                            NavigationLink {
                                AgePhotoComparisonView(child: child)
                            } label: {
                                Label("年龄照片对比与视频生成", systemImage: "person.2.crop.square.stack")
                            }

                            NavigationLink {
                                UnifiedTimelineView(child: child)
                            } label: {
                                Label("统一成长时间轴", systemImage: "clock.arrow.circlepath")
                            }

                            NavigationLink {
                                FamilyStoryMuseumView(child: child)
                            } label: {
                                Label("家庭故事博物馆", systemImage: "house.and.flag.fill")
                            }

                            NavigationLink {
                                DocumentaryBuilderView(child: child)
                            } label: {
                                Label("成长纪录片工坊", systemImage: "film.stack.fill")
                            }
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
            .navigationTitle("成长相册")
        }
    }
}
