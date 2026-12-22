import Foundation

enum BookText {
    static func load(_ url: URL) throws -> String {
        let data = try CoordinatedFiles.read(url)
        if let text = String(data: data, encoding: .utf8) { return text.replacing("\r\n", with: "\n") }
        var converted: NSString?
        let encoding = NSString.stringEncoding(for: data, encodingOptions: nil, convertedString: &converted, usedLossyConversion: nil)
        guard encoding != 0, let converted else { throw LibraryError.unreadableText(url.lastPathComponent) }
        return (converted as String).replacing("\r\n", with: "\n")
    }

    struct Section: Hashable, Sendable {
        var title: String
        var text: String
    }

    /// Splits on level 1 and 2 headings, ignoring `#` lines inside code fences.
    static func sections(markdown: String) -> [Section] {
        var sections: [Section] = []
        var current = Section(title: "Beginning", text: "")
        var fence: Substring?
        for line in markdown.split(separator: "\n", omittingEmptySubsequences: false) {
            if let marker = line.trimmingPrefix(/\s{0,3}/).prefixMatch(of: /```|~~~/)?.output {
                if fence == nil { fence = marker } else if fence == marker { fence = nil }
            }
            if fence == nil, let heading = line.wholeMatch(of: /#{1,2}\s+(.+?)\s*#*/) {
                if !current.text.allSatisfy(\.isWhitespace) { sections.append(current) }
                current = Section(title: String(heading.1), text: "")
            }
            current.text += line + "\n"
        }
        if !current.text.allSatisfy(\.isWhitespace) { sections.append(current) }
        return sections
    }

    static func sections(plain text: String) -> [Section] {
        var parts: [String] = []
        for paragraph in text.components(separatedBy: "\n\n") {
            if let last = parts.last, last.count < 8_000 { parts[parts.count - 1] += "\n\n" + paragraph } else { parts.append(paragraph) }
        }
        return parts.enumerated().map { Section(title: "Part \($0.offset + 1)", text: $0.element) }
    }
}
