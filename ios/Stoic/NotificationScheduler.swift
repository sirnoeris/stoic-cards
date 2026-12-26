import Foundation
import StoicCore
import UserNotifications

enum NotificationScheduler {
    static let identifierPrefix = "stoic.morning."
    static let randomIdentifierPrefix = RandomQuoteNotificationPlanner.identifierPrefix

    static let randomEnabledKey = "stoic.random.enabled"
    static let randomCountKey = "stoic.random.count"
    static let randomStartHourKey = "stoic.random.startHour"
    static let randomEndHourKey = "stoic.random.endHour"

    static func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    static func currentRandomSettings(defaults: UserDefaults = .standard) -> RandomQuoteNotificationSettings {
        let storedCount = defaults.object(forKey: randomCountKey) as? Int
        let storedStart = defaults.object(forKey: randomStartHourKey) as? Int
        let storedEnd = defaults.object(forKey: randomEndHourKey) as? Int
        return RandomQuoteNotificationSettings(
            enabled: defaults.bool(forKey: randomEnabledKey),
            quotesPerDay: storedCount ?? 2,
            startHour: storedStart ?? 8,
            endHour: storedEnd ?? 21
        ).clamped
    }

    static func rescheduleAll(
        reminderEnabled: Bool,
        hour: Int,
        minute: Int,
        passages: [Passage],
        saved: [SavedPassageState],
        randomSettings: RandomQuoteNotificationSettings = currentRandomSettings()
    ) async {
        await reschedule(
            enabled: reminderEnabled,
            hour: hour,
            minute: minute,
            passages: passages,
            saved: saved
        )
        await rescheduleRandom(settings: randomSettings, passages: passages)
    }

    static func reschedule(
        enabled: Bool,
        hour: Int,
        minute: Int,
        passages: [Passage],
        saved: [SavedPassageState]
    ) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let stale = pending.map(\.identifier).filter { $0.hasPrefix(identifierPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: stale)
        guard enabled else { return }

        let calendar = Calendar.current
        let now = Date()
        for offset in 0..<14 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: now) else { continue }
            var comps = calendar.dateComponents([.year, .month, .day], from: day)
            comps.hour = hour
            comps.minute = minute
            guard let fireDate = calendar.date(from: comps), fireDate > now else { continue }
            guard let selection = DailySelector.selection(
                on: fireDate,
                passages: passages,
                saved: saved,
                calendar: calendar
            ) else { continue }

            let content = UNMutableNotificationContent()
            content.title = "Today’s passage"
            content.subtitle = selection.passage.author
            content.body = preview(selection.passage.quote)
            content.sound = .default
            content.userInfo = [StoicDeepLink.passageUserInfoKey: selection.passage.id]

            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let request = UNNotificationRequest(
                identifier: identifierPrefix + selection.dayKey,
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
        }
    }

    static func rescheduleRandom(
        settings: RandomQuoteNotificationSettings,
        passages: [Passage]
    ) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let stale = pending.map(\.identifier).filter { $0.hasPrefix(randomIdentifierPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: stale)
        guard settings.enabled else { return }

        let remainingPending = await center.pendingNotificationRequests()
        let reserved = remainingPending.count
        let seed = SeededGenerator.seed(from: "stoic.random.\(DayKey.make(from: Date())).\(settings.quotesPerDay).\(settings.startHour).\(settings.endHour)")
        let planned = RandomQuoteNotificationPlanner.plan(
            settings: settings,
            passages: passages,
            now: Date(),
            seed: seed,
            reservedPending: reserved
        )
        let byID = Dictionary(uniqueKeysWithValues: passages.map { ($0.id, $0) })
        let calendar = Calendar.current

        for item in planned {
            guard let passage = byID[item.passageID] else { continue }
            let content = UNMutableNotificationContent()
            content.title = "\(passage.author) · \(passage.source)"
            content.body = passage.text
            content.sound = .default
            content.userInfo = [StoicDeepLink.passageUserInfoKey: passage.id]

            let comps = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: item.fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let request = UNNotificationRequest(
                identifier: item.identifier,
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
        }
    }

    private static func preview(_ quote: String) -> String {
        if quote.count <= 140 { return quote }
        let idx = quote.index(quote.startIndex, offsetBy: 137)
        return String(quote[..<idx]) + "…"
    }
}
