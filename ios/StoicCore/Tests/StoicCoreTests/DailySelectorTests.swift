import XCTest
@testable import StoicCore

final class DailySelectorTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    func testSameDayAlwaysReturnsSamePassage() throws {
        let canon = try CanonLoader.loadFromModule()
        let morning = date(2026, 12, 26, hour: 7)
        let evening = date(2026, 12, 26, hour: 22)
        let first = DailySelector.selection(on: morning, passages: canon.passages, saved: [], calendar: calendar)
        let second = DailySelector.selection(on: evening, passages: canon.passages, saved: [], calendar: calendar)
        XCTAssertEqual(first?.passage.id, second?.passage.id)
        XCTAssertEqual(first?.isResurfaced, false)
    }

    func testRotationCoversCanonWithoutRepeatingUntilExhausted() throws {
        let canon = try CanonLoader.loadFromModule()
        let count = canon.passages.count
        var seen: [String] = []
        let start = date(2026, 1, 1, hour: 9)
        for offset in 0..<count {
            let day = calendar.date(byAdding: .day, value: offset, to: start)!
            let passage = DailySelector.rotationPassage(on: day, passages: canon.passages, calendar: calendar)
            XCTAssertNotNil(passage)
            seen.append(passage!.id)
        }
        XCTAssertEqual(Set(seen).count, count)
        let next = calendar.date(byAdding: .day, value: count, to: start)!
        let wrapped = DailySelector.rotationPassage(on: next, passages: canon.passages, calendar: calendar)
        XCTAssertEqual(wrapped?.id, seen.first)
    }

    func testDeterministicSelectionAcrossAYear() throws {
        let canon = try CanonLoader.loadFromModule()
        let start = date(2026, 1, 1, hour: 8)
        var ids: [String] = []
        for offset in 0..<365 {
            let day = calendar.date(byAdding: .day, value: offset, to: start)!
            let selection = DailySelector.selection(on: day, passages: canon.passages, saved: [], calendar: calendar)
            XCTAssertNotNil(selection)
            ids.append(selection!.passage.id)
        }
        XCTAssertEqual(ids.count, 365)
        XCTAssertEqual(Set(ids).count, canon.passages.count)
        // Recompute and confirm identity.
        for offset in 0..<365 {
            let day = calendar.date(byAdding: .day, value: offset, to: start)!
            let again = DailySelector.selection(on: day, passages: canon.passages, saved: [], calendar: calendar)
            XCTAssertEqual(again?.passage.id, ids[offset])
        }
    }

    func testSavedPassageResurfacesOnDueDay() throws {
        let canon = try CanonLoader.loadFromModule()
        let savedID = canon.passages[0].id
        let saved = SavedPassageState(
            passageID: savedID,
            savedAt: date(2026, 3, 1, hour: 8),
            nextResurfaceDay: "2026-03-04",
            resurfaceStage: 0
        )
        let due = DailySelector.selection(
            on: date(2026, 3, 4, hour: 10),
            passages: canon.passages,
            saved: [saved],
            calendar: calendar
        )
        XCTAssertEqual(due?.passage.id, savedID)
        XCTAssertEqual(due?.isResurfaced, true)

        let notDue = DailySelector.selection(
            on: date(2026, 3, 3, hour: 10),
            passages: canon.passages,
            saved: [saved],
            calendar: calendar
        )
        XCTAssertEqual(notDue?.isResurfaced, false)
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }
}
