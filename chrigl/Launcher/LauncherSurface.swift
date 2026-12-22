import AppKit
import SwiftUI

enum LauncherStyle {
    /// Shared by the panel's AppKit glass backing and the SwiftUI previews.
    static let cornerRadius: CGFloat = 20
}

/// Pure presentation of the launcher's content: a search field and a
/// keyboard-navigable list of applications, drawn on the panel's glass backing.
struct LauncherSurface: View {
    @Binding var query: String
    let results: [InstalledApplication]
    let selectedIndex: Int?
    let isRefreshing: Bool
    let onMove: (Int) -> Void
    let onSelect: (Int) -> Void
    let onActivate: (Int) -> Void
    let onDismiss: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var isFieldFocused: Bool

    private let maxVisibleRows = 7

    var body: some View {
        VStack(spacing: 0) {
            searchBar
            listArea
        }
        .fixedSize(horizontal: false, vertical: true)
        .background {
            GlassBackingView(cornerRadius: LauncherStyle.cornerRadius)
        }
        .onExitCommand(perform: onDismiss)
        .task {
            // Let the panel become key before the field claims first responder.
            await Task.yield()
            isFieldFocused = true
        }
    }

    // MARK: - Search

    private var searchBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 19, weight: .medium))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            TextField("Search apps", text: $query, prompt: Text("Search apps"))
                .textFieldStyle(.plain)
                .font(.system(size: 22))
                .focused($isFieldFocused)
                .autocorrectionDisabled()
                .onSubmit(activateSelection)
                // Include `.repeat` so holding an arrow key keeps moving the selection.
                .onKeyPress(.upArrow, phases: [.down, .repeat]) { _ in
                    onMove(-1)
                    return .handled
                }
                .onKeyPress(.downArrow, phases: [.down, .repeat]) { _ in
                    onMove(1)
                    return .handled
                }
                .onKeyPress(.escape) {
                    onDismiss()
                    return .handled
                }

            if !query.isEmpty {
                Button {
                    query = ""
                    isFieldFocused = true
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(.tertiary)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .focusable(false)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Results

    @ViewBuilder private var listArea: some View {
        if results.isEmpty {
            if isRefreshing {
                statusMessage {
                    HStack(spacing: 8) {
                        ProgressView()
                            .controlSize(.small)
                        Text("Searching applications…")
                    }
                }
            } else if !query.isEmpty {
                statusMessage {
                    Text("No results")
                }
            }
        } else {
            resultsList
        }
    }

    private var resultsList: some View {
        let visibleRows = min(results.count, maxVisibleRows)
        let listHeight = CGFloat(visibleRows) * LauncherMetrics.rowHeight
            + CGFloat(max(visibleRows - 1, 0)) * LauncherMetrics.rowSpacing

        return ScrollViewReader { proxy in
            ScrollView(.vertical) {
                LazyVStack(spacing: LauncherMetrics.rowSpacing) {
                    ForEach(Array(results.enumerated()), id: \.element.id) { index, application in
                        row(for: application, at: index)
                    }
                }
                .padding(.horizontal, LauncherMetrics.listInset)
            }
            .scrollIndicators(.automatic)
            .frame(height: listHeight)
            // Keeps the scroll indicator above the glass's rounded bottom corners.
            .padding(.bottom, LauncherMetrics.listBottomClearance)
            .onChange(of: selectedIndex) { _, _ in
                scrollToSelection(using: proxy)
            }
            .onChange(of: results) { _, _ in
                scrollToSelection(using: proxy)
            }
        }
    }

    private func row(for application: InstalledApplication, at index: Int) -> some View {
        let isSelected = index == selectedIndex

        return Button {
            onActivate(index)
        } label: {
            LauncherRow(application: application, isSelected: isSelected, reduceMotion: reduceMotion)
        }
        .buttonStyle(.plain)
        .focusable(false)
        .onContinuousHover { phase in
            // Only pointer movement selects; scrolling under a resting pointer does not.
            guard case .active = phase, index != selectedIndex else { return }
            onSelect(index)
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func statusMessage<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .font(.system(size: 14))
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
            .frame(height: LauncherMetrics.rowHeight)
            .padding(.horizontal, 20)
            .padding(.bottom, LauncherMetrics.listBottomClearance)
            .accessibilityElement(children: .combine)
    }

    // MARK: - Keyboard & scrolling

    private func activateSelection() {
        guard let selectedIndex, results.indices.contains(selectedIndex) else { return }
        onActivate(selectedIndex)
    }

    private func scrollToSelection(using proxy: ScrollViewProxy) {
        guard let selectedIndex, results.indices.contains(selectedIndex) else { return }
        let id = results[selectedIndex].id
        if reduceMotion {
            proxy.scrollTo(id)
        } else {
            withAnimation(.snappy(duration: 0.15)) {
                proxy.scrollTo(id)
            }
        }
    }
}

/// AppKit's Liquid Glass backing. SwiftUI's `.glassEffect` only samples other
/// content inside the same window, which renders a dark backing in a
/// transparent launcher panel; `NSGlassEffectView` samples the desktop behind
/// the window, which is what a floating launcher needs.
private struct GlassBackingView: NSViewRepresentable {
    let cornerRadius: CGFloat

    func makeNSView(context: Context) -> GlassClippingView {
        let container = GlassClippingView(cornerRadius: cornerRadius)
        let glassView = NSGlassEffectView()
        glassView.style = .regular
        glassView.cornerRadius = cornerRadius
        glassView.frame = container.bounds
        glassView.autoresizingMask = [.width, .height]
        container.addSubview(glassView)
        return container
    }

    func updateNSView(_ container: GlassClippingView, context: Context) {
        container.cornerRadius = cornerRadius
    }
}

/// Clips the glass to the panel's rounded shape. `NSGlassEffectView` leaves
/// dark residue in its square corners outside the corner radius, which the
/// window server also sees as the window body.
private final class GlassClippingView: NSView {
    var cornerRadius: CGFloat {
        didSet { applyCornerRadius() }
    }

    init(cornerRadius: CGFloat) {
        self.cornerRadius = cornerRadius
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
        layer?.isOpaque = false
        applyCornerRadius()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func applyCornerRadius() {
        layer?.cornerRadius = cornerRadius
        layer?.cornerCurve = .continuous
        layer?.masksToBounds = true
    }
}

private enum LauncherMetrics {
    static let rowHeight: CGFloat = 46
    static let rowSpacing: CGFloat = 2
    static let listInset: CGFloat = 8
    /// Bottom space below the scroll viewport, at least the corner radius so
    /// the scroll indicator never reaches the curved edge of the glass.
    static let listBottomClearance: CGFloat = LauncherStyle.cornerRadius + 4
}

private struct LauncherRow: View {
    let application: InstalledApplication
    let isSelected: Bool
    let reduceMotion: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: application.bundleURL.path))
                .resizable()
                .interpolation(.high)
                .frame(width: 28, height: 28)
                .accessibilityHidden(true)

            Text(application.displayName)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .truncationMode(.tail)

            Spacer(minLength: 8)

            if isSelected {
                Image(systemName: "return")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: LauncherMetrics.rowHeight)
        .background {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isSelected ? Color.accentColor.opacity(0.22) : Color.clear)
        }
        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .animation(reduceMotion ? nil : .snappy(duration: 0.15), value: isSelected)
    }
}

