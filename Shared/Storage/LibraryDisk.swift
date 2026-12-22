import CryptoKit
import Foundation
import PDFKit

struct LibraryProblem: Identifiable, Hashable, Sendable {
    let path: String
    let message: String
    var id: String { path }
}

struct LibrarySnapshot: Sendable {
    var books: [UUID: BookManifest] = [:]
    var documents: [DocumentLocation: TextDocument] = [:]
    var annotations: [UUID: Annotations] = [:]
    var progress: [UUID: ReadingProgress] = [:]
    var conflicts: [SyncConflict] = []
    var problems: [LibraryProblem] = []
    var pendingDownloads = 0
}

struct SaveResult: Sendable {
    let document: TextDocument
    let keptOtherVersion: Bool
}

/// All library file access. An actor so scans and writes never interleave.
actor LibraryDisk {
    nonisolated let root: URL
    nonisolated let presenter: LibraryPresenter
    private let device: String

    init(root: URL, device: String, onChange: @escaping @Sendable () -> Void = {}) {
        self.root = root
        self.device = device
        presenter = LibraryPresenter(root: root, onChange: onChange)
    }

    nonisolated func originalURL(_ book: BookManifest) -> URL? {
        book.kind.fileName.map { folder(book.id).appending(path: $0) }
    }

    private nonisolated func folder(_ book: UUID) -> URL {
        root.appending(path: "Books/\(book.uuidString)", directoryHint: .isDirectory)
    }

    private nonisolated func manifestURL(_ book: UUID) -> URL { folder(book).appending(path: "manifest.json") }
    private nonisolated func annotationsURL(_ book: UUID) -> URL { root.appending(path: "Highlights/\(book.uuidString).json") }
    private nonisolated func url(_ location: DocumentLocation) -> URL { root.appending(path: location.path) }

    // Without this, writing after the folder was moved would quietly start a second library at the old path.
    private func requireRoot() throws {
        guard FileManager.default.fileExists(atPath: root.path) else { throw LibraryError.folderUnavailable }
    }

    // MARK: Scan

    func scan() throws -> LibrarySnapshot {
        try requireRoot()
        var snapshot = LibrarySnapshot()
        for entry in try list("Books", &snapshot) {
            guard let id = UUID(uuidString: entry.name) else {
                snapshot.problems.append(.init(path: "Books/\(entry.name)", message: "Not a Readora book folder, so it was left alone."))
                continue
            }
            try scanBook(id, &snapshot)
        }
        for entry in try list("Notes", &snapshot) {
            load(entry, in: "Notes", &snapshot) { data, stem, snapshot in
                guard let id = UUID(uuidString: stem) else { return false }
                snapshot.documents[.note(id)] = try TextDocument(serialized: data)
                return true
            }
        }
        for year in try list("Journal", &snapshot) {
            for entry in try list("Journal/\(year.name)", &snapshot) {
                load(entry, in: "Journal/\(year.name)", &snapshot) { data, stem, snapshot in
                    guard let day = JournalDay(name: stem) else { return false }
                    snapshot.documents[.journal(day)] = try TextDocument(serialized: data)
                    return true
                }
            }
        }
        for entry in try list("Highlights", &snapshot) {
            load(entry, in: "Highlights", &snapshot) { data, stem, snapshot in
                guard let id = UUID(uuidString: stem) else { return false }
                snapshot.annotations[id] = try LibraryFormat.decode(Annotations.self, from: data)
                return true
            }
        }
        return snapshot
    }

    private func scanBook(_ id: UUID, _ snapshot: inout LibrarySnapshot) throws {
        let path = "Books/\(id.uuidString)"
        for entry in try list(path, &snapshot) where entry.name.hasSuffix(".json") {
            load(entry, in: path, &snapshot) { data, stem, snapshot in
                if stem == "manifest" {
                    snapshot.books[id] = try LibraryFormat.decode(BookManifest.self, from: data)
                } else if stem.hasPrefix("progress-") {
                    let progress = try LibraryFormat.decode(ReadingProgress.self, from: data)
                    if progress.updated > snapshot.progress[id]?.updated ?? .distantPast { snapshot.progress[id] = progress }
                } else {
                    return false
                }
                return true
            }
        }
        for entry in try list("\(path)/chapters", &snapshot) {
            load(entry, in: "\(path)/chapters", &snapshot) { data, stem, snapshot in
                guard let chapter = UUID(uuidString: stem) else { return false }
                snapshot.documents[.chapter(book: id, id: chapter)] = try TextDocument(serialized: data)
                return true
            }
        }
    }

    private struct Entry {
        let name: String
        let url: URL
        let isDownloaded: Bool
        let hasConflicts: Bool
    }

    private func list(_ path: String, _ snapshot: inout LibrarySnapshot) throws -> [Entry] {
        let keys: Set<URLResourceKey> = [
            .isUbiquitousItemKey, .ubiquitousItemDownloadingStatusKey, .ubiquitousItemHasUnresolvedConflictsKey
        ]
        let directory = root.appending(path: path, directoryHint: .isDirectory)
        guard FileManager.default.fileExists(atPath: directory.path) else { return [] }
        return try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: Array(keys)).compactMap { url in
            let name = url.lastPathComponent
            // Older iCloud placeholders: an evicted "note.md" is listed as ".note.md.icloud".
            if name.hasPrefix("."), name.hasSuffix(".icloud") {
                let real = String(name.dropFirst().dropLast(".icloud".count))
                return Entry(name: real, url: directory.appending(path: real), isDownloaded: false, hasConflicts: false)
            }
            guard !name.hasPrefix(".") else { return nil }
            let values = try url.resourceValues(forKeys: keys)
            let evicted = values.isUbiquitousItem == true && values.ubiquitousItemDownloadingStatus == .notDownloaded
            return Entry(name: name, url: url, isDownloaded: !evicted, hasConflicts: values.ubiquitousItemHasUnresolvedConflicts == true)
        }
    }

    /// `parse` returns false when the file name isn't one Readora writes.
    private func load(
        _ entry: Entry,
        in path: String,
        _ snapshot: inout LibrarySnapshot,
        parse: (Data, String, inout LibrarySnapshot) throws -> Bool
    ) {
        do {
            guard entry.isDownloaded else {
                snapshot.pendingDownloads += 1
                try FileManager.default.startDownloadingUbiquitousItem(at: entry.url)
                return
            }
            if let original = SyncConflict.originalName(of: entry.name) {
                if original.hasPrefix("progress-") { return }
                snapshot.conflicts.append(try conflict(entry.url.deletingLastPathComponent().appending(path: original), other: entry.url, isVersion: false))
                return
            }
            if entry.hasConflicts {
                for version in NSFileVersion.unresolvedConflictVersionsOfItem(at: entry.url) ?? [] {
                    snapshot.conflicts.append(try conflict(entry.url, other: version.url, isVersion: true))
                }
            }
            let data = try CoordinatedFiles.read(entry.url, presenter: presenter)
            if try !parse(data, entry.url.deletingPathExtension().lastPathComponent, &snapshot) {
                snapshot.problems.append(.init(path: "\(path)/\(entry.name)", message: "Not a Readora file, so it was left alone."))
            }
        } catch {
            snapshot.problems.append(.init(path: "\(path)/\(entry.name)", message: error.localizedDescription))
        }
    }

    private func conflict(_ original: URL, other: URL, isVersion: Bool) throws -> SyncConflict {
        let current = FileManager.default.fileExists(atPath: original.path)
            ? try CoordinatedFiles.read(original, presenter: presenter) : Data()
        return SyncConflict(
            original: original, other: other, isVersion: isVersion,
            currentText: String(decoding: current, as: UTF8.self),
            otherText: String(decoding: try CoordinatedFiles.read(other, presenter: presenter), as: UTF8.self)
        )
    }

    // MARK: Books

    func importFile(_ source: URL, existing: [BookManifest]) throws -> BookManifest {
        try requireRoot()
        let scoped = source.startAccessingSecurityScopedResource()
        defer { if scoped { source.stopAccessingSecurityScopedResource() } }
        let name = source.lastPathComponent
        let kind: BookManifest.Kind
        switch source.pathExtension.lowercased() {
        case "pdf": kind = .pdf
        case "md", "markdown": kind = .markdown
        case "txt", "text": kind = .text
        default: throw LibraryError.unsupportedFile(name)
        }
        guard let fileName = kind.fileName else { throw LibraryError.unsupportedFile(name) }
        let checksum = try Self.checksum(of: source)
        if let match = existing.first(where: { $0.checksum == checksum }) { throw LibraryError.duplicate(title: match.title) }

        var book = BookManifest(title: source.deletingPathExtension().lastPathComponent, kind: kind)
        book.checksum = checksum
        if kind == .pdf {
            guard let pdf = PDFDocument(url: source), pdf.pageCount > 0 else { throw LibraryError.unreadablePDF(name) }
            let title = (pdf.documentAttributes?[PDFDocumentAttribute.titleAttribute] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            if let title, !title.isEmpty { book.title = title }
            book.author = pdf.documentAttributes?[PDFDocumentAttribute.authorAttribute] as? String ?? ""
        } else {
            _ = try BookText.load(source)
        }

        let destination = folder(book.id)
        do {
            try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: source, to: destination.appending(path: fileName))
            // Manifest last: a book without one is invisible, so an interrupted import never shows half a book.
            try CoordinatedFiles.create(try LibraryFormat.encoder.encode(book), at: manifestURL(book.id), presenter: presenter)
        } catch {
            try? FileManager.default.removeItem(at: destination)
            throw error
        }
        return book
    }

    func createBook(title: String) throws -> BookManifest {
        try requireRoot()
        let book = BookManifest(title: title, kind: .authored, status: .reading)
        try FileManager.default.createDirectory(at: folder(book.id).appending(path: "chapters"), withIntermediateDirectories: true)
        try CoordinatedFiles.create(try LibraryFormat.encoder.encode(book), at: manifestURL(book.id), presenter: presenter)
        return book
    }

    func updateBook(_ id: UUID, _ change: @Sendable (inout BookManifest) -> Void) throws -> BookManifest {
        var updated: BookManifest?
        try CoordinatedFiles.update(manifestURL(id), presenter: presenter) { data in
            guard let data else { throw LibraryError.missingBook }
            var book = try LibraryFormat.decode(BookManifest.self, from: data)
            change(&book)
            book.modified = .now
            updated = book
            return try LibraryFormat.encoder.encode(book)
        }
        guard let updated else { throw LibraryError.missingBook }
        return updated
    }

    func deleteBook(_ id: UUID) throws {
        try CoordinatedFiles.delete(folder(id), presenter: presenter)
        try CoordinatedFiles.delete(annotationsURL(id), presenter: presenter)
    }

    func updateAnnotations(_ book: UUID, _ change: @Sendable (inout Annotations) -> Void) throws -> Annotations {
        var updated = Annotations()
        try CoordinatedFiles.update(annotationsURL(book), presenter: presenter) { data in
            if let data { updated = try LibraryFormat.decode(Annotations.self, from: data) }
            change(&updated)
            return try LibraryFormat.encoder.encode(updated)
        }
        return updated
    }

    func saveProgress(_ book: UUID, _ position: ReadingPosition) throws -> ReadingProgress {
        // The book may have been deleted on another device; don't bring back an empty folder for it.
        guard FileManager.default.fileExists(atPath: folder(book).path) else { throw LibraryError.missingBook }
        let progress = ReadingProgress(device: device, position: position)
        let url = folder(book).appending(path: "progress-\(device).json")
        try CoordinatedFiles.write(try LibraryFormat.encoder.encode(progress), to: url, presenter: presenter)
        return progress
    }

    // MARK: Documents

    func createDocument(_ document: TextDocument, at location: DocumentLocation) throws {
        try requireRoot()
        let url = url(location)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try CoordinatedFiles.create(try document.serialized(), at: url, presenter: presenter)
    }

    /// `base` is the body the editor started from. If the file moved on since, the other version is kept beside it.
    func save(title: String, body: String, base: String, at location: DocumentLocation) throws -> SaveResult {
        try requireRoot()
        let url = url(location)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        var saved = TextDocument()
        var keptOther = false
        try CoordinatedFiles.update(url, presenter: presenter) { data in
            if let data {
                saved = try TextDocument(serialized: data)
                if saved.body != base, saved.body != body {
                    let stamp = Date.now.formatted(.iso8601.timeSeparator(.omitted))
                    let stem = url.deletingPathExtension().lastPathComponent
                    let copy = url.deletingLastPathComponent().appending(path: "\(stem) conflict-\(stamp)-\(UUID().uuidString.prefix(4)).md")
                    try CoordinatedFiles.create(data, at: copy, presenter: presenter)
                    keptOther = true
                }
            }
            saved.title = title
            saved.body = body
            saved.modified = .now
            return try saved.serialized()
        }
        return SaveResult(document: saved, keptOtherVersion: keptOther)
    }

    func updateDocument(_ location: DocumentLocation, _ change: @Sendable (inout TextDocument) -> Void) throws -> TextDocument {
        var updated = TextDocument()
        try CoordinatedFiles.update(url(location), presenter: presenter) { data in
            guard let data else { throw CocoaError(.fileNoSuchFile) }
            updated = try TextDocument(serialized: data)
            change(&updated)
            return try updated.serialized()
        }
        return updated
    }

    func deleteDocument(_ location: DocumentLocation) throws {
        try CoordinatedFiles.delete(url(location), presenter: presenter)
    }

    // MARK: Conflicts

    func resolve(_ conflict: SyncConflict, _ choice: SyncConflict.Choice) throws {
        if choice != .keepCurrent {
            let other = try CoordinatedFiles.read(conflict.other, presenter: presenter)
            try CoordinatedFiles.update(conflict.original, presenter: presenter) { current in
                guard choice == .combine, let current else { return other }
                var merged = try TextDocument(serialized: current)
                merged.body += "\n\n---\n\n" + (try TextDocument(serialized: other)).body
                merged.modified = .now
                return try merged.serialized()
            }
        }
        guard conflict.isVersion else { return try CoordinatedFiles.delete(conflict.other, presenter: presenter) }
        let versions = NSFileVersion.unresolvedConflictVersionsOfItem(at: conflict.original) ?? []
        for version in versions where version.url == conflict.other {
            version.isResolved = true
            try version.remove()
        }
    }

    // MARK: Backup

    /// Copies a zip of the whole library to a temporary file.
    func makeBackup() throws -> URL {
        let missing = try undownloadedFiles()
        guard missing == 0 else { throw LibraryError.downloadsPending(missing) }
        let day = JournalDay(.now).name
        let destination = FileManager.default.temporaryDirectory.appending(path: "Readora Backup \(day)-\(UUID().uuidString.prefix(4)).zip")
        var coordError: NSError?
        var copyError: Error?
        // forUploading hands back a zip of a directory, which saves carrying an archiver.
        NSFileCoordinator(filePresenter: presenter).coordinate(readingItemAt: root, options: .forUploading, error: &coordError) { zip in
            do { try FileManager.default.copyItem(at: zip, to: destination) } catch { copyError = error }
        }
        if let error = coordError ?? copyError { throw error }
        return destination
    }

    /// Adds what is missing from an unzipped backup. Never replaces a file that already exists.
    func restore(from picked: URL) throws -> (added: Int, skipped: Int) {
        let scoped = picked.startAccessingSecurityScopedResource()
        defer { if scoped { picked.stopAccessingSecurityScopedResource() } }
        // The zip leaves out empty folders, so any one of them is enough to recognise a backup.
        func contents(of folder: URL) -> [String] {
            LibraryFolder.folders.filter { FileManager.default.fileExists(atPath: folder.appending(path: $0).path) }
        }
        let nested = picked.appending(path: "Readora", directoryHint: .isDirectory)
        let source = contents(of: nested).isEmpty ? picked : nested
        let folders = contents(of: source)
        guard !folders.isEmpty else { throw LibraryError.notABackup }
        var added = 0, skipped = 0
        for folder in folders {
            let base = source.appending(path: folder, directoryHint: .isDirectory)
            for path in try FileManager.default.subpathsOfDirectory(atPath: base.path) {
                let file = base.appending(path: path)
                guard try file.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true, !file.lastPathComponent.hasPrefix(".") else { continue }
                let target = root.appending(path: "\(folder)/\(path)")
                if FileManager.default.fileExists(atPath: target.path) { skipped += 1; continue }
                try FileManager.default.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
                try FileManager.default.copyItem(at: file, to: target)
                added += 1
            }
        }
        return (added, skipped)
    }

    private func undownloadedFiles() throws -> Int {
        try FileManager.default.subpathsOfDirectory(atPath: root.path).count { path in
            if path.hasSuffix(".icloud") { return true }
            let values = try root.appending(path: path).resourceValues(forKeys: [.isUbiquitousItemKey, .ubiquitousItemDownloadingStatusKey])
            return values.isUbiquitousItem == true && values.ubiquitousItemDownloadingStatus == .notDownloaded
        }
    }

    private static func checksum(of url: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var hash = SHA256()
        while let chunk = try handle.read(upToCount: 1 << 20), !chunk.isEmpty { hash.update(data: chunk) }
        return hash.finalize().map { String(format: "%02x", $0) }.joined()
    }
}
