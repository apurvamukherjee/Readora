import SwiftUI
import WebKit

struct ReaderView: View {
    let bookID: UUID
    let highlight: Highlight?

    @Environment(LibraryStore.self) private var store
    @Environment(ReaderPreferences.self) private var preferences
    @State private var engine: (any ReaderEngine)?
    @State private var failure: String?

    var body: some View {
        ZStack {
            Color(hex: preferences.settings.theme.background).ignoresSafeArea()
            if let engine {
                ReaderContent(bookID: bookID, engine: engine)
            } else if let failure {
                ContentUnavailableView("Can’t open this book", systemImage: "exclamationmark.triangle", description: Text(failure))
            } else {
                ProgressView("Opening…").controlSize(.large)
            }
        }
        .navigationTitle(store.books[bookID]?.title ?? "")
        .inlineTitle()
        .task { await open() }
    }

    private func open() async {
        guard self.engine == nil, let book = store.books[bookID] else { return }
        let engine: any ReaderEngine
        do {
            if book.kind == .authored {
                let chapters = store.chapters(of: bookID).map(\.document)
                let markdown = BookExporter.markdown(title: book.title, author: book.author, chapters: chapters)
                let sections = chapters.map { BookText.Section(title: $0.displayTitle, text: $0.body) }
                engine = WebEngine(html: MarkdownRenderer.html(markdown), sections: sections)
            } else if let url = store.disk.originalURL(book) {
                try await Self.download(url)
                engine = book.kind == .pdf
                    ? try PDFEngine(url: url)
                    : try await Self.webEngine(url, kind: book.kind)
            } else {
                return
            }
        } catch is CancellationError {
            return
        } catch {
            failure = error.localizedDescription
            return
        }
        if let highlight {
            engine.go(to: highlight)
        } else if let position = store.progress[bookID]?.position {
            engine.go(to: position)
        }
        self.engine = engine
        if book.status == .unread { await store.updateBook(bookID) { $0.status = .reading } }
        if store.progress[bookID] == nil { await store.saveProgress(bookID, ReadingPosition(page: book.kind == .pdf ? 0 : nil, fraction: 0)) }
    }

    @concurrent
    private static func download(_ url: URL) async throws {
        // Reading through a coordinator waits for iCloud to bring the file back.
        var error: NSError?
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &error) { _ in }
        if let error { throw error }
    }

    @concurrent
    private static func webEngine(_ url: URL, kind: BookManifest.Kind) async throws -> WebEngine {
        let text = try BookText.load(url)
        let isMarkdown = kind == .markdown
        let html = isMarkdown ? MarkdownRenderer.html(text) : MarkdownRenderer.html(plain: text)
        let sections = isMarkdown ? BookText.sections(markdown: text) : BookText.sections(plain: text)
        return await WebEngine(html: html, sections: sections)
    }
}

private struct ReaderContent: View {
    let bookID: UUID
    let engine: any ReaderEngine

    @Environment(LibraryStore.self) private var store
    @Environment(ReaderPreferences.self) private var preferences
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Namespace private var glass
    @AppStorage("ai.enabled") private var isAIEnabled = true
    @State private var panel: ReaderPanel.Tab = .contents
    @State private var isShowingPanel = false
    @State private var isShowingAppearance = false
    @State private var isFinding = false
    @State private var editing: Highlight?
    @State private var aiSelection: AIAssistant.Subject?

    private var annotations: Annotations { store.annotations[bookID] ?? Annotations() }
    private var currentBookmark: Bookmark? {
        annotations.bookmarks.first { mark in
            if let page = mark.position.page { return page == engine.position.page }
            return abs(mark.position.fraction - engine.position.fraction) < 0.005
        }
    }

    var body: some View {
        page
            .ignoresSafeArea()
            .overlay(alignment: .bottom) { controls }
            .toolbar { toolbar }
            .clearToolbar()
            .tint(preferences.settings.theme.isDark ? Theme.accent : Theme.accentOnLight)
            .inspector(isPresented: $isShowingPanel) {
                ReaderPanel(bookID: bookID, engine: engine, tab: $panel) { editing = $0 }
                    .inspectorColumnWidth(min: 260, ideal: 300, max: 400)
                    .presentationDetents([.medium, .large])
            }
            .sheet(item: $editing) { HighlightEditor(bookID: bookID, highlight: $0) }
            .sheet(item: $aiSelection) { AIAssistant(bookID: bookID, subject: $0).environment(\.colorScheme, .dark).tint(Theme.accent) }
            .background {
                Group {
                    Button("Zoom In") { zoom(1) }.keyboardShortcut("+")
                    Button("Zoom Out") { zoom(-1) }.keyboardShortcut("-")
                }
                .opacity(0)
                .accessibilityHidden(true)
            }
            .onAppear { engine.apply(preferences.settings); engine.show(annotations.highlights) }
            .onChange(of: preferences.settings) { engine.apply(preferences.settings) }
            .onChange(of: annotations.highlights) { engine.show(annotations.highlights) }
            .onChange(of: engine.tappedHighlight) { _, id in
                guard let id else { return }
                editing = annotations.highlights.first { $0.id == id }
                engine.tappedHighlight = nil
            }
            .task(id: engine.position) {
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
                saveProgress()
            }
            .onChange(of: scenePhase) { _, phase in if phase != .active { saveProgress() } }
            .onDisappear(perform: saveProgress)
    }

