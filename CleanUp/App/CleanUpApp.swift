import SwiftUI

@main struct CleanUpApp: App {
    @StateObject private var store = CleanupStore()
    @AppStorage("cleanup.appearance") private var appearance = "system"
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            CleanUpRootView()
                .environmentObject(store)
                .preferredColorScheme(appearance == "light" ? .light : (appearance == "dark" ? .dark : nil))
                .task { await store.refreshStats() }
                .onChange(of: scenePhase) { _, state in
                    if state == .active { Task { await store.refreshStats(refreshExisting: true) } }
                }
        }
    }
}

struct CleanUpRootView: View {
    @EnvironmentObject private var store: CleanupStore
    @Namespace private var motion

    var body: some View {
        ZStack {
            switch store.page {
            case .home: HomeScreen(motion: motion)
                    .transition(.identity)
            case .permission: PermissionScreen()
            case .empty: EmptyCategoryScreen()
            case .sort: SortScreen(motion: motion)
                    .transition(.identity)
            case .summary: SummaryScreen()
            case .done: FinishedScreen()
            case .results: ResultsScreen()
            case .settings: SettingsScreen()
            }
        }
        .alert("CleanUp", isPresented: Binding(
            get: { store.lastError != nil },
            set: { if !$0 { store.lastError = nil } }
        )) {
            Button("OK", role: .cancel) { store.lastError = nil }
        } message: { Text(store.lastError ?? "") }
    }
}
