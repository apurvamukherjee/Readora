import Foundation
import Observation

@MainActor @Observable
final class LibraryStore {
    private(set) var books: [UUID: BookManifest] = [:]
    private(set) var documents: [DocumentLocation: TextDocument] = [:]
    private(set) var annotations: [UUID: Annotations] = [:]
    private(set) var progress: [UUID: ReadingProgress] = [:]
    private(set) var conflicts: [SyncConflict] = []
    private(set) var problems: [LibraryProblem] = []
    private(set) var pendingDownloads = 0
    private(set) var hasLoaded = false
    private(set) var lastScan: Date?
    var message: String?

    @ObservationIgnored let disk: LibraryDisk
    @ObservationIgnored private var changeCount = 0
    @ObservationIgnored private var scanTask: Task<Void, Never>?
    @ObservationIgnored private var isWatching = false
    @ObservationIgnored private let changes: AsyncStream<Void>

    init(root: URL, device: String) {
        let (stream, continuation) = AsyncStream.makeStream(of: Void.self, bufferingPolicy: .bufferingNewest(1))
        changes = stream
        disk = LibraryDisk(root: root, device: device) { continuation.yield() }
    }

    // MARK: Sync

    func watch() async {
        for await _ in changes {
            do { try await Task.sleep(for: .seconds(1)) } catch { return }
            await rescan()
        }
    }

    // iOS can deadlock file coordination if a presenter stays registered while the app is suspended.
    func setWatching(_ on: Bool) {
        guard on != isWatching else { return }
        isWatching = on
        if on { NSFileCoordinator.addFilePresenter(disk.presenter) } else { NSFileCoordinator.removeFilePresenter(disk.presenter) }
    }

    func rescan() async {
        if let scanTask { return await scanTask.value }
        let task = Task {
            do {
                var snapshot: LibrarySnapshot
                var before: Int
                repeat {
                    before = changeCount
                    snapshot = try await disk.scan()
                } while before != changeCount
                apply(snapshot)
            } catch {
                message = error.localizedDescription
            }
        }
        scanTask = task
        await task.value
        scanTask = nil
    }

    private func apply(_ snapshot: LibrarySnapshot) {
        books = snapshot.books
        documents = snapshot.documents
        annotations = snapshot.annotations
        progress = snapshot.progress
        conflicts = snapshot.conflicts
        problems = snapshot.problems
        pendingDownloads = snapshot.pendingDownloads
        hasLoaded = true
        lastScan = .now
    }

    /// Runs a write and reports failure to the user. Returns nil when it failed.
    @discardableResult
    private func attempt<Value: Sendable>(_ work: () async throws -> Value) async -> Value? {
        changeCount += 1
        do {
            return try await work()
        } catch {
            message = error.localizedDescription
            return nil
        }
    }

    // MARK: Books

    var sortedBooks: [BookManifest] {
        books.values.sorted { lastActivity($0) > lastActivity($1) }
    }

    func lastActivity(_ book: BookManifest) -> Date { max(progress[book.id]?.updated ?? book.added, book.added) }

    var currentlyReading: BookManifest? {
        sortedBooks.first { $0.kind != .authored && $0.status == .reading && progress[$0.id] != nil }
    }

