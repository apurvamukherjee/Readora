import XCTest

final class CoordinatedFilesTests: XCTestCase {
    func testWriteThenReadRoundTrips() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID()).md")
        defer { try? FileManager.default.removeItem(at: url) }
        try CoordinatedFiles.write(Data("hello".utf8), to: url)
        XCTAssertEqual(try CoordinatedFiles.read(url), Data("hello".utf8))
    }

    func testReadMissingFileThrows() {
        XCTAssertThrowsError(try CoordinatedFiles.read(URL(filePath: "/nonexistent/\(UUID())")))
    }
}
