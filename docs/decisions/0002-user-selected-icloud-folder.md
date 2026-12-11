# 0002. Sync through a user-selected iCloud Drive folder

- **Status:** Accepted, pending the [sync prototype](../engineering/sync-prototype.md)
- **Date:** 2026-12-10

## Context

Readora must sync documents, progress and notes between Mac and iPhone with no Readora account and no Readora server. Development uses a free Apple Account (Personal Team), which cannot enable iCloud capabilities: no ubiquity container and no CloudKit.

## Decision

The library lives as ordinary files in a folder the user picks inside iCloud Drive. Each device authorizes the same folder through the system picker and keeps a bookmark to it. iCloud Drive moves the files between devices.

No CloudKit, Supabase, Firebase or custom backend.

## Consequences

- Works with free signing. No server to run or pay for.
- The user's library is a normal folder they can browse, back up and keep without Readora.
- Readora gets no live change notices on iOS for this folder (`NSMetadataQuery` only covers the app's own container). It must rescan.
- Files may appear in the folder before they are downloaded. Every read must be coordinated and check download status.
- Background behaviour and authorization lifetime differ between macOS and iOS and must be proven on devices.
- Moving to a ubiquity container later, with a paid membership, should only change how the root folder URL is obtained, as long as nothing else depends on how the folder was chosen.

## Alternatives considered

- **App ubiquity container:** best iCloud integration (live change notices, managed downloads), but needs a paid Developer Program membership.
- **CloudKit:** needs a paid membership and a container, and puts data in a database the user cannot browse as files.
- **Supabase / Firebase / own backend:** needs accounts and a server, against the "no unnecessary accounts" principle.
