import Foundation

public enum DayKey {
    public static func make(from date: Date, calendar: Calendar = .current) -> String {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        let year = comps.year ?? 0
        let month = comps.month ?? 0
        let day = comps.day ?? 0
        return String(format: "%04d-%02d-%02d", year, month, day)
    }

    public static func date(from key: String, calendar: Calendar = .current) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        var comps = DateComponents()
        comps.year = parts[0]
        comps.month = parts[1]
        comps.day = parts[2]
        return calendar.date(from: comps)
    }

    public static func adding(days: Int, to key: String, calendar: Calendar = .current) -> String? {
        guard let date = date(from: key, calendar: calendar),
              let next = calendar.date(byAdding: .day, value: days, to: date) else {
            return nil
        }
        return make(from: next, calendar: calendar)
    }

    public static func daysBetween(_ start: String, _ end: String, calendar: Calendar = .current) -> Int? {
        guard let startDate = date(from: start, calendar: calendar),
              let endDate = date(from: end, calendar: calendar) else {
            return nil
        }
        return calendar.dateComponents([.day], from: startDate, to: endDate).day
    }
}
