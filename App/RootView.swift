import SwiftUI

struct RootView: View {
    @Environment(AppState.self) private var app
    @Environment(\.scenePhase) private var scenePhase
    @State private var dialogs = LibraryDialogs()

    var body: some View {
        Group {
            if let store = app.store {
                MainView()
                    .modifier(LibraryDialogsModifier())
                    .environment(store)
                    .environment(dialogs)
                    .task(id: ObjectIdentifier(store)) { await store.watch() }
            } else {
                WelcomeView()
            }
        }
        .tint(Theme.accent)
        .task { await app.restoreLibrary() }
        .onChange(of: scenePhase) { _, phase in
            Task {
                if phase != .active { await EditorModel.flushAll() }
                #if os(iOS)
                if phase == .background { app.store?.setWatching(false) }
                #endif
                if phase == .active {
                    app.store?.setWatching(true)
                    await app.store?.rescan()
                }
            }
        }
    }
}

struct RouteView: View {
    let route: AppState.Route
    @Environment(LibraryStore.self) private var store

    var body: some View {
        switch route {
        case .reader(let id, let highlight):
            if store.books[id] != nil { ReaderView(bookID: id, highlight: highlight) } else { gone }
        case .book(let id):
            if store.books[id] != nil { BookStudio(bookID: id) } else { gone }
        case .document(let location):
            if let document = store.documents[location] {
                DocumentEditor(location: location, titlePrompt: prompt(location))
                    .navigationTitle(document.displayTitle)
                    .inlineTitle()
            } else {
                gone
            }
        }
    }

    private func prompt(_ location: DocumentLocation) -> String? {
        switch location {
        case .note: "Title"
        case .chapter: "Chapter title"
        case .journal: nil
        }
    }

    private var gone: some View {
        ContentUnavailableView(
            "No longer in your library", systemImage: "questionmark.folder",
            description: Text("It may have been deleted on another device.")
        )
    }
}
