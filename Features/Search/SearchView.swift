import SwiftUI

struct SearchView: View {
    @Environment(AppState.self) private var app
    @Environment(LibraryStore.self) private var store

    var body: some View {
        let results = store.search(app.query)
        Group {
            if app.query.isEmpty {
                ContentUnavailableView(
                    "Search your library", systemImage: "magnifyingglass",
                    description: Text("Find books, notes, journal entries and highlights.")
                )
            } else if results.isEmpty {
                ContentUnavailableView.search(text: app.query)
            } else {
                List {
                    section("Books", results.books) { book in
                        Button { app.open(book) } label: { BookRow(book: book) }
                    }
                    if !results.documents.isEmpty {
                        Section("Writing") {
                            ForEach(results.documents, id: \.location) { item in
                                Button { app.path.append(.document(item.location)) } label: { DocumentRow(document: item.document) }
                            }
                        }
                    }
                    if !results.highlights.isEmpty {
                        Section("Highlights") {
                            ForEach(results.highlights, id: \.highlight.id) { item in
                                Button { app.path.append(.reader(item.book.id, item.highlight)) } label: {
                                    HighlightRow(highlight: item.highlight, source: item.book.title)
                                }
                            }
                        }
                    }
                }
                .buttonStyle(.plain)
                .clearList()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background)
        .navigationTitle("Search")
    }

    @ViewBuilder
    private func section(_ title: String, _ books: [BookManifest], @ViewBuilder row: @escaping (BookManifest) -> some View) -> some View {
        if !books.isEmpty { Section(title) { ForEach(books, content: row) } }
    }
}
