import SwiftData
import SwiftUI
import StoicCore
import UserNotifications

@main
struct StoicApp: App {
    @StateObject private var store: LibraryStore
    @AppStorage("appearancePreference") private var appearanceRaw = AppearancePreference.system.rawValue
    @AppStorage("reminderEnabled") private var reminderEnabled = false
    @AppStorage("reminderHour") private var reminderHour = 8
    @AppStorage("reminderMinute") private var reminderMinute = 0

    private let container: ModelContainer
    private static let notificationDelegate = NotificationOpenDelegate()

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
        UNUserNotificationCenter.current().delegate = Self.notificationDelegate
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(store)
                .preferredColorScheme(AppearancePreference(rawValue: appearanceRaw)?.colorScheme)
                .onOpenURL { url in
                    if let id = StoicDeepLink.passageID(from: url) {
                        store.openPassage(id: id)
                    }
                }
                .task {
                    Self.notificationDelegate.onOpenPassage = { id in
                        store.openPassage(id: id)
                    }
                    await NotificationScheduler.rescheduleAll(
                        reminderEnabled: reminderEnabled,
                        hour: reminderHour,
                        minute: reminderMinute,
                        passages: store.passages,
                        saved: store.savedStates()
                    )
                }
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
        var storeURLs = [
            URL.applicationSupportDirectory.appending(path: "StoicStore.store")
        ]
        if let groupURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: AppGroupStore.suiteName
        ) {
            storeURLs.append(
                groupURL
                    .appending(path: "Library")
                    .appending(path: "Application Support")
                    .appending(path: "StoicStore.store")
            )
        }
        for url in storeURLs {
            for suffix in ["", "-shm", "-wal"] {
                try? FileManager.default.removeItem(at: URL(fileURLWithPath: url.path + suffix))
            }
        }
        AppGroupStore.defaults.removeObject(forKey: AppGroupStore.resurfacingKey)
        AppGroupStore.defaults.removeObject(forKey: AppGroupStore.widgetModeKey)
        UserDefaults.standard.removeObject(forKey: NotificationScheduler.randomEnabledKey)
        UserDefaults.standard.removeObject(forKey: NotificationScheduler.randomCountKey)
        UserDefaults.standard.removeObject(forKey: NotificationScheduler.randomStartHourKey)
        UserDefaults.standard.removeObject(forKey: NotificationScheduler.randomEndHourKey)
    }
}

final class NotificationOpenDelegate: NSObject, UNUserNotificationCenterDelegate {
    var onOpenPassage: ((String) -> Void)?

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let info = response.notification.request.content.userInfo
        if let id = info[StoicDeepLink.passageUserInfoKey] as? String {
            await MainActor.run {
                onOpenPassage?(id)
            }
        }
    }
}
