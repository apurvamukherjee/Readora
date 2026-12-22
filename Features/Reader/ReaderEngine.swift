import Foundation

struct ReaderSelection: Equatable {
    struct Part: Equatable {
        let quote: String
        let anchor: Highlight.Anchor
    }

    /// One part per PDF page touched; always one for text.
    let parts: [Part]
    var text: String { parts.map(\.quote).joined(separator: "\n") }
}

struct ContentsItem: Identifiable, Hashable {
    let id: Int
    let title: String
    let level: Int
    let position: ReadingPosition
}

@MainActor
protocol ReaderEngine: AnyObject, Observable {
    /// False until the saved place has been restored; saving before that would overwrite it.
    var hasStarted: Bool { get }
    var position: ReadingPosition { get }
    var positionLabel: String { get }
    var selection: ReaderSelection? { get }
    var tappedHighlight: UUID? { get set }
    var contents: [ContentsItem] { get }
    var source: AISource { get }

    func go(to position: ReadingPosition)
    func go(to highlight: Highlight)
    func step(_ direction: Int)
    func apply(_ settings: ReaderSettings)
    func show(_ highlights: [Highlight])
    func clearSelection()
}

/// Text that can be sent to an AI provider. Nothing is read until the user picks a range.
enum AISource: Sendable {
    case pdf(URL, pages: Int, current: Int)
    case sections([BookText.Section], current: Int)

    var labels: [String] {
        switch self {
        case .pdf(_, let pages, _): (1...max(pages, 1)).map { "Page \($0)" }
        case .sections(let sections, _): sections.map(\.title)
        }
    }

    /// Starts small on purpose: a whole book is only ever sent if the user widens the range.
    var defaultRange: ClosedRange<Int> {
        switch self {
        case .pdf(_, let pages, let current): return current...max(current, min(current + 9, pages - 1))
        case .sections(let sections, let current):
            let index = min(current, max(sections.count - 1, 0))
            return index...index
        }
    }

    @concurrent
    func text(in range: ClosedRange<Int>) async throws -> String {
        switch self {
        case .sections(let sections, _):
            return sections.enumerated().filter { range.contains($0.offset) }.map(\.element.text).joined(separator: "\n\n")
        case .pdf(let url, _, _):
            guard let document = PDFSource.open(url) else { throw LibraryError.unreadablePDF(url.lastPathComponent) }
            return try range.compactMap { index -> String? in
                try Task.checkCancellation()
                guard let text = document.page(at: index)?.string, !text.isEmpty else { return nil }
                return "[Page \(index + 1)]\n\(text)"
            }.joined(separator: "\n\n")
        }
    }
}
