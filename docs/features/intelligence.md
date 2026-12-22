# Intelligence

**Readora Intelligence — bring-your-own-key AI.** An optional subsystem.

| | |
|---|---|
| Roadmap | [Phase 6](../product/roadmap.md#phase-6--readora-intelligence) |
| MVP | Should have: AI provider configuration, book summaries. Later: advanced RAG. |
| Code | `Shared/AI/`, `Features/Intelligence/` |
| Decision | [ADR-0003](../decisions/0003-byok-ai.md) |

Users bring their own API keys and pay their AI provider directly. Readora does not require a Readora AI subscription.

## Providers

The MVP ships the Claude adapter only, behind the `AIProvider` protocol, with no router or cost tracking ([ADR-0012](../decisions/0012-mvp-simplifications.md)).

Planned:

1. Anthropic Claude API.
2. OpenAI API.
3. Google Gemini API.

Future:

- Ollama.
- LM Studio.
- OpenRouter.
- Custom OpenAI-compatible endpoints.

### Consumer subscriptions are not API access

A ChatGPT Plus, Claude Pro or Gemini consumer subscription does not include API credits. Users need API access and billing with their chosen provider. The settings screen must say this clearly.

## AI settings

- Add a provider.
- Enter an API key.
- Test the connection.
- Fetch available models.
- Select a default model.
- Configure models per task.
- Disconnect a provider.
- Replace an API key.
- View estimated usage and cost.

Multiple providers can be configured at once. Example:

| Task | Provider |
|---|---|
| Book summaries | Claude |
| Quick explanations | OpenAI |
| Flashcards | Gemini |

## Architecture

A provider abstraction, with one adapter per provider:

| Type | Responsibility |
|---|---|
| `AIProvider` | Protocol each provider adapter implements |
| `AIModel` | A model offered by a provider |
| `AIRequest` | A provider-independent request |
| `AIResponse` | A provider-independent response, including streamed output |
| `AIProviderRouter` | Picks the provider and model for a task |
| `AIContextManager` | Builds the context sent with a request |
| `APIKeychainManager` | Reads and writes keys in Keychain |
| `AIUsageTracker` | Records usage and estimated cost |

AI providers stay independent of individual features ([architectural rules](../architecture/overview.md#architectural-rules)).

## AI features

- Summarize a book.
- Summarize a chapter.
- Explain selected paragraphs.
- Simplify complex concepts.
- Explain technical terms.
- Generate flashcards.
- Generate quizzes.
- Translate passages.
- Extract important concepts.
- Compare documents.
- Ask questions about a book.
- Search knowledge across the library.

## Document intelligence

**Never send entire books or PDFs to an AI model by default.** Instead:

1. Extract document text locally.
2. Split the text into meaningful chunks.
3. Index the chunks locally.
4. Retrieve the passages relevant to the user's question.
5. Send only the necessary context to the selected provider.
6. Include references to the original pages or chapters.

This is the foundation for local retrieval-augmented generation (RAG).

## Security requirements

See [Security and privacy — API keys and AI](../architecture/security-privacy.md#api-keys-and-ai). In short: keys only in Keychain, never logged or uploaded; document sharing is always explicit; AI can be disabled completely; requests support cancellation and provider errors.

## Related

- [Search](../architecture/search.md)
- [Highlights](highlights.md): "Ask AI" from the selection toolbar.
