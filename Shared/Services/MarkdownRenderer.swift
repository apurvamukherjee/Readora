import Foundation
import Markdown

// swift-markdown 0.9.0's own HTMLFormatter doesn't escape text, so "a < b" would break the page.
struct MarkdownRenderer: MarkupVisitor {
    static func html(_ markdown: String) -> String {
        var renderer = MarkdownRenderer()
        return renderer.visit(Document(parsing: markdown, options: .disableSmartOpts))
    }

    static func html(plain text: String) -> String {
        text.components(separatedBy: "\n\n").map { "<p class=\"plain\">\(escape($0))</p>" }.joined(separator: "\n")
    }

    static func escape(_ text: String) -> String {
        text.replacing("&", with: "&amp;").replacing("<", with: "&lt;").replacing(">", with: "&gt;").replacing("\"", with: "&quot;")
    }

    private var alignments: [Table.ColumnAlignment?] = []

    mutating func defaultVisit(_ markup: any Markup) -> String {
        markup.children.map { visit($0) }.joined()
    }

    private mutating func wrap(_ tag: String, _ markup: any Markup) -> String {
        "<\(tag)>\(defaultVisit(markup))</\(tag)>"
    }

    mutating func visitHeading(_ heading: Heading) -> String { wrap("h\(heading.level)", heading) + "\n" }
    mutating func visitParagraph(_ paragraph: Paragraph) -> String { wrap("p", paragraph) + "\n" }
    mutating func visitBlockQuote(_ blockQuote: BlockQuote) -> String { wrap("blockquote", blockQuote) + "\n" }
    mutating func visitUnorderedList(_ list: UnorderedList) -> String { wrap("ul", list) + "\n" }
    mutating func visitEmphasis(_ emphasis: Emphasis) -> String { wrap("em", emphasis) }
    mutating func visitStrong(_ strong: Strong) -> String { wrap("strong", strong) }
    mutating func visitStrikethrough(_ strikethrough: Strikethrough) -> String { wrap("del", strikethrough) }
    mutating func visitThematicBreak(_ thematicBreak: ThematicBreak) -> String { "<hr>\n" }
    mutating func visitLineBreak(_ lineBreak: LineBreak) -> String { "<br>" }
    mutating func visitSoftBreak(_ softBreak: SoftBreak) -> String { "\n" }
    mutating func visitText(_ text: Text) -> String { Self.escape(text.string) }
    mutating func visitInlineCode(_ code: InlineCode) -> String { "<code>\(Self.escape(code.code))</code>" }
    mutating func visitCodeBlock(_ block: CodeBlock) -> String { "<pre><code>\(Self.escape(block.code))</code></pre>\n" }

    // Raw HTML is shown as text: books come from anywhere, and tags like <meta> or <form> shouldn't act.
    mutating func visitInlineHTML(_ html: InlineHTML) -> String {
        html.rawHTML.wholeMatch(of: /<br\s*\/?>/) != nil ? "<br>" : Self.escape(html.rawHTML)
    }

    mutating func visitHTMLBlock(_ html: HTMLBlock) -> String {
        if html.rawHTML.wholeMatch(of: /\s*<!--[\s\S]*-->\s*/) != nil { return "" }
        return "<pre><code>\(Self.escape(html.rawHTML))</code></pre>\n"
    }

    mutating func visitOrderedList(_ list: OrderedList) -> String {
        "<ol start=\"\(list.startIndex)\">\(defaultVisit(list))</ol>\n"
    }

    mutating func visitListItem(_ item: ListItem) -> String {
        guard let checkbox = item.checkbox else { return wrap("li", item) + "\n" }
        return "<li class=\"task\"><input type=\"checkbox\" disabled\(checkbox == .checked ? " checked" : "")>\(defaultVisit(item))</li>\n"
    }

    mutating func visitLink(_ link: Link) -> String {
        guard let href = Self.allowed(link.destination, schemes: ["http", "https", "mailto"]) else { return defaultVisit(link) }
        return "<a href=\"\(href)\">\(defaultVisit(link))</a>"
    }

    mutating func visitImage(_ image: Image) -> String {
        guard let source = Self.allowed(image.source, schemes: ["https", "data"]) else {
            return "<span class=\"missing\">\(Self.escape(image.plainText.isEmpty ? "Image" : image.plainText))</span>"
        }
        return "<img src=\"\(source)\" alt=\"\(Self.escape(image.plainText))\">"
    }

    private static func allowed(_ destination: String?, schemes: Set<String>) -> String? {
        guard let destination, let scheme = URL(string: destination)?.scheme?.lowercased(), schemes.contains(scheme) else { return nil }
        return escape(destination)
    }

    mutating func visitTable(_ table: Table) -> String {
        alignments = table.columnAlignments
        return "<div class=\"table\"><table>\(defaultVisit(table))</table></div>\n"
    }

    mutating func visitTableHead(_ head: Table.Head) -> String { "<thead><tr>\(cells(head, tag: "th"))</tr></thead>" }
    mutating func visitTableBody(_ body: Table.Body) -> String { wrap("tbody", body) }
    mutating func visitTableRow(_ row: Table.Row) -> String { "<tr>\(cells(row, tag: "td"))</tr>" }

    private mutating func cells(_ row: any Markup, tag: String) -> String {
        row.children.enumerated().map { index, cell in
            let alignment = switch index < alignments.count ? alignments[index] : nil {
            case .center: " class=\"center\""
            case .right: " class=\"right\""
            default: ""
            }
            return "<\(tag)\(alignment)>\(defaultVisit(cell))</\(tag)>"
        }.joined()
    }
}
