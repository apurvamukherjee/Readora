import Foundation

struct AIModel: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let name: String
}

struct AIRequest: Sendable {
    let model: String
    let instructions: String
    let content: String
}

enum AIEvent: Sendable, Equatable {
    case text(String)
    /// The reply stopped at the length limit.
    case truncated
}

protocol AIProvider: Sendable {
    func models() async throws -> [AIModel]
    func stream(_ request: AIRequest) -> AsyncThrowingStream<AIEvent, any Error>
}

enum AIError: LocalizedError, Equatable {
    case noKey, invalidKey, rateLimited, overloaded, tooLong, declined, interrupted
    case provider(String)

    var errorDescription: String? {
        switch self {
        case .noKey: "Add your Claude API key in Settings first."
        case .invalidKey: "Claude didn’t accept this API key. Check it in Settings."
        case .rateLimited: "You’ve reached your Claude API rate limit. Wait a moment, then try again."
        case .overloaded: "Claude is busy right now. Try again in a moment."
        case .tooLong: "That’s too much text for one request. Choose a smaller range."
        case .declined: "Claude declined to answer this request."
        case .interrupted: "The connection ended before the answer was complete."
        case .provider(let message): message
        }
    }
}
