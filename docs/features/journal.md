# Journal

**Module 5 — Daily journal.** A personal daily writing space.

| | |
|---|---|
| Roadmap | [Phase 3](../product/roadmap.md#phase-3--writing-workspace) |
| MVP | Must have: basic journal. |
| Code | `Features/Journal/` |

## Features

- One entry per day by default.
- Calendar view.
- Daily writing.
- Search entries.
- Attach images.
- Link entries to books.
- Link entries to highlights.
- Writing streaks.
- Weekly and monthly recaps (later).

Entries use Markdown or another portable text format ([ADR-0004](../decisions/0004-markdown-portable-format.md)), stored under `Journal/<year>/`.

Mood and energy tracking stay optional.

Stored as `Journal/<year>/<yyyy-mm-dd>.md`, in the document format shared by notes, journal entries and chapters ([ADR-0011](../decisions/0011-unified-document-type.md)).

## Related

- [Notes](notes.md)
- [Highlights](highlights.md)
- [Search](../architecture/search.md): journal entries are indexed.
