import SwiftUI

/// 全 App 固定五个一级导航：首页、成长记录、AI 成长、成长相册、我的
struct MainTabView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        ZStack(alignment: .top) {
            TabView(selection: $appState.selectedTab) {
                HomeView()
                    .tabItem {
                        Label(AppTab.home.title, systemImage: AppTab.home.systemImage)
                    }
                    .tag(AppTab.home)

                RecordsTabView()
                    .tabItem {
                        Label(AppTab.records.title, systemImage: AppTab.records.systemImage)
                    }
                    .tag(AppTab.records)

                AIGrowthTabView()
                    .tabItem {
                        Label(AppTab.aiGrowth.title, systemImage: AppTab.aiGrowth.systemImage)
                    }
                    .tag(AppTab.aiGrowth)

                AlbumTabView()
                    .tabItem {
                        Label(AppTab.album.title, systemImage: AppTab.album.systemImage)
                    }
                    .tag(AppTab.album)

                ProfileTabView()
                    .tabItem {
                        Label(AppTab.profile.title, systemImage: AppTab.profile.systemImage)
                    }
                    .tag(AppTab.profile)
            }

            if let toast = appState.toastMessage {
                Text(toast)
                    .font(.subheadline.weight(.medium))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .shadow(radius: 6)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: appState.toastMessage)
    }
}
