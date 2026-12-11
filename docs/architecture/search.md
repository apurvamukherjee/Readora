# Search

Local full-text search across the whole library, with no external service.

## Approach

Use SQLite FTS5 for full-text indexing.

**The index is disposable.** It must always be rebuildable from the underlying documents, like every other local cache (see [Storage and sync](storage-and-sync.md#local-persistence)).

## Indexed content

- Book titles.
- Authors.
- Chapters.
- Markdown content.
- Notes.
- Journal entries.
- Highlights.
- Annotations.

## Future improvements

- Semantic search.
- Local embeddings.
- Related concepts.
- Cross-book discovery.
- AI-assisted library search.

> **Open proposal:** [ADR-0008](../decisions/0008-files-as-truth-sqlite-cache.md) would make this SQLite database the only local cache, replacing SwiftData.

## Related

- [Highlights — knowledge collection](../features/highlights.md#knowledge-collection)
- Roadmap: [Phase 5](../product/roadmap.md#phase-5--highlights-and-knowledge)
