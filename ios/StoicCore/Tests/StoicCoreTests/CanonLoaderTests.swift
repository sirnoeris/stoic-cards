import XCTest
@testable import StoicCore

final class CanonLoaderTests: XCTestCase {
    func testCanonLoadsAtLeastFiftyPassages() throws {
        let canon = try CanonLoader.loadFromModule()
        XCTAssertGreaterThanOrEqual(canon.passages.count, 50)
        XCTAssertLessThanOrEqual(canon.passages.count, 60)
    }

    func testEveryPassageHasRequiredFields() throws {
        let canon = try CanonLoader.loadFromModule()
        for passage in canon.passages {
            XCTAssertFalse(passage.author.isEmpty, passage.id)
            XCTAssertFalse(passage.work.isEmpty, passage.id)
            XCTAssertFalse(passage.section.isEmpty, passage.id)
            XCTAssertFalse(passage.translator.isEmpty, passage.id)
            XCTAssertFalse(passage.practice.isEmpty, passage.id)
            XCTAssertFalse(passage.quote.isEmpty, passage.id)
            XCTAssertFalse(passage.shortQuote.isEmpty, passage.id)
            XCTAssertLessThanOrEqual(passage.shortQuote.count, 65, passage.id)
            XCTAssertTrue(ShortQuote.isValid(passage.shortQuote), passage.id)
            XCTAssertFalse(passage.meaning.isEmpty, passage.id)
            XCTAssertFalse(passage.scenario.isEmpty, passage.id)
            XCTAssertTrue((2...3).contains(passage.themes.count), passage.id)
            XCTAssertTrue(Citation.isValid(passage: passage), passage.id)
            XCTAssertFalse(passage.section.localizedCaseInsensitiveContains(passage.work), passage.id)
        }
    }

    func testNoDuplicateIDsQuotesOrCitations() throws {
        let canon = try CanonLoader.loadFromModule()
        let ids = canon.passages.map(\.id)
        let quotes = canon.passages.map(\.quote)
        let citations = canon.passages.map { "\($0.author)|\($0.work)|\($0.section)" }
        XCTAssertEqual(ids.count, Set(ids).count)
        XCTAssertEqual(quotes.count, Set(quotes).count)
        XCTAssertEqual(citations.count, Set(citations).count)
    }

    func testOnlyApprovedAuthorsWorksAndTranslators() throws {
        let canon = try CanonLoader.loadFromModule()
        let authors = Set(canon.passages.map(\.author))
        XCTAssertEqual(authors, ["Marcus Aurelius", "Epictetus", "Seneca"])
        for passage in canon.passages {
            switch passage.author {
            case "Marcus Aurelius":
                XCTAssertEqual(passage.work, "Meditations")
                XCTAssertEqual(passage.translator, "George Long")
            case "Epictetus":
                XCTAssertTrue(["Enchiridion", "Discourses"].contains(passage.work))
                XCTAssertEqual(passage.translator, "W. A. Oldfather")
            case "Seneca":
                XCTAssertEqual(passage.work, "Letters")
                XCTAssertEqual(passage.translator, "Richard M. Gummere")
            default:
                XCTFail("Unexpected author \(passage.author)")
            }
        }
    }

    func testCitationDoesNotDuplicateWorkName() {
        XCTAssertEqual(Citation.line(work: "Meditations", section: "5.16"), "Meditations 5.16")
        XCTAssertEqual(Citation.line(work: "Meditations", section: "Meditations 5.16"), "Meditations 5.16")
        XCTAssertEqual(Citation.line(work: "Enchiridion", section: "1"), "Enchiridion 1")
        XCTAssertEqual(Citation.line(work: "Letters", section: "13.4"), "Letters 13.4")
    }
}
