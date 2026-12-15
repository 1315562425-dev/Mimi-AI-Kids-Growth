import SwiftUI

/// 全 App 固定五个一级导航：首页、成长记录、AI 成长、成长相册、我的
struct MainTabView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        ZStack(alignment: .top) {
            TabView(selection: $appState.selectedTab) {
                HomeView()
                    .toolbar(.hidden, for: .tabBar)
                    .tag(AppTab.home)

                RecordsTabView()
                    .toolbar(.hidden, for: .tabBar)
                    .tag(AppTab.records)

                AIGrowthTabView()
                    .toolbar(.hidden, for: .tabBar)
                    .tag(AppTab.aiGrowth)

                AlbumTabView()
                    .toolbar(.hidden, for: .tabBar)
                    .tag(AppTab.album)

                ProfileTabView()
                    .toolbar(.hidden, for: .tabBar)
                    .tag(AppTab.profile)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                WarmTabBar(selectedTab: $appState.selectedTab)
            }

            if let toast = appState.toastMessage {
                Text(toast)
                    .font(.subheadline.weight(.medium))
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial)
                    .background(MimiTheme.cardBackground.opacity(0.65))
                    .clipShape(Capsule())
                    .shadow(color: MimiTheme.warmShadow, radius: 10, x: 0, y: 4)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: appState.toastMessage)
    }
}

private struct WarmTabBar: View {
    @Binding var selectedTab: AppTab

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AppTab.allCases) { tab in
                let isSelected = (selectedTab == tab)
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                        selectedTab = tab
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.systemImage)
                            .font(.system(size: 18, weight: isSelected ? .semibold : .regular))
                        Text(tab.title)
                            .font(.system(size: 10.5, weight: isSelected ? .semibold : .medium))
                            .lineLimit(1)
                    }
                    .foregroundStyle(isSelected ? MimiTheme.primary : Color.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(
                        Capsule(style: .continuous)
                            .fill(isSelected ? MimiTheme.primarySoft : Color.clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .background(
            ZStack {
                Rectangle().fill(.ultraThinMaterial)
                MimiTheme.background.opacity(0.72)
            }
            .ignoresSafeArea(edges: .bottom)
        )
        .overlay(alignment: .top) {
            Rectangle()
                .fill(MimiTheme.warmShadow)
                .frame(height: 0.5)
        }
    }
}
