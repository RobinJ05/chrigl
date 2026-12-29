import Foundation

/// Pure routing of a query into the launcher's mutually exclusive content and
/// the selectable list shown under it. Kept free of SwiftUI so precedence
/// rules — especially the settings namespace — can be unit-tested.
nonisolated struct LauncherPresentation: Equatable, Sendable {
    let content: LauncherContent
    let list: LauncherList
    let copyPayload: String?

    static func resolve(
        query: String,
        applications: [InstalledApplication],
        hasEnteredSettings: Bool,
        showsCard: Bool,
        conversions: ConversionEngine,
        calculations: CalculationEngine
    ) -> LauncherPresentation {
        let settingsQuery = SettingsQuery.parse(query)
        if settingsQuery != .notSettings {
            return LauncherPresentation(
                content: .applications([]),
                list: LauncherListBuilder.settings(
                    matching: SettingsSearch.search(settingsQuery),
                    showsCard: showsCard
                ),
                copyPayload: nil
            )
        }

        switch conversions.evaluate(query) {
        case let .result(value):
            return LauncherPresentation(
                content: .conversion(value),
                list: LauncherList(),
                copyPayload: value.copyText
            )
        case let .failure(failure):
            return LauncherPresentation(
                content: .conversionFailure(failure),
                list: LauncherList(),
                copyPayload: nil
            )
        case .notConversion:
            break
        }

        switch calculations.evaluate(query) {
        case .notCalculation:
            return LauncherPresentation(
                content: .applications(applications),
                list: LauncherListBuilder.idle(
                    query: query,
                    applications: applications,
                    hasEnteredSettings: hasEnteredSettings
                ),
                copyPayload: nil
            )
        case let .result(value):
            return LauncherPresentation(
                content: .calculation(value),
                list: LauncherList(),
                copyPayload: value.copyText
            )
        case let .failure(failure):
            return LauncherPresentation(
                content: .calculationFailure(failure),
                list: LauncherList(),
                copyPayload: nil
            )
        }
    }
}

/// What Escape should do for the current query: clear the search while there
/// is text, dismiss the launcher once the search is empty.
nonisolated enum LauncherEscape {
    enum Effect: Equatable, Sendable {
        case clear
        case dismiss
    }

    static func effect(for query: String) -> Effect {
        query.isEmpty ? .dismiss : .clear
    }
}
