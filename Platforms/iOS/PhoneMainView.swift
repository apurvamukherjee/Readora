#if os(iOS)
import SwiftUI

struct MainView: View {
    @Environment(AppState.self) private var app
    @Environment(LibraryStore.self) private var store
    @State private var filter = LibraryFilter.all

    var body: some View {
        @Bindable var app = app
        TabView(selection: $app.section) {
            Tab("Library", systemImage: "books.vertical", value: AppState.Section.library(.all)) {
                stack(.library(.all)) { LibraryView(filter: filter).toolbar { filterMenu; settings } }
            }
            Tab("Notes", systemImage: "note.text", value: AppState.Section.notes) { stack(.notes) { NotesView() } }
            Tab("Journal", systemImage: "calendar", value: AppState.Section.journal) { stack(.journal) { JournalView() } }
            Tab("Highlights", systemImage: "highlighter", value: AppState.Section.highlights) { stack(.highlights) { HighlightsView() } }
            Tab(value: AppState.Section.search, role: .search) {
                stack(.search) { SearchView().searchable(text: $app.query, prompt: "Books, notes, highlights") }
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .sheet(isPresented: $app.isShowingSettings) {
            NavigationStack {
                SettingsView().toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { app.isShowingSettings = false } } }
            }
        }
    }

    // All tabs share one path, so only the visible tab may show it.
    private func stack(_ section: AppState.Section, @ViewBuilder content: () -> some View) -> some View {
        let content = content()
        return NavigationStack(path: Binding { app.section == section ? app.path : [] } set: { if app.section == section { app.path = $0 } }) {
            content.navigationDestination(for: AppState.Route.self) {
                RouteView(route: $0).toolbarVisibility(.hidden, for: .tabBar)
            }
        }
    }

    private var filterMenu: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Menu("Show", systemImage: "books.vertical") {
                Picker("Show", selection: $filter) {
                    Text("All Books").tag(LibraryFilter.all)
                    Text("Favorites").tag(LibraryFilter.favorites)
                    Text("My Books").tag(LibraryFilter.writing)
                    ForEach(BookManifest.Status.allCases, id: \.self) { Text($0.label).tag(LibraryFilter.status($0)) }
                }
                if !store.collections.isEmpty {
                    Picker("Collections", selection: $filter) {
                        ForEach(store.collections, id: \.self) { Text($0).tag(LibraryFilter.collection($0)) }
                    }
                }
            }
            .pickerStyle(.inline)
        }
    }

    private var settings: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button(
                store.conflicts.isEmpty && store.problems.isEmpty ? "Settings" : "Settings, files need attention",
                systemImage: store.conflicts.isEmpty && store.problems.isEmpty ? "gearshape" : "exclamationmark.triangle"
            ) { app.isShowingSettings = true }
        }
    }
}
#endif
