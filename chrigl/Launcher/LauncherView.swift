import AppKit
import Observation
import SwiftUI

/// Connects `ApplicationCatalog` and `CalculationEngine` to the pure
/// `LauncherSurface`: owns the query, resolves the selected row, and triggers
/// launches or copies.
struct LauncherView: View {
    let catalog: ApplicationCatalog
    let calculations: CalculationEngine
    let conversions: ConversionEngine
    let session: LauncherSession
    let onDismiss: () -> Void
    let onHeightChange: (CGFloat) -> Void

    @State private var query = ""
    @State private var navigation = LauncherNavigationState()

    var body: some View {
        let presentation = presentation(for: query)
        let applications = presentation.applications
        let selectedIndex = LauncherSelection.resolvedIndex(
            in: applications,
            selectedID: navigation.selectedID
        )

        LauncherSurface(
            query: $query,
            content: presentation.content,
            selectedIndex: selectedIndex,
            isRefreshing: catalog.isRefreshing,
            copied: session.copied,
            onMove: { delta in
                navigation.move(in: applications, by: delta)
            },
            onSelect: { index in
                guard applications.indices.contains(index) else { return }
                navigation.selectedID = applications[index].id
            },
            onActivate: { application in
                launch(application)
            },
            onSubmit: {
                activate(
                    content: presentation.content,
                    applications: applications
                )
            },
            onDismiss: onDismiss
        )
        .onChange(of: query) { _, _ in
            // New input always starts again at the first, automatically selected row.
            navigation.selectedID = nil
        }
        .onChange(of: presentation.copyPayload, initial: true) { _, payload in
            session.setCopyPayload(payload)
        }
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.height
        } action: { height in
            onHeightChange(height)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func presentation(for query: String) -> LauncherPresentation {
        switch conversions.evaluate(query) {
        case let .result(value):
            return LauncherPresentation(
                content: .conversion(value),
                applications: [],
                copyPayload: value.copyText
            )
        case let .failure(failure):
            return LauncherPresentation(
                content: .conversionFailure(failure),
                applications: [],
                copyPayload: nil
            )
        case .notConversion:
            break
        }

        switch calculations.evaluate(query) {
        case .notCalculation:
            let applications = catalog.search(query)
            return LauncherPresentation(
                content: .applications(applications),
                applications: applications,
                copyPayload: nil
            )
        case let .result(value):
            return LauncherPresentation(
                content: .calculation(value),
                applications: [],
                copyPayload: value.copyText
            )
        case let .failure(failure):
            return LauncherPresentation(
                content: .calculationFailure(failure),
                applications: [],
                copyPayload: nil
            )
        }
    }

    private func activate(
        content: LauncherContent,
        applications: [InstalledApplication]
    ) {
        switch content {
        case .applications:
            guard let application = LauncherSelection.selectedApplication(
                in: applications,
                selectedID: navigation.selectedID
            ) else {
                return
            }
            launch(application)

        case let .calculation(value):
            session.copy(value.copyText)
            onDismiss()

        case let .conversion(value):
            session.copy(value.copyText)
            onDismiss()

        case .calculationFailure, .conversionFailure:
            break
        }
    }

    private func launch(_ application: InstalledApplication) {
        // Unstructured on purpose: the panel dismisses immediately and the
        // launch has to keep running after the view is gone.
        Task { try? await catalog.launch(application) }
        onDismiss()
    }
}

private struct LauncherPresentation {
    let content: LauncherContent
    let applications: [InstalledApplication]
    let copyPayload: String?
}

/// Owns the keyboard cursor. Keeping it in an observable reference type means
/// a burst of repeat-key events always reads the latest selection, even before
/// SwiftUI has rebuilt the view body between events.
@MainActor
@Observable
final class LauncherNavigationState {
    var selectedID: InstalledApplication.ID?

    func move(in results: [InstalledApplication], by delta: Int) {
        guard let nextIndex = LauncherSelection.indexAfterMoving(
            in: results,
            selectedID: selectedID,
            by: delta
        ) else {
            return
        }
        selectedID = results[nextIndex].id
    }
}

/// Resolves which row is selected. An explicit selection survives result
/// updates while its application is still listed; otherwise the first row wins.
nonisolated enum LauncherSelection {
    static func resolvedIndex(
        in results: [InstalledApplication],
        selectedID: InstalledApplication.ID?
    ) -> Int? {
        guard !results.isEmpty else { return nil }
        guard let selectedID,
              let index = results.firstIndex(where: { $0.id == selectedID })
        else {
            return 0
        }
        return index
    }

    /// The application activation should launch: the explicitly selected one,
    /// or the first row when there is no selection yet.
    static func selectedApplication(
        in results: [InstalledApplication],
        selectedID: InstalledApplication.ID?
    ) -> InstalledApplication? {
        guard let index = resolvedIndex(in: results, selectedID: selectedID) else {
            return nil
        }
        return results[index]
    }

    /// The row reached by moving from the current selection, clamped to the list.
    static func indexAfterMoving(
        in results: [InstalledApplication],
        selectedID: InstalledApplication.ID?,
        by delta: Int
    ) -> Int? {
        guard let current = resolvedIndex(in: results, selectedID: selectedID) else {
            return nil
        }
        return min(max(current + delta, 0), results.count - 1)
    }
}
