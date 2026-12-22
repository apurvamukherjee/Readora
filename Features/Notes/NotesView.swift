import SwiftUI

struct NotesView: View {
    @Environment(AppState.self) private var app
    @Environment(LibraryStore.self) private var store
    @State private var deletion: DocumentLocation?

    var body: some View {
        Group {
            if store.notes.isEmpty {
                ContentUnavailableView {
                    Label("No notes", systemImage: "note.text")
                } description: {
                    Text("Catch a thought before it goes.")
                } actions: {
                    Button("New Note") { Task { await app.newNote() } }.prominentGlass()
                }
                .frame(maxHeight: .infinity)
            } else {
                List(store.notes, id: \.location) { note in
                    Button { app.path.append(.document(note.location)) } label: { DocumentRow(document: note.document) }
                        .buttonStyle(.plain)
                        .listRowBackground(Color.clear)
                        .swipeActions(edge: .leading) { pin(note) }
                        .swipeActions { delete(note.location) }
                        .contextMenu { pin(note); delete(note.location) }
                }
                .clearList()
                .refreshable { await store.rescan() }
            }
        }
        .background(Theme.background)
        .navigationTitle("Notes")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("New Note", systemImage: "square.and.pencil") { Task { await app.newNote() } }
            }
        }
        .deletesDocument($deletion)
    }

    private func pin(_ note: (location: DocumentLocation, document: TextDocument)) -> some View {
        Button(note.document.isPinned ? "Unpin" : "Pin", systemImage: note.document.isPinned ? "pin.slash" : "pin") {
            Task { await store.updateDocument(note.location) { $0.isPinned.toggle() } }
        }
    }

    private func delete(_ location: DocumentLocation) -> some View {
        Button("Delete…", systemImage: "trash", role: .destructive) { deletion = location }
    }
}

struct DocumentRow: View {
    let document: TextDocument

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                if document.isPinned { Image(systemName: "pin.fill").font(.caption).foregroundStyle(Theme.accent).accessibilityLabel("Pinned") }
                Text(document.displayTitle).font(.headline).lineLimit(1)
            }
            HStack(spacing: 8) {
                Text(document.modified, format: .relative(presentation: .named))
                Text(document.body.prefix(160).replacing("\n", with: " ")).lineLimit(1)
            }
            .font(.callout)
            .foregroundStyle(Theme.secondaryText)
        }
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
    }
}

extension View {
    func deletesDocument(_ location: Binding<DocumentLocation?>) -> some View { modifier(DocumentDeletion(location: location)) }
}

private struct DocumentDeletion: ViewModifier {
    @Binding var location: DocumentLocation?
    @Environment(LibraryStore.self) private var store

    func body(content: Content) -> some View {
        content.confirmationDialog(
            "Delete “\(location.flatMap { store.documents[$0]?.displayTitle } ?? "")”?",
            isPresented: Binding { location != nil } set: { if !$0 { location = nil } },
            titleVisibility: .visible, presenting: location
        ) { location in
            Button("Delete", role: .destructive) {
                Task {
                    await EditorModel.discard(location)
                    await store.deleteDocument(location)
                }
            }
        } message: { _ in Text("It’s deleted on every synced device. This can’t be undone.") }
    }
}
