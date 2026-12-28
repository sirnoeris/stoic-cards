import XCTest
@testable import StoicCore

final class WidgetTimelinePlannerTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    func testRotatingTimelineHasTwelveEntriesTwoHoursApart() throws {
        let canon = try CanonLoader.loadFromModule()
        let now = date(2026, 12, 26, hour: 9)
        let slots = WidgetTimelinePlanner.plan(
            mode: .rotating,
            now: now,
            passages: canon.passages,
            calendar: calendar,
            seed: 42
        )

        XCTAssertEqual(slots.count, 12)
        XCTAssertEqual(slots.first?.date, now)
        for index in 1..<slots.count {
            let gap = slots[index].date.timeIntervalSince(slots[index - 1].date)
            XCTAssertEqual(gap, 2 * 60 * 60, accuracy: 0.5)
            XCTAssertNotEqual(slots[index].passage.id, slots[index - 1].passage.id)
        }
        XCTAssertEqual(slots.last!.date.timeIntervalSince(now), 22 * 60 * 60, accuracy: 0.5)
    }

    func testRotatingTimelineHasNoConsecutiveDuplicatesAcrossSeeds() throws {
        let canon = try CanonLoader.loadFromModule()
        let now = date(2026, 3, 4, hour: 6)
        for seed: UInt64 in [1, 7, 99, 12345, 0xC0FFEE] {
            let slots = WidgetTimelinePlanner.plan(
                mode: .rotating,
                now: now,
                passages: canon.passages,
                calendar: calendar,
                seed: seed
            )
            XCTAssertEqual(slots.count, 12)
            for index in 1..<slots.count {
                XCTAssertNotEqual(
                    slots[index].passage.id,
                    slots[index - 1].passage.id,
                    "seed \(seed) slot \(index)"
                )
            }
        }
    }

    func testDailyModeKeepsDeterministicDailyPassage() throws {
        let canon = try CanonLoader.loadFromModule()
        let morning = date(2026, 12, 26, hour: 7)
        let evening = date(2026, 12, 26, hour: 22)
        let first = WidgetTimelinePlanner.plan(
            mode: .daily,
            now: morning,
            passages: canon.passages,
            calendar: calendar
        )
        let second = WidgetTimelinePlanner.plan(
            mode: .daily,
            now: evening,
            passages: canon.passages,
            calendar: calendar
        )
        let expected = DailySelector.selection(
            on: morning,
            passages: canon.passages,
            saved: [],
            calendar: calendar
        )
        XCTAssertEqual(first.count, 1)
        XCTAssertEqual(first.first?.passage.id, expected?.passage.id)
        XCTAssertEqual(second.first?.passage.id, expected?.passage.id)
    }

    func testDefaultWidgetModeIsRotating() {
        let defaults = UserDefaults(suiteName: "stoic.tests.widgetmode.\(UUID().uuidString)")!
        defaults.removePersistentDomain(forName: defaults.description)
        XCTAssertEqual(WidgetTimelinePlanner.mode(from: defaults), .rotating)
        WidgetTimelinePlanner.save(mode: .daily, to: defaults)
        XCTAssertEqual(WidgetTimelinePlanner.mode(from: defaults), .daily)
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }
}
