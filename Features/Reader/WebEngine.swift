import SwiftUI
import WebKit

@MainActor @Observable
final class WebEngine: NSObject, ReaderEngine, WKScriptMessageHandler {
    private(set) var position = ReadingPosition(fraction: 0)
    private(set) var selection: ReaderSelection?
    var tappedHighlight: UUID?
    private(set) var contents: [ContentsItem] = []
    private(set) var failure: String?

    @ObservationIgnored let page: WebPage
    @ObservationIgnored private let html: String
    @ObservationIgnored private let sections: [BookText.Section]
    @ObservationIgnored private var pendingJump: (() async -> Void)?
    @ObservationIgnored private var settings = ReaderSettings()
    @ObservationIgnored private var highlights: [Highlight] = []
    @ObservationIgnored private var isReady = false
    @ObservationIgnored private(set) var hasStarted = false

    private static let world = WKContentWorld.world(name: "readora")

    init(html content: String, sections: [BookText.Section]) {
        self.sections = sections
        var configuration = WebPage.Configuration()
        configuration.websiteDataStore = .nonPersistent()
        // Turns off scripts in the book itself; Readora's own run in an isolated world.
        configuration.defaultNavigationPreferences.allowsContentJavaScript = false
        let controller = configuration.userContentController
        controller.addUserScript(WKUserScript(source: Self.script, injectionTime: .atDocumentEnd, forMainFrameOnly: true, in: Self.world))
        #if os(iOS)
        // The page runs under the status bar and the floating toolbar, so its first line starts below them.
        let html = PageTemplate.html(content: content, css: ":root { --top:140px; }")
        #else
        let html = PageTemplate.html(content: content)
        #endif
        self.html = html
        page = WebPage(configuration: configuration, navigationDecider: ExternalLinks())
        super.init()
        controller.add(WeakHandler(self), contentWorld: Self.world, name: "reader")
    }

    func load() async {
        guard !isReady else { return }
        do {
            for try await event in page.load(html: html, baseURL: URL(string: "about:blank") ?? URL(filePath: "/")) where event == .finished {
                break
            }
            isReady = true
            await run("reader.style(vars)", ["vars": settings.cssVariables])
            await showHighlights()
            if let headings = await evaluate("return reader.headings()") as? [[String: Any]] {
                contents = headings.enumerated().compactMap { index, item in
                    guard let title = item["title"] as? String, let level = item["level"] as? Int, let top = item["fraction"] as? Double else { return nil }
                    return ContentsItem(id: index, title: title, level: level, position: ReadingPosition(fraction: top))
                }
            }
            await pendingJump?()
            pendingJump = nil
            hasStarted = true
        } catch {
            failure = error.localizedDescription
        }
    }

    private func run(_ script: String, _ arguments: [String: Any] = [:]) async { _ = await evaluate(script, arguments) }

    private func evaluate(_ script: String, _ arguments: [String: Any] = [:]) async -> Any? {
        guard isReady else { return nil }
        do {
            return try await page.callJavaScript(script, arguments: arguments, contentWorld: Self.world)
        } catch {
            failure = error.localizedDescription
            return nil
        }
    }

    var positionLabel: String { "\(Int((position.fraction * 100).rounded()))%" }

    var source: AISource {
        let total = sections.reduce(0) { $0 + $1.text.count }
        var seen = 0
        let index = sections.firstIndex { section in
            seen += section.text.count
            return Double(seen) >= position.fraction * Double(total)
        }
        return .sections(sections, current: index ?? 0)
    }

    private func jump(_ work: @escaping () async -> Void) {
        if isReady { Task { await work() } } else { pendingJump = work }
    }

    func go(to position: ReadingPosition) {
        jump { [weak self] in await self?.run("reader.scrollTo(fraction)", ["fraction": position.fraction]) }
    }

    func go(to highlight: Highlight) {
        guard case .text(let start, let end) = highlight.anchor else { return }
        jump { [weak self] in await self?.run("reader.reveal(start, end, quote)", ["start": start, "end": end, "quote": highlight.quote]) }
    }

    func step(_ direction: Int) { Task { await run("reader.step(direction)", ["direction": direction]) } }

    func apply(_ settings: ReaderSettings) {
        self.settings = settings
        Task { await run("reader.style(vars)", ["vars": settings.cssVariables]) }
    }

    func show(_ highlights: [Highlight]) {
        self.highlights = highlights
        Task { await showHighlights() }
    }

    private func showHighlights() async {
        let items: [[String: Any]] = highlights.compactMap { highlight in
            guard case .text(let start, let end) = highlight.anchor else { return nil }
            return ["id": highlight.id.uuidString, "kind": highlight.category.rawValue, "start": start, "end": end, "quote": highlight.quote]
        }
        await run("reader.highlight(items)", ["items": items])
    }

    func clearSelection() {
        selection = nil
        Task { await run("getSelection().removeAllRanges()") }
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let type = body["type"] as? String else { return }
        switch type {
        case "scroll":
            if let fraction = body["fraction"] as? Double { position = ReadingPosition(fraction: fraction) }
        case "selection":
            if let text = body["text"] as? String, !text.isEmpty, let start = body["start"] as? Int, let end = body["end"] as? Int {
                selection = ReaderSelection(parts: [.init(quote: text, anchor: .text(start: start, end: end))])
            } else {
                selection = nil
            }
        case "tap":
            tappedHighlight = (body["id"] as? String).flatMap(UUID.init)
        default:
            break
        }
    }

