import XCTest
@testable import StoicCore

final class StreakAndSpacedReturnTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    func testStreakCountsConsecutiveDays() {
        let days: Set<String> = ["2026-04-01", "2026-04-02", "2026-04-03"]
        XCTAssertEqual(StreakCalculator.currentStreak(practicedDays: days, today: "2026-04-03", calendar: calendar), 3)
    }

    func testStreakHoldsThroughTodayUntilPractice() {
        let days: Set<String> = ["2026-04-01", "2026-04-02"]
        XCTAssertEqual(StreakCalculator.currentStreak(practicedDays: days, today: "2026-04-03", calendar: calendar), 2)
    }

    func testMissedDayResetsWithoutPenaltyLanguage() {
        let days: Set<String> = ["2026-04-01"]
        XCTAssertEqual(StreakCalculator.currentStreak(practicedDays: days, today: "2026-04-03", calendar: calendar), 0)
        XCTAssertEqual(StreakCalculator.summary(streak: 0), "A quiet day is still a good day to begin.")
        XCTAssertFalse(StreakCalculator.summary(streak: 0).localizedCaseInsensitiveContains("lost"))
        XCTAssertFalse(StreakCalculator.summary(streak: 4).localizedCaseInsensitiveContains("don't break"))
    }

    func testSpacedReturnSchedulesAndAdvances() {
        let first = SpacedReturn.initialNextDay(savedOn: "2026-05-01", calendar: calendar)
        XCTAssertEqual(first, "2026-05-04")
        let advanced = SpacedReturn.advance(from: 0, shownOn: "2026-05-04", calendar: calendar)
        XCTAssertEqual(advanced.stage, 1)
        XCTAssertEqual(advanced.nextDay, "2026-05-11")
        let last = SpacedReturn.advance(from: 3, shownOn: "2026-06-01", calendar: calendar)
        XCTAssertEqual(last.stage, 4)
        XCTAssertNil(last.nextDay)
    }

    func testDuePassagePrefersEarliestThenID() throws {
        let canon = try CanonLoader.loadFromModule()
        let a = canon.passages[0]
        let b = canon.passages[1]
        let saved = [
            SavedPassageState(passageID: b.id, savedAt: Date(), nextResurfaceDay: "2026-05-02", resurfaceStage: 0),
            SavedPassageState(passageID: a.id, savedAt: Date(), nextResurfaceDay: "2026-05-01", resurfaceStage: 0)
        ]
        let due = SpacedReturn.duePassage(on: "2026-05-03", saved: saved, passages: canon.passages)
        XCTAssertEqual(due?.id, a.id)
    }
}
