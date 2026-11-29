import SwiftUI

@main struct CleanUpApp: App {
    @StateObject private var store = CleanupStore()
    @AppStorage("cleanup.appearance") private var appearance = "system"

    var body: some Scene {
        WindowGroup {
            CleanUpRootView()
                .environmentObject(store)
                .preferredColorScheme(appearance == "light" ? .light : (appearance == "dark" ? .dark : nil))
                .task { await store.refreshStats() }
        }
    }
}

struct CleanUpRootView: View {
    @EnvironmentObject private var store: CleanupStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            switch store.page {
            case .home: HomeScreen()
            case .permission: PermissionScreen()
            case .analysis: AnalysisScreen()
            case .sort: SortScreen()
            case .summary: SummaryScreen()
            case .done: FinishedScreen()
            case .results: ResultsScreen()
            case .settings: SettingsScreen()
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: store.page)
        .alert("CleanUp", isPresented: Binding(
            get: { store.lastError != nil },
            set: { if !$0 { store.lastError = nil } }
        )) {
            Button("OK", role: .cancel) { store.lastError = nil }
        } message: { Text(store.lastError ?? "") }
    }
}
