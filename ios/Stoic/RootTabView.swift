import SwiftUI

struct RootTabView: View {
    @Environment(\.colorScheme) private var scheme
    @State private var tab: Tab = {
        if ProcessInfo.processInfo.arguments.contains("-openLibrary") { return .library }
        if ProcessInfo.processInfo.arguments.contains("-openSettings") { return .settings }
        return .today
    }()

    enum Tab: Hashable {
        case today, library, settings
    }

    var body: some View {
        TabView(selection: $tab) {
            TodayView()
                .tabItem { Label("Today", systemImage: "sun.horizon") }
                .tag(Tab.today)
                .accessibilityIdentifier("tab.today")

            LibraryView()
                .tabItem { Label("Library", systemImage: "books.vertical") }
                .tag(Tab.library)
                .accessibilityIdentifier("tab.library")

            SettingsView()
                .tabItem { Label("Settings", systemImage: "slider.horizontal.3") }
                .tag(Tab.settings)
                .accessibilityIdentifier("tab.settings")
        }
        .toolbarBackground(StoicTheme.background(scheme), for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }
}
