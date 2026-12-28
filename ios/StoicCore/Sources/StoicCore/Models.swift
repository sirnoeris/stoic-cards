import Foundation

public struct Canon: Codable, Equatable, Sendable {
    public let version: Int
    public let title: String
    public let translators: [String: String]
    public let passages: [Passage]
}

public struct Passage: Codable, Equatable, Identifiable, Hashable, Sendable {
    public let id: String
    public let author: String
    public let quote: String
    public let shortQuote: String
    public let work: String
    public let section: String
    public let translator: String
    public let themes: [String]
    public let meaning: String
    public let scenario: String
    public let practice: String

    public var citationLine: String {
        Citation.line(work: work, section: section)
    }

    public var translatorLine: String {
        "\(translator) translation"
    }

    public var source: String {
        citationLine
    }

    public var text: String {
        quote
    }

    public var shortAuthorName: String {
        switch author {
        case "Marcus Aurelius":
            return "Marcus"
        case "Seneca":
            return "Seneca"
        case "Epictetus":
            return "Epictetus"
        default:
            return author
        }
    }

    public var shareText: String {
        "“\(quote)”\n— \(author), \(citationLine)\n(\(translatorLine))"
    }
}

public enum AuthorFilter: String, CaseIterable, Identifiable, Sendable {
    case all = "All"
    case marcus = "Marcus"
    case epictetus = "Epictetus"
    case seneca = "Seneca"
    case saved = "Saved"

    public var id: String { rawValue }

    public func matches(_ passage: Passage) -> Bool {
        switch self {
        case .all, .saved:
            return true
        case .marcus:
            return passage.author == "Marcus Aurelius"
        case .epictetus:
            return passage.author == "Epictetus"
        case .seneca:
            return passage.author == "Seneca"
        }
    }
}

public struct SavedPassageState: Equatable, Sendable {
    public var passageID: String
    public var savedAt: Date
    public var nextResurfaceDay: String?
    public var resurfaceStage: Int

    public init(passageID: String, savedAt: Date, nextResurfaceDay: String?, resurfaceStage: Int) {
        self.passageID = passageID
        self.savedAt = savedAt
        self.nextResurfaceDay = nextResurfaceDay
        self.resurfaceStage = resurfaceStage
    }
}

public struct DailySelection: Equatable, Sendable {
    public let passage: Passage
    public let isResurfaced: Bool
    public let dayKey: String

    public init(passage: Passage, isResurfaced: Bool, dayKey: String) {
        self.passage = passage
        self.isResurfaced = isResurfaced
        self.dayKey = dayKey
    }
}

public enum StoicCoreError: Error, Equatable {
    case canonMissing
    case canonInvalid
    case emptyCanon
}
