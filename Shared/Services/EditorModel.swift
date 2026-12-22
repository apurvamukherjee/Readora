import Foundation
import Observation

@MainActor @Observable
final class EditorModel {
    enum State: Equatable {
        case saved, editing, failed(String)
    }

    let location: DocumentLocation
    var title: String { didSet { if title != oldValue { scheduleSave() } } }
    var body: String { didSet { if body != oldValue { scheduleSave() } } }
    private(set) var state = State.saved
    private(set) var keptOtherVersion = false

    @ObservationIgnored private let store: LibraryStore
    @ObservationIgnored private var savedTitle: String
    @ObservationIgnored private var savedBody: String
    @ObservationIgnored private var delay: Task<Void, Never>?
    @ObservationIgnored private var saving: Task<Void, Never>?
    @ObservationIgnored private var isClosed = false

    private static var open: [DocumentLocation: EditorModel] = [:]

    /// Returns the editor that still holds unsaved text for this document, if a save failed earlier.
    static func editor(for location: DocumentLocation, in store: LibraryStore) -> EditorModel {
        if let existing = open[location], existing.store === store { return existing }
        return EditorModel(location: location, store: store)
    }

    init(location: DocumentLocation, store: LibraryStore) {
        self.location = location
        self.store = store
        let document = store.documents[location]
        savedTitle = document?.title ?? ""
        savedBody = document?.body ?? ""
        title = savedTitle
        body = savedBody
    }

    private var isDirty: Bool { title != savedTitle || body != savedBody }

    /// Takes in a change from another device, unless there is unsaved typing here to protect.
    func refresh() {
        guard !isDirty, saving == nil, let document = store.documents[location] else { return }
        savedTitle = document.title
        savedBody = document.body
        title = savedTitle
        body = savedBody
        state = .saved
        delay?.cancel()
    }

    private func scheduleSave() {
        guard isDirty, !isClosed else { return }
        state = .editing
        Self.open[location] = self
        delay?.cancel()
        delay = Task {
            do { try await Task.sleep(for: .milliseconds(800)) } catch { return }
            await flush()
        }
    }

    func flush() async {
        if let saving { await saving.value }
        guard isDirty, !isClosed else { return }
        let task = Task { await saveUntilClean() }
        saving = task
        await task.value
        saving = nil
    }

    private func saveUntilClean() async {
        while isDirty, !isClosed {
            let (newTitle, newBody) = (title, body)
            do {
                let result = try await store.save(title: newTitle, body: newBody, base: savedBody, at: location)
                (savedTitle, savedBody) = (newTitle, newBody)
                if result.keptOtherVersion { keptOtherVersion = true }
            } catch {
                state = .failed(error.localizedDescription)
                return
            }
        }
        state = .saved
        Self.open[location] = nil
    }

    /// Stops a pending autosave from bringing a deleted document back.
    func discard() {
        isClosed = true
        delay?.cancel()
        Self.open[location] = nil
    }

    static func flushAll() async {
        for editor in open.values { await editor.flush() }
    }

    static func discard(_ location: DocumentLocation) async {
        guard let editor = open[location] else { return }
        editor.discard()
        await editor.saving?.value
    }

    static var hasUnsavedChanges: Bool { !open.isEmpty }
}
