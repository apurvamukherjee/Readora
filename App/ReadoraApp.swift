import SwiftUI

@main
struct ReadoraApp: App {
    #if os(macOS)
    @NSApplicationDelegateAdaptor private var delegate: QuitDelegate
    #endif
    @State private var app = AppState()
    @State private var preferences = ReaderPreferences()

    var body: some Scene {
        #if os(macOS)
        Window("Readora", id: "main") { root.frame(minWidth: 820, minHeight: 560) }
            .defaultSize(width: 1_240, height: 820)
            .commands { ReadoraCommands(app: app) }
        Settings {
            if let store = app.store {
                SettingsView().environment(app).environment(store).tint(Theme.accent).preferredColorScheme(.dark)
            } else {
                Text("Choose a library folder first.").padding(40)
            }
        }
        #else
        WindowGroup { root }
        #endif
    }

    private var root: some View {
        RootView().environment(app).environment(preferences).preferredColorScheme(usesLightReader ? .light : .dark)
    }

    /// The app is dark, but glass over a white or sepia page needs dark symbols to stay readable.
    private var usesLightReader: Bool {
        guard case .reader = app.path.last else { return false }
        return !preferences.settings.theme.isDark
    }
}
