import XCTest
@testable import StoicCore

final class RandomQuoteNotificationPlannerTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    func testDisabledSettingsProduceNoNotifications() throws {
        let canon = try CanonLoader.loadFromModule()
        let planned = RandomQuoteNotificationPlanner.plan(
            settings: .default,
            passages: canon.passages,
            now: date(2026, 12, 26, hour: 7),
            calendar: calendar,
            seed: 11
        )
        XCTAssertTrue(planned.isEmpty)
    }

    func testExactCountPerDayInsideWakingWindow() throws {
        let canon = try CanonLoader.loadFromModule()
        let now = date(2026, 12, 26, hour: 7)
        for quotesPerDay in 1...3 {
            let settings = RandomQuoteNotificationSettings(
                enabled: true,
                quotesPerDay: quotesPerDay,
                startHour: 8,
                endHour: 21
            )
            let planned = RandomQuoteNotificationPlanner.plan(
                settings: settings,
                passages: canon.passages,
                now: now,
                calendar: calendar,
                seed: 2026
            )
            XCTAssertEqual(planned.count, quotesPerDay * 7, "quotesPerDay \(quotesPerDay)")
            XCTAssertLessThanOrEqual(planned.count, 60)

            let grouped = Dictionary(grouping: planned, by: \.dayKey)
            XCTAssertEqual(grouped.count, 7)
            for (dayKey, items) in grouped {
                XCTAssertEqual(items.count, quotesPerDay, dayKey)
                XCTAssertEqual(Set(items.map(\.passageID)).count, quotesPerDay, dayKey)
                let sorted = items.sorted { $0.fireDate < $1.fireDate }
                for item in sorted {
                    let hour = calendar.component(.hour, from: item.fireDate)
                    XCTAssertGreaterThanOrEqual(hour, 8, item.identifier)
                    XCTAssertLessThan(hour, 21, item.identifier)
                    XCTAssertTrue(item.identifier.hasPrefix(RandomQuoteNotificationPlanner.identifierPrefix))
                }
                for index in 1..<sorted.count {
                    let gap = sorted[index].fireDate.timeIntervalSince(sorted[index - 1].fireDate)
                    XCTAssertGreaterThanOrEqual(gap, 90 * 60, "\(dayKey) gap \(gap)")
                }
            }
        }
    }

    func testSameSeedIsDeterministic() throws {
        let canon = try CanonLoader.loadFromModule()
        let settings = RandomQuoteNotificationSettings(
            enabled: true,
            quotesPerDay: 2,
            startHour: 8,
            endHour: 21
        )
        let now = date(2026, 5, 1, hour: 7)
        let first = RandomQuoteNotificationPlanner.plan(
            settings: settings,
            passages: canon.passages,
            now: now,
            calendar: calendar,
            seed: 77
        )
        let second = RandomQuoteNotificationPlanner.plan(
            settings: settings,
            passages: canon.passages,
            now: now,
            calendar: calendar,
            seed: 77
        )
        XCTAssertEqual(first, second)
        XCTAssertEqual(first.count, 14)
    }

    func testPendingBudgetNeverExceedsSixty() throws {
        let canon = try CanonLoader.loadFromModule()
        let settings = RandomQuoteNotificationSettings(
            enabled: true,
            quotesPerDay: 3,
            startHour: 8,
            endHour: 21
        )
        let planned = RandomQuoteNotificationPlanner.plan(
            settings: settings,
            passages: canon.passages,
            now: date(2026, 12, 26, hour: 7),
            calendar: calendar,
            seed: 3,
            reservedPending: 14
        )
        XCTAssertEqual(planned.count, 21)
        XCTAssertLessThanOrEqual(planned.count + 14, 60)

        let squeezed = RandomQuoteNotificationPlanner.plan(
            settings: settings,
            passages: canon.passages,
            now: date(2026, 12, 26, hour: 7),
            calendar: calendar,
            seed: 3,
            reservedPending: 50
        )
        XCTAssertLessThanOrEqual(squeezed.count + 50, 60)
        XCTAssertLessThanOrEqual(squeezed.count, 10)
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }
}
