import Foundation

struct JournalDay: Hashable, Comparable, Sendable {
    let name: String

    init?(name: String) {
        guard name.wholeMatch(of: /\d{4}-\d{2}-\d{2}/) != nil, Style.parsed(name) != nil else { return nil }
        self.name = name
    }

    init(_ date: Date, timeZone: TimeZone = .current) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        name = String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    var year: String { String(name.prefix(4)) }
    var date: Date { Style.parsed(name) ?? .now }

    static func < (lhs: Self, rhs: Self) -> Bool { lhs.name < rhs.name }

    private enum Style {
        // Gregorian on purpose: file names must match across devices whatever calendar the user sees.
        static func parsed(_ name: String) -> Date? {
            let parts = name.split(separator: "-").compactMap { Int($0) }
            guard parts.count == 3 else { return nil }
            let components = DateComponents(
                calendar: Calendar(identifier: .gregorian), year: parts[0], month: parts[1], day: parts[2], hour: 12
            )
            return components.isValidDate ? components.date : nil
        }
    }
}

enum DocumentLocation: Hashable, Sendable {
    case note(UUID)
    case journal(JournalDay)
    case chapter(book: UUID, id: UUID)

    var path: String {
        switch self {
        case .note(let id): "Notes/\(id.uuidString).md"
        case .journal(let day): "Journal/\(day.year)/\(day.name).md"
        case .chapter(let book, let id): "Books/\(book.uuidString)/chapters/\(id.uuidString).md"
        }
    }
}

struct TextDocument: Hashable, Sendable {
    var id = UUID()
    var title = ""
    var tags: [String] = []
    var isPinned = false
    var created = Date.now
    var modified = Date.now
    var body = ""
    var unrecognised: [String] = []

    var displayTitle: String {
        if !title.isEmpty { return title }
        let line = body.split(whereSeparator: \.isNewline).first { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        return line.map { String($0.trimmingPrefix(/[#>\-*\s]+/).prefix(80)) } ?? "Untitled"
    }

    var wordCount: Int { Self.wordCount(body) }

    static func wordCount(_ text: String) -> Int {
        var count = 0
        text.enumerateSubstrings(in: text.startIndex..., options: [.byWords, .substringNotRequired]) { _, _, _, _ in count += 1 }
        return count
    }
}

extension TextDocument {
    func serialized() throws -> Data {
        let header = [
            "version: \(LibraryFormat.version)",
            "id: \(id.uuidString)",
            "title: \(try Self.json(title))",
            "tags: \(try Self.json(tags))",
            "pinned: \(isPinned)",
            "created: \(created.formatted(.iso8601))",
            "modified: \(modified.formatted(.iso8601))"
        ] + unrecognised
        return Data("---\n\(header.joined(separator: "\n"))\n---\n\(body)".utf8)
    }

    init(serialized data: Data) throws {
        guard let decoded = String(data: data, encoding: .utf8) else { throw CocoaError(.fileReadInapplicableStringEncoding) }
        let text = decoded.replacing("\r\n", with: "\n")
        guard text.hasPrefix("---\n"), let close = text.range(of: "\n---\n", range: text.index(text.startIndex, offsetBy: 3)..<text.endIndex) else {
            self.init(body: text)
            return
        }
        self.init(body: String(text[close.upperBound...]))
        for line in text[..<close.lowerBound].split(separator: "\n").dropFirst() {
            let parts = line.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            if try parts.count != 2 || !apply(key: parts[0], value: parts[1]) { unrecognised.append(String(line)) }
        }
    }

    private mutating func apply(key: String, value: String) throws -> Bool {
        switch key {
        case "version":
            guard let version = Int(value) else { return false }
            guard version <= LibraryFormat.version else { throw LibraryError.newerFormat }
        case "id":
            guard let parsed = UUID(uuidString: value) else { return false }
            id = parsed
        case "title":
            title = Self.parse(String.self, value) ?? value
        case "tags":
            guard let parsed = Self.parse([String].self, value) else { return false }
            tags = parsed
        case "pinned":
            isPinned = value == "true"
        case "created":
            guard let parsed = Self.date(value) else { return false }
            created = parsed
        case "modified":
            guard let parsed = Self.date(value) else { return false }
            modified = parsed
        default:
            return false
        }
        return true
    }

    private static func json(_ value: some Encodable) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .withoutEscapingSlashes
        return String(decoding: try encoder.encode(value), as: UTF8.self)
    }

    private static func parse<Value: Decodable>(_ type: Value.Type, _ text: String) -> Value? {
        try? JSONDecoder().decode(type, from: Data(text.utf8))
    }

    private static func date(_ text: String) -> Date? {
        try? Date(text, strategy: .iso8601)
    }
}
