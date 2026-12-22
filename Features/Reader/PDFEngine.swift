import PDFKit
import SwiftUI

@MainActor @Observable
final class PDFEngine: NSObject, ReaderEngine {
    private(set) var position = ReadingPosition(page: 0, fraction: 0)
    private(set) var selection: ReaderSelection?
    var tappedHighlight: UUID?
    private(set) var contents: [ContentsItem] = []
    private(set) var results: [PDFSelection] = []

    @ObservationIgnored let view = LayoutReportingPDFView()
    /// PDFView forgets jumps made before its first layout, so they wait here.
    @ObservationIgnored private var pendingJump: (() -> Void)?
    @ObservationIgnored private var isReady = false
    @ObservationIgnored private(set) var hasStarted = false
    @ObservationIgnored private let document: ThemedDocument
    @ObservationIgnored private let url: URL
    @ObservationIgnored private var highlights: [Highlight] = []
    @ObservationIgnored private var observers: [any NSObjectProtocol] = []

    init(url: URL) throws {
        guard let document = ThemedDocument(url: url), document.pageCount > 0, !document.isLocked else {
            throw LibraryError.unreadablePDF(url.lastPathComponent)
        }
        self.document = document
        self.url = url
        super.init()
        document.delegate = document
        view.document = document
        view.autoScales = true
        view.displaysPageBreaks = true
        contents = outline()
        observe(.PDFViewPageChanged) { $0.pageChanged() }
        observe(.PDFViewSelectionChanged) { $0.selectionChanged() }
        addTapRecognizer()
        view.onFirstLayout = { [weak self] in self?.becomeReady() }
    }

    private func becomeReady() {
        isReady = true
        pendingJump?()
        pendingJump = nil
        pageChanged()
        hasStarted = true
    }

    private func jump(_ work: @escaping () -> Void) {
        if isReady { work() } else { pendingJump = work }
    }

    isolated deinit { observers.forEach(NotificationCenter.default.removeObserver) }

    private func observe(_ name: Notification.Name, _ action: @escaping @MainActor (PDFEngine) -> Void) {
        observers.append(NotificationCenter.default.addObserver(forName: name, object: view, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { if let self { action(self) } }
        })
    }

    var positionLabel: String { "\((position.page ?? 0) + 1) of \(document.pageCount)" }
    var source: AISource { .pdf(url, pages: document.pageCount, current: position.page ?? 0) }

    private func pageChanged() {
        guard isReady, let page = view.currentPage else { return }
        let index = document.index(for: page)
        guard index != NSNotFound else { return }
        position = ReadingPosition(page: index, fraction: Double(index + 1) / Double(document.pageCount))
    }

    private func selectionChanged() {
        guard let current = view.currentSelection, let text = current.string, !text.allSatisfy(\.isWhitespace) else {
            selection = nil
            return
        }
        selection = ReaderSelection(parts: current.pages.compactMap { page in
            let lines = current.selectionsByLine().filter { $0.pages.contains(page) }
            let rects = lines.map { $0.bounds(for: page) }.filter { !$0.isEmpty }
            guard !rects.isEmpty else { return nil }
            let quote = lines.compactMap(\.string).joined(separator: " ")
            return .init(quote: quote, anchor: .pdf(page: document.index(for: page), rects: rects))
        })
    }

    private func outline() -> [ContentsItem] {
        var items: [ContentsItem] = []
        func add(_ outline: PDFOutline, level: Int) {
            for index in 0..<outline.numberOfChildren where items.count < 2_000 {
                guard let child = outline.child(at: index) else { continue }
                if let title = child.label, let page = child.destination?.page {
                    let number = document.index(for: page)
                    let place = ReadingPosition(page: number, fraction: Double(number + 1) / Double(document.pageCount))
                    items.append(ContentsItem(id: items.count, title: title, level: level, position: place))
                }
                if level < 6 { add(child, level: level + 1) }
            }
        }
        if let root = document.outlineRoot { add(root, level: 1) }
        return items
    }

    func go(to position: ReadingPosition) {
        guard let page = document.page(at: min(max(position.page ?? 0, 0), document.pageCount - 1)) else { return }
        jump { [view] in view.go(to: page) }
    }

    func go(to highlight: Highlight) {
        guard case .pdf(let index, let rects) = highlight.anchor, let page = document.page(at: index), let first = rects.first else { return }
        jump { [view] in view.go(to: first.insetBy(dx: 0, dy: -120), on: page) }
    }

    func step(_ direction: Int) { go(to: ReadingPosition(page: (position.page ?? 0) + direction, fraction: 0)) }

