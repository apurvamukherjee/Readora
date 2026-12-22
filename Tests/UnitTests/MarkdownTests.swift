import PDFKit
import XCTest

final class MarkdownTests: XCTestCase {
    func testTextIsEscaped() {
        XCTAssertTrue(MarkdownRenderer.html("if a < b & c").contains("a &lt; b &amp; c"))
        XCTAssertTrue(MarkdownRenderer.html("`<b>`").contains("<code>&lt;b&gt;</code>"))
    }

    func testRawHTMLAndUnsafeLinksDoNotAct() {
        let html = MarkdownRenderer.html("<script>alert(1)</script>\n\n[x](javascript:alert(1)) <img src=x onerror=y>\n\n![a](file:///etc/passwd)")
        XCTAssertFalse(html.contains("<script"))
        XCTAssertFalse(html.contains("href"))
        XCTAssertFalse(html.contains("<img"))
    }

    func testAttributesCannotBeBrokenOutOf() {
        XCTAssertFalse(MarkdownRenderer.html("[x](<https://a.com/\"onclick=\"y>)").contains("\"onclick"))
    }

    func testSupportedBlocks() {
        let html = MarkdownRenderer.html("# T\n\n- [x] done\n\n| a | b |\n|--:|---|\n| 1 | 2 |\n\n~~old~~ **new**\n\n> q\n\n3. three")
        let expected = [
            "<h1>T</h1>", "checked", "<th class=\"right\">a</th>", "<td>2</td>",
            "<del>old</del>", "<strong>new</strong>", "<blockquote>", "start=\"3\""
        ]
        for part in expected {
            XCTAssertTrue(html.contains(part), part)
        }
    }

    func testSectionsIgnoreHeadingsInsideCode() {
        let sections = BookText.sections(markdown: "intro\n# One\na\n```\n# not a heading\n```\n## Two\nb")
        XCTAssertEqual(sections.map(\.title), ["Beginning", "One", "Two"])
    }

    @MainActor
    func testPDFExportPaginatesWithoutLosingText() async throws {
        let body = (1...200).map { "Paragraph number \($0) has a few words in it." }.joined(separator: "\n\n")
        let markdown = BookExporter.markdown(title: "My Book", author: "Me", chapters: [TextDocument(title: "First", body: body)])
        let data = try await PDFExporter.export(markdown: markdown)
        let pdf = try XCTUnwrap(PDFDocument(data: data))
        XCTAssertGreaterThan(pdf.pageCount, 3)
        XCTAssertEqual(pdf.page(at: 0)?.bounds(for: .mediaBox).size, CGSize(width: 595, height: 842))
        let text = pdf.string ?? ""
        for number in 1...200 { XCTAssertTrue(text.contains("Paragraph number \(number) has"), "\(number)") }
    }

    func testExportFileNameIsSafe() {
        XCTAssertEqual(BookExporter.fileName("a/b: c?"), "a-b- c-")
        XCTAssertEqual(BookExporter.fileName(".."), "Untitled")
    }
}
