# 0004. Markdown as the portable content format

- **Status:** Accepted
- **Date:** 2026-12-10

## Context

User-written content (book chapters, journal entries, notes) must stay readable without Readora, sync as plain files, and survive future editor changes.

## Decision

Store user-written text as Markdown files. Store structured metadata as JSON. Every document carries an explicit format version.

## Consequences

- Content opens in any text editor and diffs cleanly.
- Rich features that Markdown cannot express (for example colours or complex layouts) need a documented extension or must wait.
- The format version lets future editors migrate older books instead of breaking them.

## Alternatives considered

- **Rich text (RTF, attributed strings):** richer formatting, but poor portability and noisy sync conflicts.
- **A database-only format:** fast, but the user cannot see or keep their files.
