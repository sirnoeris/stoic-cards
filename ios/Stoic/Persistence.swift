import Foundation
import SwiftData

@Model
final class SavedPassage {
    @Attribute(.unique) var passageID: String
    var savedAt: Date
    var nextResurfaceDay: String?
    var resurfaceStage: Int

    init(passageID: String, savedAt: Date, nextResurfaceDay: String?, resurfaceStage: Int = 0) {
        self.passageID = passageID
        self.savedAt = savedAt
        self.nextResurfaceDay = nextResurfaceDay
        self.resurfaceStage = resurfaceStage
    }
}

@Model
final class PracticeRecord {
    @Attribute(.unique) var dayKey: String
    var passageID: String
    var completed: Bool
    var reflection: String
    var updatedAt: Date

    init(dayKey: String, passageID: String, completed: Bool, reflection: String, updatedAt: Date = Date()) {
        self.dayKey = dayKey
        self.passageID = passageID
        self.completed = completed
        self.reflection = reflection
        self.updatedAt = updatedAt
    }
}

enum Persistence {
    static func container(inMemory: Bool) throws -> ModelContainer {
        let schema = Schema([SavedPassage.self, PracticeRecord.self])
        let configuration = ModelConfiguration(
            "StoicStore",
            schema: schema,
            isStoredInMemoryOnly: inMemory
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }
}