    // Offsets count characters of the article's text. If the text has changed since, the nearest copy of the quote wins.
    private static let script = """
    globalThis.reader = (() => {
      const root = document.getElementById('content');
      const send = message => webkit.messageHandlers.reader.postMessage(message);
      const height = () => Math.max(1, document.documentElement.scrollHeight - innerHeight);
      const nodes = () => { const out = [], w = document.createTreeWalker(root, NodeFilter.SHOW_TEXT); let at = 0;
        while (w.nextNode()) { out.push([w.currentNode, at]); at += w.currentNode.length; } return out; };
      const offset = (node, inner) => { const r = document.createRange(); r.setStart(root, 0); r.setEnd(node, inner); return r.toString().length; };
      const locate = (start, end, quote) => {
        const text = root.textContent;
        if (text.slice(start, end) !== quote) {
          let best = -1;
          for (let i = text.indexOf(quote); i >= 0; i = text.indexOf(quote, i + 1))
            if (best < 0 || Math.abs(i - start) < Math.abs(best - start)) best = i;
          if (best < 0) return null;
          start = best; end = best + quote.length;
        }
        const r = document.createRange(); let begun = false;
        for (const [node, at] of nodes()) {
          if (!begun && start < at + node.length) { r.setStart(node, start - at); begun = true; }
          if (begun && end <= at + node.length) { r.setEnd(node, end - at); return r; }
        }
        return null;
      };
      // Zero means "leave it at the top": scrolling to 0 would slide the first line under the toolbar.
      const go = fraction => { if (fraction > 0 || scrollY > 0) scrollTo(0, fraction * height()); };
      let shown = [];
      let timer;
      const later = work => { clearTimeout(timer); timer = setTimeout(work, 120); };
      const report = () => {
        const s = getSelection();
        if (!s.rangeCount || s.isCollapsed || !root.contains(s.getRangeAt(0).commonAncestorContainer)) return send({ type: 'selection' });
        const r = s.getRangeAt(0), start = offset(r.startContainer, r.startOffset), end = offset(r.endContainer, r.endOffset);
        const text = root.textContent.slice(start, end);
        send(text.trim() ? { type: 'selection', text, start, end } : { type: 'selection' });
      };
      document.addEventListener('selectionchange', () => later(report));
      let ticking = false;
      addEventListener('scroll', () => { if (ticking) return; ticking = true; setTimeout(() => { ticking = false;
        send({ type: 'scroll', fraction: Math.min(1, Math.max(0, scrollY / height())) }); }, 150); }, { passive: true });
      document.addEventListener('click', event => {
        const hit = shown.findLast(({ range }) => [...range.getClientRects()].some(b =>
          event.clientX >= b.left && event.clientX <= b.right && event.clientY >= b.top && event.clientY <= b.bottom));
        send(hit ? { type: 'tap', id: hit.id } : { type: 'tap' });
      });
      return {
        style(vars) { const at = Math.max(0, scrollY / height());
          for (const k in vars) document.documentElement.style.setProperty(k, vars[k]); go(at); },
        headings: () => [...root.querySelectorAll('h1,h2,h3')].map(h => ({ title: h.textContent, level: +h.tagName[1],
          fraction: Math.min(1, Math.max(0, (h.getBoundingClientRect().top + scrollY - 72) / height())) })),
        scrollTo: go,
        step: direction => scrollBy({ top: direction * innerHeight * 0.85,
          behavior: matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth' }),
        reveal(start, end, quote) { const r = locate(start, end, quote);
          if (r) scrollTo(0, r.getBoundingClientRect().top + scrollY - innerHeight / 3); },
        highlight(items) {
          CSS.highlights.clear(); shown = [];
          const groups = {};
          for (const item of items) { const range = locate(item.start, item.end, item.quote); if (!range) continue;
            shown.push({ id: item.id, range }); (groups[item.kind] ??= []).push(range); }
          for (const kind in groups) CSS.highlights.set('rd-' + kind, new Highlight(...groups[kind]));
        }
      };
    })();
    """
}

// WKUserContentController keeps its handlers alive, which would otherwise keep the engine alive too.
private final class WeakHandler: NSObject, WKScriptMessageHandler {
    private weak var target: (any WKScriptMessageHandler)?
    init(_ target: any WKScriptMessageHandler) { self.target = target }
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(controller, didReceive: message)
    }
}

private struct ExternalLinks: WebPage.NavigationDeciding {
    mutating func decidePolicy(
        for action: WebPage.NavigationAction, preferences: inout WebPage.NavigationPreferences
    ) async -> WKNavigationActionPolicy {
        guard let url = action.request.url, url.scheme != "about" else { return .allow }
        if action.navigationType == .linkActivated, ["http", "https", "mailto"].contains(url.scheme) {
            #if os(macOS)
            NSWorkspace.shared.open(url)
            #else
            await UIApplication.shared.open(url)
            #endif
        }
        return .cancel
    }
}