#if DEBUG
private enum LauncherPreviewData {
    static let applications: [InstalledApplication] = [
        ("Calculator", "com.apple.calculator"),
        ("Calendar", "com.apple.iCal"),
        ("Mail", "com.apple.mail"),
        ("Maps", "com.apple.Maps"),
        ("Music", "com.apple.Music"),
        ("Notes", "com.apple.Notes"),
        ("Photos", "com.apple.Photos"),
        ("Reminders", "com.apple.reminders"),
    ].map { name, bundleIdentifier in
        InstalledApplication(
            bundleURL: URL(fileURLWithPath: "/System/Applications/\(name).app", isDirectory: true),
            displayName: name,
            bundleIdentifier: bundleIdentifier,
            searchableNames: [name]
        )
    }
}

private struct LauncherPreviewStage<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [.orange, .pink, .indigo, .teal],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            content()
                .frame(width: 680)
        }
        .frame(width: 780, height: 560)
    }
}

#Preview("Results") {
    @Previewable @State var query = ""
    LauncherPreviewStage {
        LauncherSurface(
            query: $query,
            results: Array(LauncherPreviewData.applications.prefix(4)),
            selectedIndex: 0,
            isRefreshing: false,
            onMove: { _ in },
            onSelect: { _ in },
            onActivate: { _ in },
            onDismiss: {}
        )
    }
}

#Preview("Scrolling selection") {
    @Previewable @State var query = ""
    LauncherPreviewStage {
        LauncherSurface(
            query: $query,
            results: LauncherPreviewData.applications,
            selectedIndex: 6,
            isRefreshing: false,
            onMove: { _ in },
            onSelect: { _ in },
            onActivate: { _ in },
            onDismiss: {}
        )
    }
}

#Preview("No results") {
    @Previewable @State var query = "xyz"
    LauncherPreviewStage {
        LauncherSurface(
            query: $query,
            results: [],
            selectedIndex: nil,
            isRefreshing: false,
            onMove: { _ in },
            onSelect: { _ in },
            onActivate: { _ in },
            onDismiss: {}
        )
    }
}

#Preview("Searching") {
    @Previewable @State var query = ""
    LauncherPreviewStage {
        LauncherSurface(
            query: $query,
            results: [],
            selectedIndex: nil,
            isRefreshing: true,
            onMove: { _ in },
            onSelect: { _ in },
            onActivate: { _ in },
            onDismiss: {}
        )
    }
}

#Preview("Dark") {
    @Previewable @State var query = ""
    LauncherPreviewStage {
        LauncherSurface(
            query: $query,
            results: Array(LauncherPreviewData.applications.prefix(4)),
            selectedIndex: 0,
            isRefreshing: false,
            onMove: { _ in },
            onSelect: { _ in },
            onActivate: { _ in },
            onDismiss: {}
        )
    }
    .preferredColorScheme(.dark)
}
#endif
