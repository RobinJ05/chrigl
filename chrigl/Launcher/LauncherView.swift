import AppKit
import Observation
import SwiftUI

/// Connects `ApplicationCatalog` to the pure `LauncherSurface`: owns the query,
/// resolves the selected row and triggers launches.
struct LauncherView: View {
    let catalog: ApplicationCatalog
    let onDismiss: () -> Void
    let onHeightChange: (CGFloat) -> Void

    @State private var query = ""
    @State private var navigation = LauncherNavigationState()

    var body: some View {
        let results = catalog.search(query)
        let selectedIndex = LauncherSelection.resolvedIndex(
            in: results,
            selectedID: navigation.selectedID
        )

        LauncherSurface(
            query: $query,
            results: results,
            selectedIndex: selectedIndex,
            isRefreshing: catalog.isRefreshing,
            onMove: { delta in
                navigation.move(in: results, by: delta)
            },
            onSelect: { index in
                guard results.indices.contains(index) else { return }
                navigation.selectedID = results[index].id
            },
            onActivate: { index in
                guard results.indices.contains(index) else { return }
                let application = results[index]
                // Unstructured on purpose: the panel dismisses immediately and
                // the launch has to keep running after the view is gone.
                Task { try? await catalog.launch(application) }
                onDismiss()
            },
            onDismiss: onDismiss
        )
        .onChange(of: query) { _, _ in
            // New input always starts again at the first, automatically selected row.
            navigation.selectedID = nil
        }
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.height
        } action: { height in
            onHeightChange(height)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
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