    private func zoom(_ direction: Int) {
        if let engine = engine as? PDFEngine {
            engine.zoom(direction)
        } else {
            preferences.settings.size = min(max(preferences.settings.size + Double(direction), 13), 32)
        }
    }

    private func saveProgress() {
        guard engine.hasStarted else { return }
        let position = engine.position
        Task { await store.saveProgress(bookID, position) }
    }

    @ViewBuilder private var page: some View {
        if let engine = engine as? PDFEngine {
            PDFPane(engine: engine)
        } else if let engine = engine as? WebEngine {
            WebView(engine.page)
                .webViewContentBackground(.hidden)
                .findNavigator(isPresented: $isFinding)
                .task { await engine.load() }
        }
    }

    // MARK: Glass

    /// One floating surface that turns from page controls into highlight tools while text is selected.
    private var controls: some View {
        GlassEffectContainer(spacing: 12) {
            if let selection = engine.selection {
                selectionBar(selection)
                    .glassEffect(.regular.interactive(), in: .capsule)
                    .glassEffectID("bar", in: glass)
            } else {
                HStack(spacing: 2) {
                    barButton("Previous page", "chevron.left") { engine.step(-1) }
                        .keyboardShortcut(.leftArrow, modifiers: .command)
                    Text(engine.positionLabel)
                        .font(.callout.weight(.medium).monospacedDigit())
                        .contentTransition(.numericText())
                        .frame(minWidth: 84)
                        .accessibilityLabel("Position: \(engine.positionLabel)")
                    barButton("Next page", "chevron.right") { engine.step(1) }
                        .keyboardShortcut(.rightArrow, modifiers: .command)
                }
                .padding(4)
                .glassEffect(.regular.interactive(), in: .capsule)
                .glassEffectID("bar", in: glass)
            }
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.35), value: engine.selection == nil)
        .padding(.bottom, 20)
    }

    private func selectionBar(_ selection: ReaderSelection) -> some View {
        HStack(spacing: 0) {
            ForEach(Highlight.Category.allCases, id: \.self) { category in
                Button { highlight(selection, category) } label: {
                    Circle().fill(Theme.color(category)).frame(width: 22, height: 22)
                        .frame(width: 40, height: 44).contentShape(.rect)
                }
                .help(category.label)
                .accessibilityLabel("Highlight as \(category.label)")
            }
            Divider().frame(height: 22).padding(.horizontal, 6)
            barButton("Add note", "square.and.pencil") { highlight(selection, .idea, thenEdit: true) }
            barButton("Copy", "doc.on.doc") {
                Pasteboard.copy(selection.text)
                engine.clearSelection()
            }
            if isAIEnabled {
                barButton("Explain with AI", "sparkles") { aiSelection = .passage(selection.text) }
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 8)
    }

    private func barButton(_ label: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.body.weight(.medium)).frame(width: 44, height: 44).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(label)
    }

    private func highlight(_ selection: ReaderSelection, _ category: Highlight.Category, thenEdit: Bool = false) {
        let new = selection.parts.map { Highlight(category: category, quote: $0.quote, anchor: $0.anchor) }
        engine.clearSelection()
        Task {
            await store.updateAnnotations(bookID) { $0.highlights += new }
            if thenEdit { editing = new.first }
        }
    }

    private func toggleBookmark() {
        let mark = Bookmark(label: engine.positionLabel, position: engine.position)
        let existing = currentBookmark?.id
        Task {
            await store.updateAnnotations(bookID) { annotations in
                if let existing { annotations.bookmarks.removeAll { $0.id == existing } } else { annotations.bookmarks.append(mark) }
            }
        }
    }

    // MARK: Toolbar

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button("Bookmark", systemImage: currentBookmark == nil ? "bookmark" : "bookmark.fill", action: toggleBookmark)
                .keyboardShortcut("d", modifiers: .command)
            Button("Find", systemImage: "magnifyingglass") {
                if engine is PDFEngine { show(.search) } else { isFinding.toggle() }
            }
            .keyboardShortcut("f", modifiers: .command)
            Button("Appearance", systemImage: "textformat.size") { isShowingAppearance.toggle() }
                .popover(isPresented: $isShowingAppearance) {
                    AppearancePanel(isPDF: engine is PDFEngine).presentationDetents([.medium])
                }
        }
        ToolbarSpacer(.fixed, placement: .primaryAction)
        ToolbarItemGroup(placement: .primaryAction) {
            if isAIEnabled {
                Button("Summarize", systemImage: "sparkles") { aiSelection = .book(engine.source) }
            }
            Button("Contents and highlights", systemImage: "sidebar.trailing") { isShowingPanel.toggle() }
                .keyboardShortcut("i", modifiers: [.command, .option])
        }
    }

    private func show(_ tab: ReaderPanel.Tab) {
        panel = tab
        isShowingPanel = true
    }
}
