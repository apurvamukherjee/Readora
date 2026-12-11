# 0003. Bring-your-own-key AI

- **Status:** Accepted
- **Date:** 2026-12-10

## Context

Readora offers AI features (summaries, explanations, questions about a book) but has no backend and no payments during development and beta.

## Decision

Users enter their own API keys for Anthropic, OpenAI or Google Gemini. Readora calls the provider directly from the device. Keys are stored only in Keychain. AI is optional and can be disabled completely.

## Consequences

- No Readora AI subscription or server costs. Users pay their provider directly.
- Users must understand that consumer subscriptions (ChatGPT Plus, Claude Pro, Gemini) do not include API access. The settings screen must say so.
- Each provider needs an adapter, and providers change their APIs over time.
- Document content leaves the device only when the user asks. See [Security and privacy](../architecture/security-privacy.md#api-keys-and-ai).

## Alternatives considered

- **Readora-hosted AI proxy:** needs a backend, accounts and billing, all of which are [non-goals](../product/scope.md#non-goals-for-the-initial-release).
- **On-device models only:** private, but not capable enough yet for book-length summarization. Local providers (Ollama, LM Studio) remain on the roadmap.
