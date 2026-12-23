import XCTest
@testable import chrigl

@MainActor
final class LauncherSessionTests: XCTestCase {
    @MainActor
    private final class FakePasteboard: PasteboardWriting {
        private(set) var writes: [String] = []

        func write(_ string: String) {
            writes.append(string)
        }
    }

    func testCopyIfAvailableWritesCurrentPayload() {
        let pasteboard = FakePasteboard()
        let session = LauncherSession(pasteboard: pasteboard)
        defer { session.reset() }

        session.setCopyPayload("1000")

        XCTAssertTrue(session.copyIfAvailable())
        XCTAssertEqual(pasteboard.writes, ["1000"])
        XCTAssertTrue(session.copied)
    }

    func testCopyIfAvailableWithoutPayloadDoesNothing() {
        let pasteboard = FakePasteboard()
        let session = LauncherSession(pasteboard: pasteboard)

        XCTAssertFalse(session.copyIfAvailable())
        XCTAssertTrue(pasteboard.writes.isEmpty)
        XCTAssertFalse(session.copied)
    }

    func testChangingPayloadClearsCopiedFeedback() {
        let pasteboard = FakePasteboard()
        let session = LauncherSession(pasteboard: pasteboard)
        defer { session.reset() }

        session.setCopyPayload("1000")
        XCTAssertTrue(session.copyIfAvailable())
        XCTAssertTrue(session.copied)

        session.setCopyPayload("2000")
        XCTAssertFalse(session.copied)
        XCTAssertEqual(session.copyPayload, "2000")
    }

    func testSettingTheSamePayloadKeepsCopiedFeedback() {
        let pasteboard = FakePasteboard()
        let session = LauncherSession(pasteboard: pasteboard)
        defer { session.reset() }

        session.setCopyPayload("1000")
        XCTAssertTrue(session.copyIfAvailable())
        session.setCopyPayload("1000")

        XCTAssertTrue(session.copied)
    }

    func testDirectCopyAndReset() {
        let pasteboard = FakePasteboard()
        let session = LauncherSession(pasteboard: pasteboard)

        session.copy("42")
        XCTAssertEqual(pasteboard.writes, ["42"])
        XCTAssertTrue(session.copied)

        session.reset()
        XCTAssertFalse(session.copied)
        XCTAssertNil(session.copyPayload)
        XCTAssertFalse(session.copyIfAvailable())
    }
}
