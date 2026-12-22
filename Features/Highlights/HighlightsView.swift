import SwiftUI

struct HighlightsView: View {
    @Environment(AppState.self) private var app
    @Environment(LibraryStore.self) private var store
    @State private var category: Highlight.Category?
    @State private var editing: Item?

    private struct Item: Identifiable {
        let book: BookManifest
        let highlight: Highlight
        var id: UUID { highlight.id }
    }

    private var items: [Item] {
        store.allHighlights.filter { category == nil || $0.highlight.category == category }.map { Item(book: $0.book, highlight: $0.highlight) }
    }

    var body: some View {
        Group {
            if items.isEmpty {
                ContentUnavailableView("No highlights", systemImage: "highlighter", description: Text("Select text while reading to save it here."))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(items) { item in
                    Button { app.path.append(.reader(item.book.id, item.highlight)) } label: {
                        HighlightRow(highlight: item.highlight, source: item.book.title)
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(Color.clear)
                    .contextMenu {
                        Button("Edit…", systemImage: "pencil") { editing = item }
                        Button("Copy", systemImage: "doc.on.doc") { Pasteboard.copy(item.highlight.quote) }
                        Button("Make a Note", systemImage: "note.text.badge.plus") { makeNote(item) }
                    }
                }
                .clearList()
            }
        }
        .background(Theme.background)
        .navigationTitle("Highlights")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu("Filter", systemImage: "line.3.horizontal.decrease") {
                    Picker("Category", selection: $category) {
                        Text("All").tag(Highlight.Category?.none)
                        ForEach(Highlight.Category.allCases, id: \.self) { Text($0.label).tag(Optional($0)) }
                    }
                    .pickerStyle(.inline)
                }
            }
        }
        .sheet(item: $editing) { HighlightEditor(bookID: $0.book.id, highlight: $0.highlight) }
    }

    private func makeNote(_ item: Item) {
        let quote = item.highlight.quote.split(separator: "\n").map { "> \($0)" }.joined(separator: "\n")
        Task {
            guard let location = await store.createNote(title: item.book.title, body: "\(quote)\n\n\(item.highlight.note)") else { return }
            app.path.append(.document(location))
        }
    }
}

struct HighlightRow: View {
    let highlight: Highlight
    let source: String?

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Capsule().fill(Theme.color(highlight.category)).frame(width: 4).accessibilityLabel(highlight.category.label)
            VStack(alignment: .leading, spacing: 6) {
                Text(highlight.quote).font(.system(.body, design: .serif)).lineSpacing(3).lineLimit(6)
                if !highlight.note.isEmpty { Text(highlight.note).font(.callout).foregroundStyle(.secondary) }
                if let source { Text(source).font(.caption).foregroundStyle(.secondary) }
            }
            Spacer(minLength: 0)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 8)
        .contentShape(.rect)
    }
}

struct HighlightEditor: View {
    let bookID: UUID
    @State var highlight: Highlight
    @Environment(LibraryStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section { Text(highlight.quote).font(.system(.body, design: .serif)).lineLimit(8) }
                Picker("Category", selection: $highlight.category) {
                    ForEach(Highlight.Category.allCases, id: \.self) { Text($0.label).tag($0) }
                }
                TextField("Note", text: $highlight.note, axis: .vertical).lineLimit(3...10)
                Button("Delete Highlight", role: .destructive) {
                    save { [id = highlight.id] in $0.highlights.removeAll { $0.id == id } }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Highlight")
            .inlineTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save { [highlight] annotations in
                            guard let index = annotations.highlights.firstIndex(where: { $0.id == highlight.id }) else { return }
                            annotations.highlights[index] = highlight
                        }
                    }
                }
            }
        }
        .sheetSize(width: 400, height: 360)
        .presentationDetents([.medium, .large])
    }

    private func save(_ change: @escaping @Sendable (inout Annotations) -> Void) {
        Task {
            await store.updateAnnotations(bookID, change)
            dismiss()
        }
    }
}