    func zoom(_ direction: Int) { if direction > 0 { view.zoomIn(nil) } else { view.zoomOut(nil) } }

    func apply(_ settings: ReaderSettings) {
        #if os(macOS)
        let mode: PDFDisplayMode = switch (settings.singlePage, settings.twoPages) {
        case (true, true): .twoUp
        case (true, false): .singlePage
        case (false, true): .twoUpContinuous
        case (false, false): .singlePageContinuous
        }
        setMode(mode)
        view.backgroundColor = NSColor(Color(hex: settings.theme.background))
        #else
        setMode(settings.singlePage ? .singlePage : .singlePageContinuous)
        view.backgroundColor = UIColor(Color(hex: settings.theme.background))
        #endif
        document.style.withLock { $0.theme = settings.theme }
        redraw()
    }

    // Setting the mode scrolls back to the start even when it hasn't changed.
    private func setMode(_ mode: PDFDisplayMode) {
        guard view.displayMode != mode else { return }
        let page = isReady ? view.currentPage : nil
        view.displayMode = mode
        if let page { view.go(to: page) }
    }

    func show(_ highlights: [Highlight]) {
        self.highlights = highlights
        var marks: [Int: [PageStyle.Mark]] = [:]
        for highlight in highlights {
            guard case .pdf(let page, let rects) = highlight.anchor else { continue }
            let color = Theme.color(highlight.category).opacity(0.45).resolve(in: EnvironmentValues()).cgColor
            marks[page, default: []] += rects.map { .init(rect: $0, color: color) }
        }
        document.style.withLock { [marks] in $0.marks = marks }
        redraw()
    }

    private func redraw() {
        for page in view.visiblePages { view.annotationsChanged(on: page) }
        view.layoutDocumentView()
    }

    func clearSelection() {
        view.clearSelection()
        selection = nil
    }

    func search(_ text: String) {
        results = text.count < 2 ? [] : Array(document.findString(text, withOptions: [.caseInsensitive, .diacriticInsensitive]).prefix(500))
    }

    func show(result: PDFSelection) {
        view.go(to: result)
        view.setCurrentSelection(result, animate: true)
    }

    private func tapped(at point: CGPoint) {
        guard let page = view.page(for: point, nearest: false) else { return }
        let spot = view.convert(point, to: page), index = document.index(for: page)
        tappedHighlight = highlights.last { highlight in
            guard case .pdf(index, let rects) = highlight.anchor else { return false }
            return rects.contains { $0.insetBy(dx: -2, dy: -2).contains(spot) }
        }?.id
    }

    #if os(macOS)
    private func addTapRecognizer() {
        let recognizer = NSClickGestureRecognizer(target: self, action: #selector(clicked))
        recognizer.delaysPrimaryMouseButtonEvents = false
        view.addGestureRecognizer(recognizer)
    }

    @objc private func clicked(_ recognizer: NSClickGestureRecognizer) { tapped(at: recognizer.location(in: view)) }
    #else
    private func addTapRecognizer() {
        let recognizer = UITapGestureRecognizer(target: self, action: #selector(clicked))
        recognizer.cancelsTouchesInView = false
        view.addGestureRecognizer(recognizer)
    }

    @objc private func clicked(_ recognizer: UITapGestureRecognizer) { tapped(at: recognizer.location(in: view)) }
    #endif
}

final class LayoutReportingPDFView: PDFView {
    var onFirstLayout: (() -> Void)?

    private func reportLayout() {
        guard window != nil, !bounds.isEmpty, let report = onFirstLayout else { return }
        onFirstLayout = nil
        // Next turn of the run loop: PDFView finishes its own scrolling set-up after layout returns.
        Task { report() }
    }

    #if os(macOS)
    // layout() isn't always called here, so watch for a window and a size directly.
    override func viewDidMoveToWindow() { super.viewDidMoveToWindow(); reportLayout() }
    override func setFrameSize(_ size: NSSize) { super.setFrameSize(size); reportLayout() }
    #else
    override func layoutSubviews() { super.layoutSubviews(); reportLayout() }
    #endif
}

#if os(macOS)
struct PDFPane: NSViewRepresentable {
    let engine: PDFEngine
    func makeNSView(context: Context) -> PDFView { engine.view }
    func updateNSView(_ view: PDFView, context: Context) {}
}
#else
struct PDFPane: UIViewRepresentable {
    let engine: PDFEngine
    func makeUIView(context: Context) -> PDFView { engine.view }
    func updateUIView(_ view: PDFView, context: Context) {}
}
#endif
