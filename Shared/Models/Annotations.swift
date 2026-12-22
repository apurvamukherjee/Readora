import Foundation

struct Highlight: Codable, Identifiable, Hashable, Sendable {
    enum Category: String, Codable, CaseIterable, Sendable {
        case important, idea, question, action, reference

        var label: String {
            switch self {
            case .important: "Important"
            case .idea: "Idea"
            case .question: "Question"
            case .action: "Action item"
            case .reference: "Reference"
            }
        }
    }

    enum Anchor: Codable, Hashable, Sendable {
        case pdf(page: Int, rects: [CGRect])
        case text(start: Int, end: Int)
    }

    var id = UUID()
    var category: Category
    var quote: String
    var note = ""
    var anchor: Anchor
    var created = Date.now
}

struct Bookmark: Codable, Identifiable, Hashable, Sendable {
    var id = UUID()
    var label: String
    var position: ReadingPosition
    var created = Date.now
}

struct Annotations: Codable, Hashable, Sendable {
    var version = LibraryFormat.version
    var highlights: [Highlight] = []
    var bookmarks: [Bookmark] = []
}
