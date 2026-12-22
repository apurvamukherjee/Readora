import SwiftUI

enum Pasteboard {
    @MainActor static func copy(_ text: String) {
        #if os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #else
        UIPasteboard.general.string = text
        #endif
    }
}

extension View {
    /// Mac sheets shrink to fit their content; iPhone sheets already fill the width.
    func sheetSize(width: CGFloat, height: CGFloat? = nil) -> some View {
        #if os(macOS)
        frame(minWidth: width, minHeight: height)
        #else
        self
        #endif
    }

    func prominentGlass() -> some View { buttonStyle(ProminentGlass()) }

    func inlineTitle() -> some View {
        #if os(iOS)
        navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }

    /// Lets the page colour continue behind the Mac toolbar, so only the glass buttons float over it.
    func clearToolbar() -> some View {
        #if os(macOS)
        toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        #else
        self
        #endif
    }

    func clearList() -> some View {
        listStyle(.plain).scrollContentBackground(.hidden)
    }

    /// Swipe on iPhone, right-click on Mac.
    func deletable(_ action: @escaping () -> Void) -> some View {
        swipeActions { Button("Delete", systemImage: "trash", role: .destructive, action: action) }
            .contextMenu { Button("Delete", systemImage: "trash", role: .destructive, action: action) }
    }
}

/// The accent is light, so its label has to be dark. Inactive windows drop the tint, so there it goes back to light.
/// The colour goes on the label itself because macOS ignores one set outside the button.
private struct ProminentGlass: PrimitiveButtonStyle {
    @Environment(\.appearsActive) private var isActive

    func makeBody(configuration: Configuration) -> some View {
        Button(role: configuration.role, action: configuration.trigger) {
            configuration.label.foregroundStyle(isActive ? Theme.obsidian : Theme.text)
        }
        .buttonStyle(.glassProminent)
    }
}
