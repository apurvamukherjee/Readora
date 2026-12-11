# Reader

**Module 2 — Reading engine.** One of the most important parts of Readora.

| | |
|---|---|
| Roadmap | [Phase 2](../product/roadmap.md#phase-2--reading-experience) |
| MVP | Must have: PDF reading, Markdown reading, reading progress, bookmarks. |
| Code | `Features/Reader/` |

## PDF reader

Built on PDFKit.

- Single-page mode.
- Continuous scrolling.
- Zoom controls.
- Fit to width.
- Page navigation.
- Table of contents.
- Text selection.
- Search within the document.
- Bookmarks.
- Highlights.
- Annotations.
- Reading progress.
- Last-opened position.
- Dark reading interface.
- Two-page spread on Mac.
- Full-screen reading.

Original PDF files are never modified destructively. See [Storage and sync](../architecture/storage-and-sync.md#file-format-rules).

## Markdown reader

Parsed with swift-markdown. Supports:

- Headings.
- Paragraphs.
- Bold and italic.
- Lists.
- Links.
- Images.
- Tables.
- Blockquotes.
- Code blocks.
- Inline code.
- Dividers.
- Automatic table of contents.

Markdown is rendered as beautifully formatted reading content, never shown as raw source text.

> **Open proposal:** [ADR-0010](../decisions/0010-markdown-html-webview.md) would render Markdown as HTML in a `WKWebView` styled with CSS, instead of a native SwiftUI renderer.

## Reading preferences

Themes:

- Paper.
- Sepia.
- Ivory.
- Dark.
- Black.

Typography and layout:

- Font selection.
- Font size.
- Line spacing.
- Reading width.
- Paragraph spacing.

### Reading profiles

Saved combinations of the preferences above. Suggested:

- Academic.
- Novel.
- Technical.
- Night.

## Additional reading features

- Distraction-free mode.
- Focus mode.
- Auto-scroll.
- Reading ruler.
- Two-document split reading.
- Reading timer.
- Estimated completion time.
- Text-to-speech (AVFoundation).

> **Open proposal:** [ADR-0007](../decisions/0007-per-device-progress-files.md) would store reading progress in one file per device.

## Related

- [Highlights](highlights.md): the selection toolbar appears in the reader.
- [Design system](../design/design-system.md): reading typography and glass rules.
