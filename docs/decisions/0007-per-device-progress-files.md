# 0007. Reading progress in per-device files

- **Status:** Proposed
- **Date:** 2026-12-10

## Context

Reading progress changes every page turn, often on both devices for the same book. If progress lives in `manifest.json`, it conflicts both with itself and with metadata edits (title, tags, status) made on the other device.

## Decision

Each device writes its own progress file: `Books/<uuid>/progress-<deviceID>.json`, containing position, the timestamp, and the format version. On read, Readora takes the most recent position across all progress files for that book.

## Consequences

- Progress never conflicts: each file has only one writer.
- "Continue reading" on the other device jumps to the latest position.
- A few small extra files per book. Files from retired devices can be pruned after a period.
- Clocks must be roughly correct across devices. Device clocks are network-synced, so this is acceptable.

## Docs to update if accepted

- [Storage and sync](../architecture/storage-and-sync.md)
- [Reader](../features/reader.md)

## Alternatives considered

- **Progress in the manifest, with conflict handling:** more code for data where "latest wins" is always the right answer.
