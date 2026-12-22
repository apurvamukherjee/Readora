import CoreGraphics
import Foundation
import WebKit

enum BookExporter {
    static func markdown(title: String, author: String, chapters: [TextDocument]) -> String {
        let byline = author.isEmpty ? "" : "*\(author)*\n\n"
        return "# \(title)\n\n\(byline)" + chapters.map { "## \($0.displayTitle)\n\n\($0.body.trimmingCharacters(in: .newlines))\n" }.joined(separator: "\n")
    }

    static func fileName(_ title: String) -> String {
        let cleaned = title.components(separatedBy: CharacterSet(charactersIn: "/\\:?%*|\"<>").union(.controlCharacters)).joined(separator: "-")
        let trimmed = cleaned.trimmingCharacters(in: .whitespaces.union(CharacterSet(charactersIn: ".")))
        return trimmed.isEmpty ? "Untitled" : String(trimmed.prefix(100))
    }
}

/// Lays Markdown out in an offscreen web view and cuts it into A4 pages between lines of text.
@MainActor
final class PDFExporter: NSObject, WKNavigationDelegate {
    private static let page = CGSize(width: 595, height: 842)
    private static let margin: CGFloat = 64
    private var loading: CheckedContinuation<Void, any Error>?

    static func export(markdown: String) async throws -> Data { try await PDFExporter().render(markdown) }

    private func render(_ markdown: String) async throws -> Data {
        let size = CGSize(width: Self.page.width - Self.margin * 2, height: Self.page.height - Self.margin * 2)
        let configuration = WKWebViewConfiguration()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = false
        let view = WKWebView(frame: CGRect(origin: .zero, size: size), configuration: configuration)
        view.navigationDelegate = self
        let css = """
        :root { --bg:#fff; --fg:#16181d; --muted:#565d6b; --line:#d5d8de; --code:#f3f4f6; --link:#3445b4; --size:11.5px; --leading:1.6; --width:none; }
        article { padding:0; } pre { white-space:pre-wrap; } h2 { margin-top:2.4em; }
        """
        try await withCheckedThrowingContinuation { continuation in
            loading = continuation
            view.loadHTMLString(PageTemplate.html(content: MarkdownRenderer.html(markdown), css: css), baseURL: nil)
        }
        let result = try await view.callAsyncJavaScript(Self.cutScript, arguments: ["height": size.height], contentWorld: .defaultClient)
        guard let cuts = result as? [Double], cuts.count > 1 else { throw CocoaError(.fileWriteUnknown) }

        let output = NSMutableData()
        var box = CGRect(origin: .zero, size: Self.page)
        guard let consumer = CGDataConsumer(data: output), let context = CGContext(consumer: consumer, mediaBox: &box, nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        for (top, bottom) in zip(cuts, cuts.dropFirst()) {
            let slice = WKPDFConfiguration()
            slice.rect = CGRect(x: 0, y: top, width: size.width, height: bottom - top)
            guard let provider = CGDataProvider(data: try await view.pdf(configuration: slice) as CFData),
                  let content = CGPDFDocument(provider)?.page(at: 1) else { throw CocoaError(.fileWriteUnknown) }
            context.beginPDFPage(nil)
            context.translateBy(x: Self.margin, y: Self.page.height - Self.margin - (bottom - top))
            context.drawPDFPage(content)
            context.endPDFPage()
        }
        context.closePDF()
        return output as Data
    }

    private static let cutScript = """
    const boxes = [];
    const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
    while (walker.nextNode()) {
      const range = document.createRange(); range.selectNodeContents(walker.currentNode);
      for (const r of range.getClientRects()) if (r.height) boxes.push([r.top + scrollY, r.bottom + scrollY]);
    }
    for (const el of document.querySelectorAll('img, tr')) { const r = el.getBoundingClientRect(); boxes.push([r.top + scrollY, r.bottom + scrollY]); }
    const total = Math.max(1, Math.ceil(document.getElementById('content').getBoundingClientRect().bottom + scrollY));
    const cuts = [0];
    let y = 0;
    while (total - y > height) {
      let cut = y + height, moved = true;
      while (moved) { moved = false; for (const [top, bottom] of boxes) if (top < cut && bottom > cut && top > y + 1) { cut = top; moved = true; } }
      cut = Math.max(Math.floor(cut), y + 1);
      cuts.push(cut); y = cut;
    }
    cuts.push(total);
    return cuts;
    """

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation?) { finish(.success(())) }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation?, withError error: any Error) { finish(.failure(error)) }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation?, withError error: any Error) { finish(.failure(error)) }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { finish(.failure(CocoaError(.fileWriteUnknown))) }

    private func finish(_ result: Result<Void, any Error>) {
        loading?.resume(with: result)
        loading = nil
    }
}
