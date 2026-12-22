import Foundation
import Observation

@MainActor @Observable
final class AppState {
    enum Section: Hashable {
        case library(LibraryFilter)
        case notes, journal, highlights, search
    }

    enum Route: Hashable {
        case reader(UUID, Highlight?)
        case book(UUID)
        case document(DocumentLocation)
    }

    private(set) var store: LibraryStore?
    private(set) var folderError: String?
    private(set) var usesLocalFolder = false
    var section = Section.library(.all) { didSet { if section != oldValue { path = [] } } }
    var path: [Route] = []
    var query = ""
    var isImporting = false
    var isNamingBook = false
    var isShowingSettings = false

    /// Kept per install, so two devices never write the same progress file.
    private static let deviceID: String = {
        if let id = UserDefaults.standard.string(forKey: "device.id") { return id }
        let id = UUID().uuidString
        UserDefaults.standard.set(id, forKey: "device.id")
        return id
    }()

    func restoreLibrary() async {
        guard store == nil else { return }
        do {
            if let root = try LibraryFolder.restore() { await open(root) }
        } catch {
            folderError = error.localizedDescription
        }
    }

    func chooseFolder(_ url: URL) async { await adopt { try LibraryFolder.adopt(url) } }
    func useLocalFolder() async { await adopt { try LibraryFolder.adoptLocal() } }

    private func adopt(_ folder: () throws -> URL) async {
        await EditorModel.flushAll()
        do {
            await open(try folder())
        } catch {
            folderError = error.localizedDescription
        }
    }

    private func open(_ root: URL) async {
        store?.setWatching(false)
        folderError = nil
        usesLocalFolder = root == LibraryFolder.localRoot
        path = []
        let store = LibraryStore(root: root, device: Self.deviceID)
        self.store = store
        store.setWatching(true)
        await store.rescan()
    }

    func open(_ book: BookManifest) {
        path.append(book.kind == .authored ? .book(book.id) : .reader(book.id, nil))
    }

    func newNote() async {
        guard let location = await store?.createNote() else { return }
        section = .notes
        path = [.document(location)]
    }
}
