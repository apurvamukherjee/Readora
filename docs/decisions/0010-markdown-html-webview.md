# 0010. Render Markdown as HTML in WKWebView

- **Status:** Accepted
- **Date:** 2026-12-10

## Context

swift-markdown parses Markdown into a syntax tree but does not display it. A native SwiftUI renderer means writing a view for every node type: tables, nested lists, code blocks, images, blockquotes. On top of that comes text selection across blocks, find-in-page, five themes and adjustable typography. SwiftUI `Text` cannot select across separate views, which the [highlight](../features/highlights.md) toolbar needs.

## Decision

Convert Markdown to HTML (swift-markdown's parser with Readora's own `MarkdownRenderer`) and display it in a `WKWebView`. Themes and reading preferences become CSS variables.

## Consequences

- Tables, code blocks, images, cross-paragraph selection and find-in-page come built in.
- Themes and typography preferences become a small stylesheet.
- Markdown highlights are anchored with JavaScript selection ranges, stored as text offsets in the sidecar highlight file.
- A web view is heavier than native text, which matters for very long documents. Measure it.
- The swift-markdown dependency costs roughly 1 MB (estimate, not measured). Alternative: cmark-gfm alone. Its `HTMLFormatter` is not used: release 0.9.0 does not escape text, so `a < b` breaks the page. `MarkdownRenderer` escapes everything, shows raw HTML as text, and allows only http, https and mailto links.

## Docs updated

- [Reader — Markdown reader](../features/reader.md#markdown-reader)
- [Architecture overview — stack](../architecture/overview.md#technology-stack)

## Alternatives considered

- **Native SwiftUI renderer (current spec):** best platform feel, but weeks of work before it matches what HTML gives for free, and cross-block selection is hard.
- **`AttributedString(markdown:)`:** inline formatting only, with no tables or code blocks.
