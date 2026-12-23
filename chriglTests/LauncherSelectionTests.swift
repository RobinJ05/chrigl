import XCTest
@testable import chrigl

final class LauncherSelectionTests: XCTestCase {
    private let alpha = ApplicationTestSupport.makeRecord("Alpha")
    private let beta = ApplicationTestSupport.makeRecord("Beta")

    func testEmptyResultsHaveNoSelection() {
        XCTAssertNil(LauncherSelection.resolvedIndex(in: [], selectedID: nil))
        XCTAssertNil(LauncherSelection.resolvedIndex(in: [], selectedID: alpha.id))
    }

    func testFirstRowIsSelectedByDefault() {
        XCTAssertEqual(LauncherSelection.resolvedIndex(in: [alpha, beta], selectedID: nil), 0)
    }

    func testExplicitSelectionIsKept() {
        XCTAssertEqual(LauncherSelection.resolvedIndex(in: [alpha, beta], selectedID: beta.id), 1)
    }

    func testStaleSelectionFallsBackToFirstRow() {
        let gamma = ApplicationTestSupport.makeRecord("Gamma")
        XCTAssertEqual(LauncherSelection.resolvedIndex(in: [alpha, beta], selectedID: gamma.id), 0)
    }

    func testActivationUsesSelectedApplicationByID() {
        XCTAssertEqual(
            LauncherSelection.selectedApplication(in: [alpha, beta], selectedID: beta.id)?.id,
            beta.id
        )
        XCTAssertEqual(
            LauncherSelection.selectedApplication(in: [alpha, beta], selectedID: nil)?.id,
            alpha.id
        )
        XCTAssertNil(LauncherSelection.selectedApplication(in: [], selectedID: nil))
    }

    func testActivationFollowsSelectedAppWhenResultsReorder() {
        XCTAssertEqual(
            LauncherSelection.selectedApplication(in: [beta, alpha], selectedID: beta.id)?.id,
            beta.id
        )
    }

    func testMovingSelectionStartsFromTheImplicitFirstRow() {
        XCTAssertEqual(
            LauncherSelection.indexAfterMoving(in: [alpha, beta], selectedID: nil, by: 1),
            1
        )
        XCTAssertEqual(
            LauncherSelection.indexAfterMoving(in: [alpha, beta], selectedID: nil, by: -1),
            0
        )
    }

    func testMovingSelectionClampsAtBothEnds() {
        let gamma = ApplicationTestSupport.makeRecord("Gamma")
        let results = [alpha, beta, gamma]

        XCTAssertEqual(
            LauncherSelection.indexAfterMoving(in: results, selectedID: gamma.id, by: 1),
            2
        )
        XCTAssertEqual(
            LauncherSelection.indexAfterMoving(in: results, selectedID: alpha.id, by: -1),
            0
        )
    }

    func testMovingSelectionInEmptyResultsHasNoIndex() {
        XCTAssertNil(LauncherSelection.indexAfterMoving(in: [], selectedID: nil, by: 1))
    }

    @MainActor
    func testNavigationStateAdvancesAcrossConsecutiveMoves() {
        let gamma = ApplicationTestSupport.makeRecord("Gamma")
        let results = [alpha, beta, gamma]
        let navigation = LauncherNavigationState()

        navigation.move(in: results, by: 1)
        XCTAssertEqual(navigation.selectedID, beta.id)

        navigation.move(in: results, by: 1)
        XCTAssertEqual(navigation.selectedID, gamma.id)

        navigation.move(in: results, by: 1)
        XCTAssertEqual(navigation.selectedID, gamma.id)

        navigation.move(in: results, by: -1)
        XCTAssertEqual(navigation.selectedID, beta.id)
    }
}