    var collections: [String] {
        Set(books.values.flatMap(\.collections)).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    func importFiles(_ urls: [URL]) async {
        var failures: [String] = []
        for url in urls {
            changeCount += 1
            do {
                let book = try await disk.importFile(url, existing: Array(books.values))
                books[book.id] = book
            } catch {
                failures.append(error.localizedDescription)
            }
        }
        if !failures.isEmpty { message = failures.joined(separator: "\n") }
    }

    func createBook(title: String) async -> UUID? {
        guard let book = await attempt({ try await disk.createBook(title: title) }) else { return nil }
        books[book.id] = book
        await addChapter(to: book.id)
        return book.id
    }

    func updateBook(_ id: UUID, _ change: @escaping @Sendable (inout BookManifest) -> Void) async {
        if let book = await attempt({ try await disk.updateBook(id, change) }) { books[id] = book }
    }

    func deleteBook(_ id: UUID) async {
        guard await attempt({ try await disk.deleteBook(id) }) != nil else { return }
        books[id] = nil
        annotations[id] = nil
        progress[id] = nil
        documents = documents.filter { if case .chapter(id, _) = $0.key { false } else { true } }
    }

    func replaceCollection(_ name: String, with new: String?) async {
        for book in books.values where book.collections.contains(name) {
            await updateBook(book.id) { book in
                book.collections.removeAll { $0 == name || $0 == new }
                if let new { book.collections.append(new) }
            }
        }
    }

    func saveProgress(_ book: UUID, _ position: ReadingPosition) async {
        guard books[book] != nil, progress[book]?.position != position else { return }
        if let saved = await attempt({ try await disk.saveProgress(book, position) }) { progress[book] = saved }
    }

    func updateAnnotations(_ book: UUID, _ change: @escaping @Sendable (inout Annotations) -> Void) async {
        if let saved = await attempt({ try await disk.updateAnnotations(book, change) }) { annotations[book] = saved }
    }

    // MARK: Chapters

    /// Manifest order first, then any chapter the manifest doesn't list yet, so a sync race never hides one.
    func chapters(of book: UUID) -> [(id: UUID, document: TextDocument)] {
        let order = books[book]?.chapterOrder ?? []
        let ordered = order.compactMap { id in documents[.chapter(book: book, id: id)].map { (id: id, document: $0) } }
        let extra = documents.compactMap { location, document -> (id: UUID, document: TextDocument)? in
            guard case .chapter(book, let id) = location, !order.contains(id) else { return nil }
            return (id: id, document: document)
        }
        return ordered + extra.sorted { $0.document.created < $1.document.created }
    }

    @discardableResult
    func addChapter(to book: UUID) async -> UUID? {
        let id = UUID()
        let document = TextDocument(id: id, title: "Chapter \(chapters(of: book).count + 1)")
        guard await create(document, at: .chapter(book: book, id: id)) else { return nil }
        await updateBook(book) { $0.chapterOrder.append(id) }
        return id
    }

    func moveChapters(of book: UUID, from source: IndexSet, to destination: Int) async {
        var ids = chapters(of: book).map(\.id)
        let moved = source.map { ids[$0] }
        let target = destination - source.count { $0 < destination }
        for index in source.reversed() { ids.remove(at: index) }
        ids.insert(contentsOf: moved, at: target)
        let order = ids
        await updateBook(book) { $0.chapterOrder = order }
    }

    // MARK: Documents

    var notes: [(location: DocumentLocation, document: TextDocument)] {
        documents.compactMap { location, document in
            if case .note = location { (location: location, document: document) } else { nil }
        }
        .sorted { ($0.document.isPinned ? 1 : 0, $0.document.modified) > ($1.document.isPinned ? 1 : 0, $1.document.modified) }
    }

    @discardableResult
    func createNote(title: String = "", body: String = "") async -> DocumentLocation? {
        let id = UUID()
        let location = DocumentLocation.note(id)
        return await create(TextDocument(id: id, title: title, body: body), at: location) ? location : nil
    }

    private func create(_ document: TextDocument, at location: DocumentLocation) async -> Bool {
        guard await attempt({ try await disk.createDocument(document, at: location) }) != nil else { return false }
        documents[location] = document
        return true
    }

    /// Throws instead of using `message`, so an editor can keep the text and show its own unsaved state.
    func save(title: String, body: String, base: String, at location: DocumentLocation) async throws -> SaveResult {
        changeCount += 1
        let result = try await disk.save(title: title, body: body, base: base, at: location)
        documents[location] = result.document
        if result.keptOtherVersion { await rescan() }
        return result
    }

    func updateDocument(_ location: DocumentLocation, _ change: @escaping @Sendable (inout TextDocument) -> Void) async {
        if let document = await attempt({ try await disk.updateDocument(location, change) }) { documents[location] = document }
    }

    func deleteDocument(_ location: DocumentLocation) async {
        guard await attempt({ try await disk.deleteDocument(location) }) != nil else { return }
        documents[location] = nil
        if case .chapter(let book, let id) = location { await updateBook(book) { $0.chapterOrder.removeAll { $0 == id } } }
    }

    // MARK: Maintenance

    func resolve(_ conflict: SyncConflict, _ choice: SyncConflict.Choice) async {
        await attempt { try await disk.resolve(conflict, choice) }
        await rescan()
    }

    func makeBackup() async -> URL? { await attempt { try await disk.makeBackup() } }

    func restore(from folder: URL) async {
        guard let result = await attempt({ try await disk.restore(from: folder) }) else { return }
        await rescan()
        message = "Restored \(result.added) files. \(result.skipped) were already in your library and weren’t changed."
    }

    // MARK: Search

    struct SearchResults {
        var books: [BookManifest] = []
        var documents: [(location: DocumentLocation, document: TextDocument)] = []
        var highlights: [(book: BookManifest, highlight: Highlight)] = []
        var isEmpty: Bool { books.isEmpty && documents.isEmpty && highlights.isEmpty }
    }

    func search(_ query: String) -> SearchResults {
        let query = query.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return SearchResults() }
        func matches(_ fields: [String]) -> Bool { fields.contains { $0.localizedStandardContains(query) } }
        return SearchResults(
            books: sortedBooks.filter { matches([$0.title, $0.author] + $0.tags + $0.collections) },
            documents: documents
                .filter { matches([$0.value.title, $0.value.body] + $0.value.tags) }
                .map { (location: $0.key, document: $0.value) }
                .sorted { $0.document.modified > $1.document.modified },
            highlights: allHighlights.filter { matches([$0.highlight.quote, $0.highlight.note]) }
        )
    }

    var allHighlights: [(book: BookManifest, highlight: Highlight)] {
        annotations.flatMap { id, annotations in
            books[id].map { book in annotations.highlights.map { (book: book, highlight: $0) } } ?? []
        }
        .sorted { $0.highlight.created > $1.highlight.created }
    }
}
