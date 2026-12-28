import Foundation

public enum WidgetMode: String, CaseIterable, Identifiable, Sendable {
    case rotating
    case daily

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .rotating:
            return "Rotating (every 2h)"
        case .daily:
            return "Daily"
        }
    }
}

public struct WidgetTimelineSlot: Equatable, Sendable {
    public let date: Date
    public let passage: Passage
    public let isResurfaced: Bool

    public init(date: Date, passage: Passage, isResurfaced: Bool) {
        self.date = date
        self.passage = passage
        self.isResurfaced = isResurfaced
    }
}

public enum WidgetTimelinePlanner {
    public static let rotatingEntryCount = 12
    public static let rotatingInterval: TimeInterval = 2 * 60 * 60

    public static func mode(from defaults: UserDefaults = AppGroupStore.defaults) -> WidgetMode {
        guard let raw = defaults.string(forKey: AppGroupStore.widgetModeKey),
              let mode = WidgetMode(rawValue: raw) else {
            return .rotating
        }
        return mode
    }

    public static func save(mode: WidgetMode, to defaults: UserDefaults = AppGroupStore.defaults) {
        defaults.set(mode.rawValue, forKey: AppGroupStore.widgetModeKey)
    }

    public static func plan(
        mode: WidgetMode,
        now: Date,
        passages: [Passage],
        saved: [SavedPassageState] = [],
        calendar: Calendar = .current,
        seed: UInt64? = nil
    ) -> [WidgetTimelineSlot] {
        guard !passages.isEmpty else { return [] }
        switch mode {
        case .daily:
            return dailyPlan(now: now, passages: passages, saved: saved, calendar: calendar)
        case .rotating:
            return rotatingPlan(now: now, passages: passages, calendar: calendar, seed: seed)
        }
    }

    public static func shuffledPassages(
        _ passages: [Passage],
        seed: UInt64
    ) -> [Passage] {
        var generator = SeededGenerator(seed: seed)
        return passages.shuffled(using: &generator)
    }

    private static func dailyPlan(
        now: Date,
        passages: [Passage],
        saved: [SavedPassageState],
        calendar: Calendar
    ) -> [WidgetTimelineSlot] {
        guard let selection = DailySelector.selection(
            on: now,
            passages: passages,
            saved: saved,
            calendar: calendar
        ) else {
            return []
        }
        return [
            WidgetTimelineSlot(
                date: now,
                passage: selection.passage,
                isResurfaced: selection.isResurfaced
            )
        ]
    }

    private static func rotatingPlan(
        now: Date,
        passages: [Passage],
        calendar: Calendar,
        seed: UInt64?
    ) -> [WidgetTimelineSlot] {
        let dayKey = DayKey.make(from: now, calendar: calendar)
        let resolvedSeed = seed ?? SeededGenerator.seed(from: "stoic.widget.rotating.\(dayKey)")
        let order = rotationOrder(passages: passages, seed: resolvedSeed)
        guard !order.isEmpty else { return [] }

        return (0..<rotatingEntryCount).map { index in
            let date = now.addingTimeInterval(TimeInterval(index) * rotatingInterval)
            return WidgetTimelineSlot(
                date: date,
                passage: order[index % order.count],
                isResurfaced: false
            )
        }
    }

    /// Shuffle, then walk the list so neighbouring slots never share a passage.
    private static func rotationOrder(passages: [Passage], seed: UInt64) -> [Passage] {
        let shuffled = shuffledPassages(passages, seed: seed)
        guard shuffled.count > 1 else { return shuffled }

        var ordered: [Passage] = []
        ordered.reserveCapacity(max(rotatingEntryCount, shuffled.count))
        var cursor = 0
        while ordered.count < rotatingEntryCount {
            let candidate = shuffled[cursor % shuffled.count]
            if ordered.last?.id == candidate.id {
                cursor += 1
                continue
            }
            ordered.append(candidate)
            cursor += 1
        }
        return ordered
    }
}
