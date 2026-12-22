import SwiftUI

struct BookCover: View {
    let book: BookManifest
    @Environment(LibraryStore.self) private var store
    @State private var image: CGImage?

    private static let cloth: [UInt32] = [0x2B3A67, 0x5B2A3C, 0x24524A, 0x5A4327, 0x43315F, 0x2F4858]

    var body: some View {
        Color.clear
            .aspectRatio(2 / 3, contentMode: .fit)
            .overlay {
                if let image {
                    Image(decorative: image, scale: 1).resizable().scaledToFill()
                } else {
                    typeset
                }
            }
            .clipShape(.rect(topLeadingRadius: 3, bottomLeadingRadius: 3, bottomTrailingRadius: 7, topTrailingRadius: 7))
            .overlay(alignment: .leading) { Color.black.opacity(0.18).frame(width: 1).padding(.leading, 5) }
            .overlay {
                UnevenRoundedRectangle(topLeadingRadius: 3, bottomLeadingRadius: 3, bottomTrailingRadius: 7, topTrailingRadius: 7)
                    .strokeBorder(Theme.border)
            }
            .shadow(color: .black.opacity(0.35), radius: 8, y: 5)
            .task(id: book.id) {
                guard book.kind == .pdf, let url = store.disk.originalURL(book) else { return }
                image = await CoverRenderer.shared.cover(for: book.id, original: url)
            }
            .accessibilityHidden(true)
    }

    private var typeset: some View {
        GeometryReader { proxy in
            let unit = proxy.size.width / 100
            VStack(alignment: .leading, spacing: 5 * unit) {
                Rectangle().fill(.white.opacity(0.55)).frame(width: 18 * unit, height: max(1, unit))
                Text(book.title)
                    .font(.system(size: 12.5 * unit, weight: .semibold, design: .serif))
                    .lineLimit(6)
                    .minimumScaleFactor(0.6)
                Spacer(minLength: 0)
                Text(book.author).font(.system(size: 7 * unit)).opacity(0.75).lineLimit(2)
            }
            .foregroundStyle(.white)
            .padding(.leading, 14 * unit)
            .padding([.trailing, .vertical], 11 * unit)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color(hex: Self.cloth[Int(book.id.uuid.0) % Self.cloth.count]))
        }
    }
}
