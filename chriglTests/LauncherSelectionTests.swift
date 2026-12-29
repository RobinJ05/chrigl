import XCTest
@testable import chrigl

final class LauncherSelectionTests: XCTestCase {
    private let alpha = LauncherRow.application(ApplicationTestSupport.makeRecord("Alpha"))
    private let beta = LauncherRow.application(ApplicationTestSupport.makeRecord("Beta"))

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
        let gamma = LauncherRow.application(ApplicationTestSupport.makeRecord("Gamma"))
        XCTAssertEqual(LauncherSelection.resolvedIndex(in: [alpha, beta], selectedID: gamma.id), 0)
    }

    func testActivationUsesSelectedRowByID() {
        XCTAssertEqual(
            LauncherSelection.selectedRow(in: [alpha, beta], selectedID: beta.id)?.id,
            beta.id
        )
        XCTAssertEqual(
            LauncherSelection.selectedRow(in: [alpha, beta], selectedID: nil)?.id,
            alpha.id
        )
        XCTAssertNil(LauncherSelection.selectedRow(in: [], selectedID: nil))
    }

    func testActivationFollowsSelectedAppWhenResultsReorder() {
        XCTAssertEqual(
            LauncherSelection.selectedRow(in: [beta, alpha], selectedID: beta.id)?.id,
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
        let gamma = LauncherRow.application(ApplicationTestSupport.makeRecord("Gamma"))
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

    func testSetupRowIsTheFirstSelectableRow() {
        let setup = LauncherRow.setup()
        let rows = [setup, alpha]

        XCTAssertEqual(
            LauncherSelection.selectedRow(in: rows, selectedID: nil)?.id,
            setup.id
        )
        XCTAssertEqual(
            LauncherSelection.selectedRow(in: rows, selectedID: nil)?.kind,
            .setup
        )
    }

    func testMovingFromSetupReachesTheFirstApplication() {
        let setup = LauncherRow.setup()
        let rows = [setup, alpha, beta]

        XCTAssertEqual(
            LauncherSelection.indexAfterMoving(in: rows, selectedID: nil, by: 1),
            1
        )
        XCTAssertEqual(
            LauncherSelection.indexAfterMoving(in: rows, selectedID: setup.id, by: 1),
            1
        )
    }

    func testSettingRowIDIsDistinctFromApplicationRows() {
        let setting = LauncherRow.setting(.launchAtLogin)

        XCTAssertNotEqual(setting.id, alpha.id)
        XCTAssertEqual(
            LauncherSelection.selectedRow(in: [setting, alpha], selectedID: setting.id)?.kind,
            .setting(.launchAtLogin)
        )
    }

    @MainActor
    func testNavigationStateAdvancesAcrossConsecutiveMoves() {
        let gamma = LauncherRow.application(ApplicationTestSupport.makeRecord("Gamma"))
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
