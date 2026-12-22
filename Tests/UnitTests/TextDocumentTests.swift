import XCTest

final class TextDocumentTests: XCTestCase {
    func testRoundTripKeepsEverything() throws {
        var document = TextDocument(title: "A: \"quoted\" title", tags: ["one", "two, three"], isPinned: true, body: "Hi\n---\nnot front matter\n")
        document.created = Date(timeIntervalSince1970: 1_000)
        document.modified = Date(timeIntervalSince1970: 2_000)
        document.unrecognised = ["mood: calm"]
        XCTAssertEqual(try TextDocument(serialized: document.serialized()), document)
    }

    func testPlainMarkdownWithoutFrontMatterIsAllBody() throws {
        XCTAssertEqual(try TextDocument(serialized: Data("# Hello\ntext".utf8)).body, "# Hello\ntext")
    }

    func testWindowsLineEndings() throws {
        let document = try TextDocument(serialized: Data("---\r\ntitle: Plain title\r\n---\r\nBody".utf8))
        XCTAssertEqual(document.title, "Plain title")
        XCTAssertEqual(document.body, "Body")
    }

    func testNewerFormatIsRefused() {
        XCTAssertThrowsError(try TextDocument(serialized: Data("---\nversion: 99\n---\nBody".utf8))) {
            XCTAssertEqual($0 as? LibraryError, .newerFormat)
        }
    }

    func testJournalDay() {
        XCTAssertNil(JournalDay(name: "2026-02-30"))
        XCTAssertNil(JournalDay(name: "notes"))
        XCTAssertEqual(JournalDay(name: "2026-12-22")?.year, "2026")
        let lateEvening = Date(timeIntervalSince1970: 1_798_741_800) // 2026-12-31 18:30 UTC
        XCTAssertEqual(JournalDay(lateEvening, timeZone: .gmt).name, "2026-12-31")
        XCTAssertEqual(JournalDay(lateEvening, timeZone: TimeZone(secondsFromGMT: 6 * 3600) ?? .gmt).name, "2027-01-01")
    }
}
