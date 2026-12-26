import Foundation

public struct RandomQuoteNotificationSettings: Equatable, Sendable {
    public var enabled: Bool
    public var quotesPerDay: Int
    public var startHour: Int
    public var endHour: Int

    public static let `default` = RandomQuoteNotificationSettings(
        enabled: false,
        quotesPerDay: 2,
        startHour: 8,
        endHour: 21
    )

    public init(enabled: Bool, quotesPerDay: Int, startHour: Int, endHour: Int) {
        self.enabled = enabled
        self.quotesPerDay = quotesPerDay
        self.startHour = startHour
        self.endHour = endHour
    }

    public var clamped: RandomQuoteNotificationSettings {
        let start = min(max(startHour, 0), 23)
        var end = min(max(endHour, 1), 24)
        if end <= start {
            end = min(start + 1, 24)
        }
        return RandomQuoteNotificationSettings(
            enabled: enabled,
            quotesPerDay: min(max(quotesPerDay, 1), 3),
            startHour: start,
            endHour: end
        )
    }
}

public struct PlannedQuoteNotification: Equatable, Sendable {
    public let identifier: String
    public let fireDate: Date
    public let passageID: String
    public let dayKey: String

    public init(identifier: String, fireDate: Date, passageID: String, dayKey: String) {
        self.identifier = identifier
        self.fireDate = fireDate
        self.passageID = passageID
        self.dayKey = dayKey
    }
}

public enum RandomQuoteNotificationPlanner {
    public static let identifierPrefix = "stoic.random."
    public static let horizonDays = 7
    public static let maximumPending = 60
    public static let minimumSpacing: TimeInterval = 90 * 60

    public static func plan(
        settings: RandomQuoteNotificationSettings,
        passages: [Passage],
        now: Date,
        calendar: Calendar = .current,
        seed: UInt64,
        reservedPending: Int = 0
    ) -> [PlannedQuoteNotification] {
        let settings = settings.clamped
        guard settings.enabled, !passages.isEmpty else { return [] }

        let budget = max(0, maximumPending - max(reservedPending, 0))
        guard budget > 0 else { return [] }

        var generator = SeededGenerator(seed: seed)
        var planned: [PlannedQuoteNotification] = []

        for offset in 0..<horizonDays {
            guard planned.count < budget else { break }
            guard let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now)) else {
                continue
            }
            let dayKey = DayKey.make(from: day, calendar: calendar)
            let times = fireTimes(
                on: day,
                count: settings.quotesPerDay,
                startHour: settings.startHour,
                endHour: settings.endHour,
                now: now,
                calendar: calendar,
                generator: &generator
            )
            guard !times.isEmpty else { continue }

            let chosen = distinctPassages(
                count: times.count,
                passages: passages,
                generator: &generator
            )
            for (index, fireDate) in times.enumerated() {
                guard planned.count < budget else { break }
                let passage = chosen[index]
                planned.append(
                    PlannedQuoteNotification(
                        identifier: identifierPrefix + dayKey + ".\(index)",
                        fireDate: fireDate,
                        passageID: passage.id,
                        dayKey: dayKey
                    )
                )
            }
        }

        return planned
    }

    private static func fireTimes(
        on day: Date,
        count: Int,
        startHour: Int,
        endHour: Int,
        now: Date,
        calendar: Calendar,
        generator: inout SeededGenerator
    ) -> [Date] {
        guard count > 0 else { return [] }
        guard let windowStart = calendar.date(bySettingHour: startHour, minute: 0, second: 0, of: day),
              let windowEnd = endDate(on: day, endHour: endHour, calendar: calendar) else {
            return []
        }

        let earliest = max(windowStart, now.addingTimeInterval(60))
        let latest = windowEnd.addingTimeInterval(-60)
        guard earliest < latest else { return [] }

        let span = latest.timeIntervalSince(earliest)
        var fitted = count
        while fitted > 1 && span + 0.5 < TimeInterval(fitted - 1) * minimumSpacing {
            fitted -= 1
        }
        if fitted == 1 && span < 0 {
            return []
        }

        let needed = TimeInterval(max(fitted - 1, 0)) * minimumSpacing
        let slack = max(0, span - needed)
        var remainingSlack = slack
        var cursor: TimeInterval = 0
        var dates: [Date] = []

        for index in 0..<fitted {
            let extra: TimeInterval
            if remainingSlack > 0 {
                extra = TimeInterval.random(in: 0...remainingSlack, using: &generator)
            } else {
                extra = 0
            }
            remainingSlack -= extra
            if index == 0 {
                cursor = extra
            } else {
                cursor += minimumSpacing + extra
            }
            let date = earliest.addingTimeInterval(cursor)
            if date < windowEnd && date > now {
                dates.append(date)
            }
        }

        return dates
    }

    private static func endDate(on day: Date, endHour: Int, calendar: Calendar) -> Date? {
        if endHour >= 24 {
            return calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: day))
        }
        return calendar.date(bySettingHour: endHour, minute: 0, second: 0, of: day)
    }

    private static func distinctPassages(
        count: Int,
        passages: [Passage],
        generator: inout SeededGenerator
    ) -> [Passage] {
        let shuffled = passages.shuffled(using: &generator)
        if shuffled.count >= count {
            return Array(shuffled.prefix(count))
        }
        var chosen: [Passage] = []
        while chosen.count < count {
            chosen.append(shuffled[chosen.count % shuffled.count])
        }
        return chosen
    }
}
