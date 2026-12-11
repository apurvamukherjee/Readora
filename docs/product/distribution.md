# Distribution

How Readora is priced and installed during development and beta.

## Free during development and beta

Readora stays free during:

1. Development.
2. Internal testing.
3. Private testing.
4. Public beta testing.

There will be:

- No subscription system.
- No payment integration.
- No licensing restrictions.
- No artificial feature gating.
- No monetization implementation.

Users may still pay their AI providers directly for API usage. See [Intelligence](../features/intelligence.md).

## Development installation

Use Xcode with a free Apple Account and Personal Team to build the iOS app and install it on a registered personal device.

Free provisioning has limits. Development signatures expire after a short period (7 days for a free Personal Team), so the app must be rebuilt and reinstalled periodically.

A free Personal Team also cannot use iCloud capabilities (ubiquity containers, CloudKit). That is why sync uses a user-selected iCloud Drive folder. See [ADR-0002](../decisions/0002-user-selected-icloud-folder.md).

Normal App Store distribution will eventually need a paid Apple Developer Program membership.

## Related

- [Sync prototype](../engineering/sync-prototype.md): checks that folder authorization survives the 7-day re-sign.
