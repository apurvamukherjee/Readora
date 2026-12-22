import SwiftUI

/// The one editor for notes, journal entries and chapters.
struct DocumentEditor: View {
    let location: DocumentLocation
    let titlePrompt: String?

    @Environment(LibraryStore.self) private var store
    @State private var model: EditorModel?

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if let model { EditorFields(model: model, titlePrompt: titlePrompt) }
        }
        .task(id: location) {
            await model?.flush()
            model = EditorModel.editor(for: location, in: store)
        }
        .onChange(of: store.documents[location]) { model?.refresh() }
        .onDisappear {
            let model = model
            Task { await model?.flush() }
        }
    }
}

private struct EditorFields: View {
    @Bindable var model: EditorModel
    let titlePrompt: String?
    @FocusState private var isWriting: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let titlePrompt {
                TextField(titlePrompt, text: $model.title, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.system(.title, design: .serif, weight: .semibold))
                    .padding(.horizontal, 5)
                    .padding(.bottom, 12)
                    .onSubmit { isWriting = true }
            }
            TextEditor(text: $model.body)
                .font(Theme.writing)
                .lineSpacing(6)
                .scrollContentBackground(.hidden)
                .contentMargins(.bottom, 90, for: .scrollContent)
                .focused($isWriting)
                .accessibilityLabel("Text")
                .overlay(alignment: .topLeading) {
                    if model.body.isEmpty {
                        Text("Start writing").font(Theme.writing).foregroundStyle(.tertiary).padding(.leading, 5).allowsHitTesting(false)
                    }
                }
        }
        .frame(maxWidth: 720)
        .padding(.horizontal, 20)
        .padding(.top, 24)
        .frame(maxWidth: .infinity)
        .overlay(alignment: .bottom) { status }
        .onAppear { if model.body.isEmpty { isWriting = true } }
    }

    private var status: some View {
        HStack(spacing: 12) {
            Text("\(words) words")
            if words >= 200 { Text("\(max(1, words / 230)) min read") }
            switch model.state {
            case .saved: Label("Saved", systemImage: "checkmark").labelStyle(.iconOnly).foregroundStyle(.secondary)
            case .editing: ProgressView().controlSize(.mini)
            case .failed(let reason):
                Button("Not saved. Try again", systemImage: "exclamationmark.triangle.fill") { Task { await model.flush() } }
                    .buttonStyle(.plain).foregroundStyle(.orange).help(reason)
            }
            if model.keptOtherVersion {
                Label("Another version was kept. See Settings", systemImage: "arrow.triangle.branch").foregroundStyle(.orange)
            }
        }
        .font(.callout.monospacedDigit())
        .padding(.horizontal, 16)
        .frame(height: 38)
        .glassEffect()
        .padding(.bottom, 16)
    }

    private var words: Int { TextDocument.wordCount(model.body) }
}
