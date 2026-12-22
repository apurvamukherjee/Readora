import SwiftUI

struct AppearancePanel: View {
    let isPDF: Bool
    @Environment(ReaderPreferences.self) private var preferences

    var body: some View {
        @Bindable var preferences = preferences
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 12) {
                ForEach(ReaderTheme.allCases) { theme in
                    Button { preferences.settings.theme = theme } label: {
                        VStack(spacing: 6) {
                            Circle()
                                .fill(Color(hex: theme.background))
                                .overlay { Text("Aa").font(.system(.callout, design: .serif)).foregroundStyle(Color(hex: theme.foreground)) }
                                .overlay { Circle().strokeBorder(preferences.settings.theme == theme ? Theme.accent : Theme.border, lineWidth: 2) }
                                .frame(width: 46, height: 46)
                            Text(theme.label).font(.caption)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(preferences.settings.theme == theme ? .isSelected : [])
                }
            }
            if isPDF {
                Toggle("One page at a time", isOn: $preferences.settings.singlePage)
                #if os(macOS)
                Toggle("Two pages side by side", isOn: $preferences.settings.twoPages)
                #endif
            } else {
                Picker("Font", selection: $preferences.settings.font) {
                    ForEach(ReaderFont.allCases) { Text($0.label).tag($0) }
                }
                slider("Text size", $preferences.settings.size, 13...32, step: 1)
                slider("Line spacing", $preferences.settings.lineSpacing, 1.2...2.2, step: 0.05)
                slider("Paragraph spacing", $preferences.settings.paragraphSpacing, 0.4...2, step: 0.1)
                #if os(macOS)
                slider("Page width", $preferences.settings.width, 440...1_000, step: 20)
                #endif
            }
        }
        .padding(20)
        .sheetSize(width: 340)
    }

    private func slider(_ label: String, _ value: Binding<Double>, _ range: ClosedRange<Double>, step: Double) -> some View {
        LabeledContent(label) {
            Slider(value: Binding { value.wrappedValue } set: { value.wrappedValue = ($0 / step).rounded() * step }, in: range)
                .frame(width: 170)
                .accessibilityLabel(label)
        }
    }
}
