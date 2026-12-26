import Foundation

public enum SpacedReturn {
    /// Gentle resurfacing intervals, in days, after a passage is saved.
    public static let intervals = [3, 7, 16, 35]

    public static func initialNextDay(savedOn dayKey: String, calendar: Calendar = .current) -> String? {
        DayKey.adding(days: intervals[0], to: dayKey, calendar: calendar)
    }

    public static func advance(
        from stage: Int,
        shownOn dayKey: String,
        calendar: Calendar = .current
    ) -> (stage: Int, nextDay: String?) {
        let nextStage = stage + 1
        guard nextStage < intervals.count else {
            return (nextStage, nil)
        }
        let nextDay = DayKey.adding(days: intervals[nextStage], to: dayKey, calendar: calendar)
        return (nextStage, nextDay)
    }

    public static func duePassage(
        on dayKey: String,
        saved: [SavedPassageState],
        passages: [Passage]
    ) -> Passage? {
        let due = saved
            .filter { state in
                guard let next = state.nextResurfaceDay else { return false }
                return next <= dayKey
            }
            .sorted { lhs, rhs in
                let left = lhs.nextResurfaceDay ?? ""
                let right = rhs.nextResurfaceDay ?? ""
                if left != right { return left < right }
                return lhs.passageID < rhs.passageID
            }
        guard let first = due.first else { return nil }
        return passages.first { $0.id == first.passageID }
    }
}
