import XCTest

final class ClaudeProviderTests: XCTestCase {
    func testParsesStreamEvents() throws {
        XCTAssertEqual(try ClaudeProvider.parse(#"{"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"Hi"}}"#), .event(.text("Hi")))
        XCTAssertEqual(try ClaudeProvider.parse(#"{"type":"content_block_delta","delta":{"type":"thinking_delta","thinking":"x"}}"#), .ignored)
        XCTAssertEqual(try ClaudeProvider.parse(#"{"type":"message_delta","delta":{"stop_reason":"max_tokens"}}"#), .event(.truncated))
        XCTAssertEqual(try ClaudeProvider.parse(#"{"type":"message_stop"}"#), .done)
        XCTAssertEqual(try ClaudeProvider.parse(#"{"type":"something_new"}"#), .ignored)
    }

    func testRefusalAndErrorsThrow() {
        XCTAssertThrowsError(try ClaudeProvider.parse(#"{"type":"message_delta","delta":{"stop_reason":"refusal"}}"#)) {
            XCTAssertEqual($0 as? AIError, .declined)
        }
        XCTAssertThrowsError(try ClaudeProvider.parse(#"{"type":"error","error":{"type":"overloaded_error","message":"m"}}"#)) {
            XCTAssertEqual($0 as? AIError, .overloaded)
        }
    }

    func testRequestCarriesKeyOnlyInHeader() throws {
        let request = try ClaudeProvider(key: "secret").messageRequest(.init(model: "claude-opus-5-6", instructions: "i", content: "c"))
        XCTAssertEqual(request.value(forHTTPHeaderField: "x-api-key"), "secret")
        let body = String(decoding: try XCTUnwrap(request.httpBody), as: UTF8.self)
        XCTAssertFalse(body.contains("secret"))
        XCTAssertTrue(body.contains("\"stream\":true"))
    }
}
