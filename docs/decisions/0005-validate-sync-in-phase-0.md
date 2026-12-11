# 0005. Validate iCloud folder sync in Phase 0

- **Status:** Accepted
- **Date:** 2026-12-10

## Context

The original roadmap put synchronization in Phase 4. But the whole storage architecture rests on [ADR-0002](0002-user-selected-icloud-folder.md), and how a user-selected iCloud Drive folder behaves on iOS (bookmark lifetime, download behaviour, change detection, conflicts) is the project's biggest technical unknown.

## Decision

Build a small throwaway folder-access prototype in Phase 0 and run it on a physical Mac and iPhone before building features. See [Sync prototype](../engineering/sync-prototype.md) for the tests and pass/fail criteria.

## Consequences

- The storage design is confirmed or changed before phases 1–3 build on it.
- Phase 0 needs physical devices, not only simulators.
- Phase 4 still exists. It turns the proven approach into the production sync engine and its interface.

## Alternatives considered

- **Keep sync in Phase 4:** risks discovering, after three phases, that the storage design does not work on iOS.
