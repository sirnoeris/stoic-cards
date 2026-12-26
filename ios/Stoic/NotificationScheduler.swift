import Foundation
import StoicCore
import UserNotifications

enum NotificationScheduler {
    static let identifierPrefix = "stoic.morning."

    static func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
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

            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let request = UNNotificationRequest(
                identifier: identifierPrefix + selection.dayKey,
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
