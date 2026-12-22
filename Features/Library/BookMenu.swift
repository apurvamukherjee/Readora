import SwiftUI

struct BookMenu: View {
    let book: BookManifest
    @Environment(LibraryStore.self) private var store
    @Environment(LibraryDialogs.self) private var dialogs

    var body: some View {
        Button(book.isFavorite ? "Remove from Favorites" : "Add to Favorites", systemImage: book.isFavorite ? "heart.slash" : "heart") {
            update { $0.isFavorite.toggle() }
        }
        Picker("Status", systemImage: "book", selection: Binding { book.status } set: { status in update { $0.status = status } }) {
            ForEach(BookManifest.Status.allCases, id: \.self) { Text($0.label).tag($0) }
        }
        .pickerStyle(.menu)
        Menu("Collections", systemImage: "folder") {
            ForEach(store.collections, id: \.self) { name in
                Toggle(name, isOn: Binding { book.collections.contains(name) } set: { isOn in
                    update { book in
                        book.collections.removeAll { $0 == name }
                        if isOn { book.collections.append(name) }
                    }
                })
            }
            Divider()
            Button("New Collection…") { dialogs.collectionFor = book }
        }
        Button("Edit Details…", systemImage: "info.circle") { dialogs.details = book }
        Divider()
        Button("Delete…", systemImage: "trash", role: .destructive) { dialogs.deletion = book }
    }

    private func update(_ change: @escaping @Sendable (inout BookManifest) -> Void) {
        Task { await store.updateBook(book.id, change) }
    }
}

/// Dialogs opened from menus live at the root, because a menu's own views disappear when it closes.
@MainActor @Observable
final class LibraryDialogs {
    var details: BookManifest?
    var deletion: BookManifest?
    var collectionFor: BookManifest?
}

struct LibraryDialogsModifier: ViewModifier {
    @Environment(AppState.self) private var app
    @Environment(LibraryStore.self) private var store
    @Environment(LibraryDialogs.self) private var dialogs
    @State private var name = ""

    func body(content: Content) -> some View {
        @Bindable var app = app
        @Bindable var store = store
        @Bindable var dialogs = dialogs
        content
            .fileImporter(isPresented: $app.isImporting, allowedContentTypes: LibraryView.importTypes, allowsMultipleSelection: true) { result in
                switch result {
                case .success(let urls): Task { await store.importFiles(urls) }
                case .failure(let error): store.message = error.localizedDescription
                }
            }
            .sheet(item: $dialogs.details) { BookDetails(book: $0) }
            .alert("New Book", isPresented: $app.isNamingBook) {
                TextField("Title", text: $name)
                Button("Create") {
                    let title = name.trimmingCharacters(in: .whitespaces)
                    name = ""
                    Task {
                        guard let id = await store.createBook(title: title.isEmpty ? "Untitled Book" : title) else { return }
                        app.path.append(.book(id))
                    }
                }
                Button("Cancel", role: .cancel) { name = "" }
            }
            .alert("New Collection", isPresented: isPresent($dialogs.collectionFor), presenting: dialogs.collectionFor) { book in
                TextField("Name", text: $name)
                Button("Add") {
                    let collection = name.trimmingCharacters(in: .whitespaces)
                    name = ""
                    guard !collection.isEmpty, !book.collections.contains(collection) else { return }
                    Task { await store.updateBook(book.id) { $0.collections.append(collection) } }
                }
                Button("Cancel", role: .cancel) { name = "" }
            } message: { Text("“\($0.title)” will be added to it.") }
            .confirmationDialog(
                "Delete this book?", isPresented: isPresent($dialogs.deletion), titleVisibility: .visible, presenting: dialogs.deletion
            ) { book in
                Button("Delete “\(book.title)”", role: .destructive) { Task { await store.deleteBook(book.id) } }
            } message: { _ in
                Text("Its file, highlights and reading progress are deleted from every synced device. This can’t be undone.")
            }
            .alert("Readora", isPresented: isPresent($store.message), presenting: store.message) { _ in } message: { Text($0) }
    }

    private func isPresent<Value: Sendable>(_ item: Binding<Value?>) -> Binding<Bool> {
        Binding { item.wrappedValue != nil } set: { if !$0 { item.wrappedValue = nil } }
    }
}

struct BookDetails: View {
    @State var book: BookManifest
    @State private var tags: String
    @Environment(LibraryStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    init(book: BookManifest) {
        _book = State(initialValue: book)
        _tags = State(initialValue: book.tags.joined(separator: ", "))
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $book.title)
                TextField("Author", text: $book.author)
                TextField("Tags", text: $tags, prompt: Text("Separate with commas"))
                LabeledContent("Added") { Text(book.added, format: .dateTime.day().month().year()) }
            }
            .formStyle(.grouped)
            .navigationTitle("Book Details")
            .inlineTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(book.title.allSatisfy(\.isWhitespace))
                }
            }
        }
        .sheetSize(width: 380, height: 280)
        .presentationDetents([.medium])
    }

    private func save() {
        let (title, author) = (book.title.trimmingCharacters(in: .whitespaces), book.author.trimmingCharacters(in: .whitespaces))
        let tags = tags.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        Task {
            await store.updateBook(book.id) { ($0.title, $0.author, $0.tags) = (title, author, tags) }
            dismiss()
        }
    }
}
