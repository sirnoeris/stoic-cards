import Foundation

public enum StreakCalculator {
    /// Consecutive practice days ending today if practiced, otherwise ending yesterday.
    /// Missing a day simply starts again; the count is informational, never a penalty.
    public static func currentStreak(
        practicedDays: Set<String>,
        today: String,
        calendar: Calendar = .current
    ) -> Int {
        let anchor: String
        if practicedDays.contains(today) {
            anchor = today
        } else if let yesterday = DayKey.adding(days: -1, to: today, calendar: calendar),
                  practicedDays.contains(yesterday) {
            anchor = yesterday
        } else {
            return 0
        }

        var streak = 0
        var cursor = anchor
        while practicedDays.contains(cursor) {
            streak += 1
            guard let previous = DayKey.adding(days: -1, to: cursor, calendar: calendar) else {
                break
            }
            cursor = previous
        }
        return streak
    }

    public static func summary(streak: Int) -> String {
        switch streak {
        case 0:
            return "A quiet day is still a good day to begin."
        case 1:
            return "One day of practice. That is enough for today."
        default:
            return "\(streak) days of practice in a row."
        }
    }
}
