import XCTest

final class LibraryDiskTests: XCTestCase {
    private var root = URL.temporaryDirectory
    private var disk = LibraryDisk(root: .temporaryDirectory, device: "test")

    override func setUpWithError() throws {
        root = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        _ = try LibraryFolder.prepare(root)
        disk = LibraryDisk(root: root, device: "mac")
    }

    override func tearDownWithError() throws { try FileManager.default.removeItem(at: root) }

    private func source(_ name: String, _ text: String) throws -> URL {
        let folder = root.appending(path: "sources")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appending(path: name)
        try Data(text.utf8).write(to: url)
        return url
    }

    func testImportSurvivesRescanAndRejectsDuplicates() async throws {
        let file = try source("Dune.md", "# Dune")
        let book = try await disk.importFile(file, existing: [])
        let scanned = try await disk.scan()
        XCTAssertEqual(scanned.books[book.id]?.title, "Dune")
        XCTAssertEqual(scanned.problems, [])
        do {
            _ = try await disk.importFile(file, existing: [book])
            XCTFail("expected a duplicate error")
        } catch {
            XCTAssertEqual(error as? LibraryError, .duplicate(title: "Dune"))
        }
    }

    func testFailedImportLeavesNothingBehind() async throws {
        let file = try source("bad.pdf", "not a pdf")
        do {
            _ = try await disk.importFile(file, existing: [])
            XCTFail("expected an error")
        } catch {
            XCTAssertEqual(error as? LibraryError, .unreadablePDF("bad.pdf"))
        }
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: root.appending(path: "Books").path), [])
    }

    func testSavingOverANewerVersionKeepsBoth() async throws {
        let location = DocumentLocation.note(UUID())
        try await disk.createDocument(TextDocument(body: "start"), at: location)
        _ = try await disk.save(title: "", body: "from iPhone", base: "start", at: location)
        let result = try await disk.save(title: "", body: "from Mac", base: "start", at: location)
        XCTAssertTrue(result.keptOtherVersion)

        let scanned = try await disk.scan()
        XCTAssertEqual(scanned.documents[location]?.body, "from Mac")
        let conflict = try XCTUnwrap(scanned.conflicts.first)
        XCTAssertTrue(conflict.otherText.contains("from iPhone"))

        try await disk.resolve(conflict, .combine)
        let resolved = try await disk.scan()
        XCTAssertEqual(resolved.conflicts, [])
        XCTAssertEqual(resolved.documents[location]?.body, "from Mac\n\n---\n\nfrom iPhone")
    }

    func testICloudDuplicateIsAConflictNotANewBook() async throws {
        let book = try await disk.createBook(title: "Mine")
        let folder = root.appending(path: "Books/\(book.id.uuidString)")
        var other = book
        other.title = "Renamed elsewhere"
        try LibraryFormat.encoder.encode(other).write(to: folder.appending(path: "manifest 2.json"))
        let scanned = try await disk.scan()
        XCTAssertEqual(scanned.books.count, 1)
        try await disk.resolve(try XCTUnwrap(scanned.conflicts.first), .keepOther)
        let resolved = try await disk.scan()
        XCTAssertEqual(resolved.books[book.id]?.title, "Renamed elsewhere")
        XCTAssertEqual(resolved.conflicts, [])
    }

    func testLatestProgressWinsAcrossDevices() async throws {
        let book = try await disk.createBook(title: "B")
        _ = try await disk.saveProgress(book.id, .init(page: 1, fraction: 0.1))
        let phone = ReadingProgress(device: "phone", position: .init(page: 9, fraction: 0.9), updated: .now.addingTimeInterval(60))
        try LibraryFormat.encoder.encode(phone).write(to: root.appending(path: "Books/\(book.id.uuidString)/progress-phone.json"))
        let scanned = try await disk.scan()
        XCTAssertEqual(scanned.progress[book.id]?.position.page, 9)
    }

    func testDamagedAndNewerFilesAreReportedNotDropped() async throws {
        let id = UUID()
        try FileManager.default.createDirectory(at: root.appending(path: "Books/\(id.uuidString)"), withIntermediateDirectories: true)
        try Data("{".utf8).write(to: root.appending(path: "Books/\(id.uuidString)/manifest.json"))
        try Data(#"{"version":99,"highlights":[],"bookmarks":[]}"#.utf8).write(to: root.appending(path: "Highlights/\(id.uuidString).json"))
        let scanned = try await disk.scan()
        XCTAssertEqual(scanned.problems.count, 2)
        do {
            _ = try await disk.updateAnnotations(id) { $0.bookmarks = [] }
            XCTFail("must not rewrite a newer file")
        } catch {
            XCTAssertEqual(error as? LibraryError, .newerFormat)
        }
    }

    func testMissingFolderIsAnErrorNotAnEmptyLibrary() async throws {
        let gone = LibraryDisk(root: root.appending(path: "gone"), device: "mac")
        do {
            _ = try await gone.scan()
            XCTFail("expected an error")
        } catch {
            XCTAssertEqual(error as? LibraryError, .folderUnavailable)
        }
    }

    func testBackupRestoresDeletedFilesWithoutReplacingExisting() async throws {
        let deleted = DocumentLocation.note(UUID()), edited = DocumentLocation.note(UUID())
        try await disk.createDocument(TextDocument(body: "deleted later"), at: deleted)
        try await disk.createDocument(TextDocument(body: "old"), at: edited)
        let zip = try await disk.makeBackup()
        defer { try? FileManager.default.removeItem(at: zip) }

        let unzipped = root.appending(path: "unzipped")
        let ditto = Process()
        ditto.executableURL = URL(filePath: "/usr/bin/ditto")
        ditto.arguments = ["-xk", zip.path, unzipped.path]
        try ditto.run()
        ditto.waitUntilExit()
        let contents = try FileManager.default.contentsOfDirectory(at: unzipped, includingPropertiesForKeys: nil)
        let backup = try XCTUnwrap(contents.first { !$0.lastPathComponent.hasPrefix("_") })

        try await disk.deleteDocument(deleted)
        _ = try await disk.save(title: "", body: "new", base: "old", at: edited)
        let result = try await disk.restore(from: backup)
        XCTAssertEqual(result.added, 1)
        let scanned = try await disk.scan()
        XCTAssertEqual(scanned.documents[deleted]?.body, "deleted later")
        XCTAssertEqual(scanned.documents[edited]?.body, "new")
    }

    @MainActor
    func testEditorAutosavesAndDeletedNoteStaysDeleted() async throws {
        let store = LibraryStore(root: root, device: "mac")
        let created = await store.createNote()
        let location = try XCTUnwrap(created)
        let editor = EditorModel(location: location, store: store)
        editor.body = "typed"
        await editor.flush()
        XCTAssertEqual(editor.state, .saved)
        let afterSave = try await disk.scan()
        XCTAssertEqual(afterSave.documents[location]?.body, "typed")

        editor.body = "typed more"
        await EditorModel.discard(location)
        await store.deleteDocument(location)
        await editor.flush()
        let afterDelete = try await disk.scan()
        XCTAssertNil(afterDelete.documents[location])
    }

    @MainActor
    func testFailedSaveKeepsTheTextUntilTheFolderIsBack() async throws {
        let store = LibraryStore(root: root, device: "mac")
        let created = await store.createNote()
        let location = try XCTUnwrap(created)
        let away = root.deletingLastPathComponent().appending(path: UUID().uuidString)
        try FileManager.default.moveItem(at: root, to: away)
        let editor = EditorModel.editor(for: location, in: store)
        editor.body = "must survive"
        await editor.flush()
        XCTAssertEqual(editor.state, .failed(LibraryError.folderUnavailable.localizedDescription))
        XCTAssertFalse(FileManager.default.fileExists(atPath: root.path))
        XCTAssertEqual(EditorModel.editor(for: location, in: store).body, "must survive")

        try FileManager.default.moveItem(at: away, to: root)
        await EditorModel.flushAll()
        XCTAssertFalse(EditorModel.hasUnsavedChanges)
        let scanned = try await disk.scan()
        XCTAssertEqual(scanned.documents[location]?.body, "must survive")
    }

    @MainActor
    func testChapterOrder() async throws {
        let store = LibraryStore(root: root, device: "mac")
        let created = await store.createBook(title: "B")
        let book = try XCTUnwrap(created)
        await store.addChapter(to: book)
        await store.addChapter(to: book)
        await store.moveChapters(of: book, from: [0], to: 3)
        XCTAssertEqual(store.chapters(of: book).map(\.document.title), ["Chapter 2", "Chapter 3", "Chapter 1"])
        await store.moveChapters(of: book, from: [2], to: 0)
        XCTAssertEqual(store.chapters(of: book).map(\.document.title), ["Chapter 1", "Chapter 2", "Chapter 3"])
    }
}
