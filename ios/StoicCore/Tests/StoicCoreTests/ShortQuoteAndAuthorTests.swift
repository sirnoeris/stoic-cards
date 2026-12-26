import XCTest
@testable import StoicCore

final class ShortQuoteAndAuthorTests: XCTestCase {
    func testCanonHasFiftySixPassages() throws {
        let canon = try CanonLoader.loadFromModule()
        XCTAssertEqual(canon.passages.count, 56)
    }

    func testEveryPassageHasValidShortQuote() throws {
        let canon = try CanonLoader.loadFromModule()
        XCTAssertEqual(canon.passages.count, 56)
        for passage in canon.passages {
            XCTAssertFalse(passage.shortQuote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, passage.id)
            XCTAssertLessThanOrEqual(passage.shortQuote.count, 65, "\(passage.id): \(passage.shortQuote)")
            XCTAssertTrue(ShortQuote.isValid(passage.shortQuote), passage.id)
            let ending = passage.shortQuote.last
            XCTAssertTrue(ending == "." || ending == "!" || ending == "?", passage.id)
            XCTAssertFalse(passage.shortQuote.contains("..."), passage.id)
            XCTAssertFalse(passage.shortQuote.contains("…"), passage.id)
        }
    }

    func testShortAuthorNameMapping() throws {
        let canon = try CanonLoader.loadFromModule()
        for passage in canon.passages {
            switch passage.author {
            case "Marcus Aurelius":
                XCTAssertEqual(passage.shortAuthorName, "Marcus", passage.id)
            case "Seneca":
                XCTAssertEqual(passage.shortAuthorName, "Seneca", passage.id)
            case "Epictetus":
                XCTAssertEqual(passage.shortAuthorName, "Epictetus", passage.id)
            default:
                XCTFail("Unexpected author \(passage.author)")
            }
        }

        XCTAssertEqual(Set(canon.passages.map(\.shortAuthorName)), ["Marcus", "Seneca", "Epictetus"])
    }
}
