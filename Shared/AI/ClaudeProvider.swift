import Foundation

struct ClaudeProvider: AIProvider {
    static let defaultModel = AIModel(id: "claude-opus-5-6", name: "Claude Opus 5.6")

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }()

    let key: String
    var session = URLSession(configuration: .ephemeral)

    func models() async throws -> [AIModel] {
        struct Page: Decodable {
            struct Model: Decodable { let id: String; let displayName: String }
            let data: [Model]
        }
        let (data, response) = try await session.data(for: request("models?limit=100"))
        try Self.check(response, body: data)
        return try Self.decoder.decode(Page.self, from: data).data.map { AIModel(id: $0.id, name: $0.displayName) }
    }

    func stream(_ request: AIRequest) -> AsyncThrowingStream<AIEvent, any Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let (bytes, response) = try await session.bytes(for: try messageRequest(request))
                    if (response as? HTTPURLResponse)?.statusCode != 200 {
                        var body = Data()
                        for try await byte in bytes.prefix(20_000) { body.append(byte) }
                        try Self.check(response, body: body)
                    }
                    var isComplete = false
                    for try await line in bytes.lines where line.hasPrefix("data:") {
                        switch try Self.parse(line.dropFirst(5)) {
                        case .event(let event): continuation.yield(event)
                        case .done: isComplete = true
                        case .ignored: break
                        }
                    }
                    guard isComplete else { throw AIError.interrupted }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    enum Parsed: Equatable { case event(AIEvent), done, ignored }

    static func parse(_ json: Substring) throws -> Parsed {
        struct Event: Decodable {
            struct Delta: Decodable { let type: String?; let text: String?; let stopReason: String? }
            struct Failure: Decodable { let type: String; let message: String }
            let type: String
            let delta: Delta?
            let error: Failure?
        }
        let event = try decoder.decode(Event.self, from: Data(json.utf8))
        switch event.type {
        case "content_block_delta":
            guard event.delta?.type == "text_delta", let text = event.delta?.text else { return .ignored }
            return .event(.text(text))
        case "message_delta":
            if event.delta?.stopReason == "refusal" { throw AIError.declined }
            if event.delta?.stopReason == "model_context_window_exceeded" { throw AIError.tooLong }
            return event.delta?.stopReason == "max_tokens" ? .event(.truncated) : .ignored
        case "message_stop":
            return .done
        case "error":
            if event.error?.type == "overloaded_error" { throw AIError.overloaded }
            throw AIError.provider(event.error?.message ?? "Claude reported an unknown error.")
        default:
            return .ignored
        }
    }

    func messageRequest(_ message: AIRequest) throws -> URLRequest {
        var body: [String: Any] = [
            "model": message.model,
            "max_tokens": 32_000,
            "stream": true,
            "system": message.instructions,
            "messages": [["role": "user", "content": message.content]]
        ]
        var request = request("messages")
        // Lets Anthropic retry a declined request on another model. Only sent for models known to accept it.
        if ["claude-opus-5", "claude-sonnet-5-5", "claude-sonnet-5-6", "claude-fable-5"].contains(where: message.model.hasPrefix) {
            body["fallbacks"] = "default"
            request.setValue("server-side-fallback-2026-07-01", forHTTPHeaderField: "anthropic-beta")
        }
        request.httpMethod = "POST"
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }

    private func request(_ path: String) -> URLRequest {
        guard let url = URL(string: "https://api.anthropic.com/v1/\(path)") else { preconditionFailure("Invalid API path") }
        var request = URLRequest(url: url, timeoutInterval: 300)
        request.setValue(key, forHTTPHeaderField: "x-api-key")
        request.setValue("2026-10-21", forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        return request
    }

    static func check(_ response: URLResponse, body: Data) throws {
        struct Failure: Decodable {
            struct Detail: Decodable { let message: String }
            let error: Detail
        }
        guard let status = (response as? HTTPURLResponse)?.statusCode, status != 200 else { return }
        switch status {
        case 401, 403: throw AIError.invalidKey
        case 413: throw AIError.tooLong
        case 429: throw AIError.rateLimited
        case 529: throw AIError.overloaded
        default:
            let message = (try? JSONDecoder().decode(Failure.self, from: body))?.error.message
            throw AIError.provider(message ?? "Claude returned an error (\(status)).")
        }
    }
}
