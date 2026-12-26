import Foundation

public enum AppGroupStore {
    public static let suiteName = "group.com.noeris.stoic"
    public static let resurfacingKey = "stoic.resurfacing.snapshot"
    public static let widgetModeKey = "stoic.widget.mode"

    public static var defaults: UserDefaults {
        UserDefaults(suiteName: suiteName) ?? .standard
    }

    public static func saveResurfacing(_ states: [SavedPassageState]) {
        let payload = states.map { state -> [String: Any] in
            var row: [String: Any] = [
                "passageID": state.passageID,
                "savedAt": state.savedAt.timeIntervalSince1970,
                "resurfaceStage": state.resurfaceStage
            ]
            if let next = state.nextResurfaceDay {
                row["nextResurfaceDay"] = next
            }
            return row
        }
        defaults.set(payload, forKey: resurfacingKey)
    }

    public static func loadResurfacing() -> [SavedPassageState] {
        guard let rows = defaults.array(forKey: resurfacingKey) as? [[String: Any]] else {
            return []
        }
        return rows.compactMap { row in
            guard let id = row["passageID"] as? String,
                  let savedAt = row["savedAt"] as? TimeInterval,
                  let stage = row["resurfaceStage"] as? Int else {
                return nil
            }
            return SavedPassageState(
                passageID: id,
                savedAt: Date(timeIntervalSince1970: savedAt),
                nextResurfaceDay: row["nextResurfaceDay"] as? String,
                resurfaceStage: stage
            )
        }
    }
}
