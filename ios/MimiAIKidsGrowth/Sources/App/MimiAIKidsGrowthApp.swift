import SwiftUI

@main
struct MimiAIKidsGrowthApp: App {
    private let persistenceController = PersistenceController.shared
    @StateObject private var appState = AppState(persistence: PersistenceController.shared)

    init() {
        AIMemoryGapService.registerBackgroundTasks()
    }

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environment(\.managedObjectContext, persistenceController.viewContext)
                .environmentObject(appState)
                .preferredColorScheme(appState.colorScheme)
                .tint(MimiTheme.primary)
                .alert(item: $appState.activeError) { error in
                    Alert(
                        title: Text("提示"),
                        message: Text(error.localizedDescription),
                        dismissButton: .default(Text("知道了"))
                    )
                }
        }
    }
}
