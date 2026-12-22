import PDFKit
import Synchronization

enum PDFSource {
    static func open(_ url: URL) -> PDFDocument? { PDFDocument(url: url) }
}

struct PageStyle: Sendable {
    struct Mark: Sendable {
        let rect: CGRect
        let color: CGColor
    }

    var theme = ReaderTheme.paper
    var marks: [Int: [Mark]] = [:]
}

/// Recolours pages while drawing, so the PDF file itself is never changed.
final class ThemedDocument: PDFDocument, PDFDocumentDelegate, @unchecked Sendable {
    let style = Mutex(PageStyle())
    func classForPage() -> AnyClass { ThemedPage.self }
}

final class ThemedPage: PDFPage {
    override func draw(with box: PDFDisplayBox, to context: CGContext) {
        super.draw(with: box, to: context)
        guard let document = document as? ThemedDocument else { return }
        let style = document.style.withLock { $0 }
        let area = context.boundingBoxOfClipPath

        context.saveGState()
        switch style.theme {
        case .paper:
            break
        case .sepia, .ivory:
            context.setBlendMode(.multiply)
            context.setFillColor(.reader(style.theme.background))
            context.fill(area)
        case .dark, .black:
            context.setBlendMode(.difference)
            context.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
            context.fill(area)
            // Draws the page's own hues back over the inverted brightness, so photos and covers don't turn negative.
            context.setBlendMode(.color)
            context.beginTransparencyLayer(auxiliaryInfo: nil)
            super.draw(with: box, to: context)
            context.endTransparencyLayer()
            context.setBlendMode(.lighten)
            context.setFillColor(.reader(style.theme.background))
            context.fill(area)
        }
        context.restoreGState()

        guard let number = pageRef?.pageNumber, let marks = style.marks[number - 1] else { return }
        context.saveGState()
        transform(context, for: box)
        context.setBlendMode(style.theme.isDark ? .screen : .multiply)
        for mark in marks {
            context.setFillColor(mark.color)
            context.fill(mark.rect)
        }
        context.restoreGState()
    }
}

extension CGColor {
    static func reader(_ hex: UInt32, alpha: CGFloat = 1) -> CGColor {
        CGColor(
            srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha
        )
    }
}
