# Book Studio

**Module 4 — Personal Book Studio.** Users create their own books from scratch.

| | |
|---|---|
| Roadmap | [Phase 3](../product/roadmap.md#phase-3--writing-workspace) |
| MVP | Must have: basic book creation. Should have: Markdown editor, export. |
| Code | `Features/BookEditor/` |

## Features

- Create multiple books.
- Add unlimited chapters (limited only by available storage).
- Reorder chapters.
- Drag and drop sections.
- Chapter navigation.
- Word count.
- Character count.
- Estimated reading time.
- Autosave.
- Writing goals.
- Version history.
- Custom covers.
- Draft and completed status.
- Export to Markdown.
- Export to PDF.

## Writing tools

- Markdown editing.
- Rich formatting.
- Headings.
- Lists.
- Quotes.
- Code blocks.
- Images.
- Find and replace.
- Undo and redo.
- Focus mode.
- Typewriter mode.
- Outline mode.
- Writing templates.

## Content format

Markdown is the initial portable content format ([ADR-0004](../decisions/0004-markdown-portable-format.md)).

The document format is versioned so future editor improvements do not break older books.

> **Open proposals:**
> - [ADR-0011](../decisions/0011-unified-document-type.md): chapters, notes and journal entries share one document type and one editor.
> - [ADR-0012](../decisions/0012-mvp-simplifications.md): a plain `TextEditor` for the MVP; rich editing, typewriter and outline modes later.

## Related

- [Notes](notes.md): notes can become chapters or merge into books.
- [Storage and sync](../architecture/storage-and-sync.md): `Books/<uuid>/chapters/`.
