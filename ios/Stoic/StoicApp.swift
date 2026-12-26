import SwiftData
import SwiftUI
import StoicCore

@main
struct StoicApp: App {
    @StateObject private var store: LibraryStore
    @AppStorage("appearancePreference") private var appearanceRaw = AppearancePreference.system.rawValue

    private let container: ModelContainer

    init() {
        let arguments = ProcessInfo.processInfo.arguments
        let reset = arguments.contains("-resetStore")
        if reset {
            Self.clearPersistentStore()
        }
        if let appearance = Self.argumentValue("-appearance") {
            UserDefaults.standard.set(appearance, forKey: "appearancePreference")
        }
        do {
            let canon = try CanonLoader.load(from: .main)
            let container = try Persistence.container(inMemory: arguments.contains("-inMemoryStore"))
            self.container = container
            _store = StateObject(wrappedValue: LibraryStore(canon: canon, context: container.mainContext))
        } catch {
            fatalError("Unable to start Stoic: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(store)
                .preferredColorScheme(AppearancePreference(rawValue: appearanceRaw)?.colorScheme)
        }
        .modelContainer(container)
    }

    private static func argumentValue(_ flag: String) -> String? {
        let args = ProcessInfo.processInfo.arguments
        guard let index = args.firstIndex(of: flag), args.indices.contains(index + 1) else {
            return nil
        }
        return args[index + 1]
    }

    private static func clearPersistentStore() {
        let url = URL.applicationSupportDirectory.appending(path: "StoicStore.store")
        try? FileManager.default.removeItem(at: url)
        AppGroupStore.defaults.removeObject(forKey: AppGroupStore.resurfacingKey)
    }
}
