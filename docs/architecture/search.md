# Search

Local full-text search across the whole library, with no external service.

## Approach

**MVP:** a simple in-memory search over titles, authors, tags, notes, journal entries, chapters and highlights. The text of imported books is searched from inside the reader.

**Later:** SQLite FTS5 for full-text indexing ([ADR-0008](../decisions/0008-files-as-truth-sqlite-cache.md)).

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

## Related

- [Highlights — knowledge collection](../features/highlights.md#knowledge-collection)
- Roadmap: [Phase 5](../product/roadmap.md#phase-5--highlights-and-knowledge)
