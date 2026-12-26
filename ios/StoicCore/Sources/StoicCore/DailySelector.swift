import Foundation

public enum DailySelector {
    /// Fixed civil epoch so rotation is stable across launches and devices in the same calendar.
    public static let epochComponents = DateComponents(year: 2024, month: 1, day: 1)

    public static func orderedPassages(_ passages: [Passage]) -> [Passage] {
        passages.sorted { $0.id < $1.id }
    }

    public static func dayIndex(for date: Date, calendar: Calendar = .current) -> Int {
        let start = calendar.startOfDay(for: date)
        guard let epoch = calendar.date(from: epochComponents) else { return 0 }
        let epochStart = calendar.startOfDay(for: epoch)
        return calendar.dateComponents([.day], from: epochStart, to: start).day ?? 0
    }

    public static func rotationPassage(
        on date: Date,
        passages: [Passage],
        calendar: Calendar = .current
    ) -> Passage? {
        let ordered = orderedPassages(passages)
        guard !ordered.isEmpty else { return nil }
        let index = dayIndex(for: date, calendar: calendar)
        let wrapped = ((index % ordered.count) + ordered.count) % ordered.count
        return ordered[wrapped]
    }

    public static func selection(
        on date: Date,
        passages: [Passage],
        saved: [SavedPassageState],
        calendar: Calendar = .current
    ) -> DailySelection? {
        guard let rotation = rotationPassage(on: date, passages: passages, calendar: calendar) else {
            return nil
        }
        let dayKey = DayKey.make(from: date, calendar: calendar)
        if let resurfaced = SpacedReturn.duePassage(
            on: dayKey,
            saved: saved,
            passages: passages
        ) {
            return DailySelection(passage: resurfaced, isResurfaced: true, dayKey: dayKey)
        }
        return DailySelection(passage: rotation, isResurfaced: false, dayKey: dayKey)
    }
}
