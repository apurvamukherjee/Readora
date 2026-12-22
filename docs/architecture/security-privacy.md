# Security and privacy

How Readora protects user data, API keys and documents, and how users back up and recover their library.

Readora must not collect unnecessary user information.

## Data ownership

- User documents stay accessible as normal files.
- Local data stays portable.
- No mandatory Readora account.
- No mandatory analytics.
- No document uploads to an external server by default.

## API keys and AI

- Store API keys **only** in Keychain Services.
- Never store API keys in a database or in the library folder.
- Never write keys to plaintext files.
- Never log secrets.
- Never upload keys to a Readora server.
- Document contents stay local unless the user asks for external processing.
- Every AI request must show what content will be sent.
- Sending a document is always an explicit user action.
- Users can disable AI completely.
- Support cancellation and handle provider errors.

See [Intelligence](../features/intelligence.md) for the AI subsystem.

## Backup and recovery

Implement:

- Manual library export (a zip of the library folder).
- Portable backup archive.
- Restore from an unzipped backup. It adds missing files and never replaces existing ones.
- Document recovery.
- Sync conflict recovery.
- Rebuilding the database and index.

**iCloud Drive sync is not a backup.** A deletion or corruption on one device syncs to the other.

## Related

- [Storage and sync](storage-and-sync.md)
- [Vision — principles 3 and 6](../product/vision.md#product-principles)
