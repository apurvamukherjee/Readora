#if os(macOS)
import SwiftUI

struct MainView: View {
    @Environment(AppState.self) private var app
    @Environment(LibraryStore.self) private var store
    @State private var columns = NavigationSplitViewVisibility.all
    @State private var renaming: String?
    @State private var name = ""

    private var isReading: Bool { if case .reader = app.path.last { true } else { false } }

    var body: some View {
        @Bindable var app = app
        NavigationSplitView(columnVisibility: $columns) {
            sidebar.navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 300)
        } detail: {
            NavigationStack(path: $app.path) {
                section.navigationDestination(for: AppState.Route.self) { RouteView(route: $0) }
            }
        }
        .onChange(of: isReading) { withAnimation { columns = isReading ? .detailOnly : .all } }
        .alert("Rename Collection", isPresented: Binding { renaming != nil } set: { if !$0 { renaming = nil } }, presenting: renaming) { old in
            TextField("Name", text: $name)
            Button("Rename") {
                let new = name.trimmingCharacters(in: .whitespaces)
                guard !new.isEmpty, new != old else { return }
                Task { await store.replaceCollection(old, with: new) }
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var sidebar: some View {
        List(selection: Binding { app.section } set: { if let section = $0 { app.section = section } }) {
            Section("Library") {
                item("All Books", "books.vertical", .library(.all))
                item("Reading", "book", .library(.status(.reading)))
                item("Unread", "tray", .library(.status(.unread)))
                item("Finished", "checkmark.circle", .library(.status(.finished)))
                item("Favorites", "heart", .library(.favorites))
                item("Archived", "archivebox", .library(.status(.archived)))
            }
            Section("Write") {
                item("My Books", "text.book.closed", .library(.writing))
                item("Notes", "note.text", .notes)
                item("Journal", "calendar", .journal)
            }
            Section("Remember") { item("Highlights", "highlighter", .highlights) }
            if !store.collections.isEmpty {
                Section("Collections") {
                    ForEach(store.collections, id: \.self) { collection in
                        item(collection, "folder", .library(.collection(collection)))
                            .contextMenu {
                                Button("Rename…") { (name, renaming) = (collection, collection) }
                                Button("Remove Collection") { Task { await store.replaceCollection(collection, with: nil) } }
                            }
                    }
                }
            }
        }
        .safeAreaInset(edge: .bottom) { SyncStatus().padding(12) }
        .searchable(
            text: Binding { app.query } set: { app.query = $0; if !$0.isEmpty { app.section = .search } },
            placement: .sidebar, prompt: "Search library"
        )
    }

    private func item(_ title: String, _ symbol: String, _ section: AppState.Section) -> some View {
        Label(title, systemImage: symbol).tag(section)
    }

    @ViewBuilder private var section: some View {
        switch app.section {
        case .library(let filter): LibraryView(filter: filter)
        case .notes: NotesView()
        case .journal: JournalView()
        case .highlights: HighlightsView()
        case .search: SearchView()
        }
    }
}

struct SyncStatus: View {
    @Environment(LibraryStore.self) private var store

    var body: some View {
        let issues = store.conflicts.count + store.problems.count
        if issues > 0 {
            SettingsLink { Label("\(issues) files need attention", systemImage: "exclamationmark.triangle").frame(maxWidth: .infinity) }
                .buttonStyle(.glass)
        } else if store.pendingDownloads > 0 {
            Label("Downloading \(store.pendingDownloads) files", systemImage: "icloud.and.arrow.down").font(.callout).foregroundStyle(.secondary)
        }
    }
}
#endif
