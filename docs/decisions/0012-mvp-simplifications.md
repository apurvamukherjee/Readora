# 0012. MVP simplifications: editor, inbox, AI, design system

- **Status:** Proposed
- **Date:** 2026-12-10

## Context

The [scope](../product/scope.md) says the first release prioritizes reliability over feature count. Several planned parts carry large build cost relative to what the MVP needs.

## Decision

| Area | Full plan | MVP proposal | Revisit when |
|---|---|---|---|
| Editor | TextKit 2 / NSTextView, rich formatting, typewriter and outline modes | SwiftUI `TextEditor` with a monospaced font, editing raw Markdown | Users write long-form books regularly |
| Inbox | Separate module | The library's Unread status plus an "Inbox" tag | Web articles or OCR sources are added |
| AI | Three providers, router, per-task models, usage and cost tracking | One provider adapter behind the `AIProvider` protocol, chosen in settings, no cost tracking | A second provider is requested |
| Design system | Component library | Colour and font tokens; shared components extracted when a second screen needs them | Components repeat across screens |

Cost tracking is left out because provider price tables change often and would display wrong numbers once they go stale.

## Consequences

- Much less code before the core reading and sync loop is proven.
- `AIProvider` stays a protocol, so more adapters can be added later without changing features.
- The editor is plainer than the vision until it is upgraded.

## Docs to update if accepted

- [Scope](../product/scope.md), [Book Studio](../features/book-studio.md), [Inbox](../features/inbox.md), [Intelligence](../features/intelligence.md), [Design system](../design/design-system.md)

## Alternatives considered

- **Full plan in the MVP:** more features, but later and less reliable.
