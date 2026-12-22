import AppKit
@testable import Luminare
import SwiftUI
import Testing

/// A window snaps to its content's first size, so content measured at two sizes visibly resizes it as it opens
@MainActor
struct LuminareWindowSizingTests {
    @Test func sectionsWithoutInnerPaddingAreMeasuredWithoutItFirst() async throws {
        let (first, settled) = try await heights {
            LuminareSection(outerPadding: 0) {
                Color.red
                    .frame(height: 50)
                    .luminareSectionDisableInnerPadding(true)
            }
        }

        #expect(first == settled)
        // 50, and the section's border
        #expect(settled == 52)
    }

    @Test func listsInSectionsOpenAtTheirSize() async throws {
        let (first, settled) = try await heights {
            LuminareSection(outerPadding: 0) {
                LuminareList(items: .constant([1]), selection: .constant(Set<Int>()), id: \.self) { _ in
                    Text(verbatim: "Row")
                } emptyView: {
                    EmptyView()
                }
                .luminareListFixedHeight(until: .infinity)
            }
        }

        #expect(first == settled)
    }

    @Test func preselectedListUsesOnlyItsOwnHighlightOnFirstLayout() throws {
        _ = NSApplication.shared
        let host = NSHostingView(rootView: LuminareList(
            items: .constant([1, 2, 3]),
            selection: .constant([2]),
            id: \.self
        ) { item in
            Text(verbatim: "\(item.wrappedValue)")
        })
        let window = NSWindow(
            contentRect: .init(x: 0, y: 0, width: 300, height: 160),
            styleMask: .titled,
            backing: .buffered,
            defer: false
        )
        window.contentView = host
        host.layoutSubtreeIfNeeded()

        let table = try #require(tableView(in: host))
        #expect(table.selectedRowIndexes == IndexSet(integer: 1))
        #expect(table.selectionHighlightStyle == .none)
    }

    private func tableView(in view: NSView) -> NSTableView? {
        if let table = view as? NSTableView { return table }
        for child in view.subviews {
            if let table = tableView(in: child) { return table }
        }
        return nil
    }

    private func heights(@ViewBuilder _ content: @escaping () -> some View) async throws -> (first: CGFloat, settled: CGFloat) {
        _ = NSApplication.shared
        let window = LuminareWindow(titleBarButtonConfiguration: nil, canBecomeMain: false) {
            LuminareModalView {
                content()
                    .frame(width: 400)
            }
        }
        window.isReleasedWhenClosed = false
        defer { window.close() }

        let first = window.frame.height
        window.orderFront(nil)
        try await Task.sleep(for: .milliseconds(500))
        return (first, window.frame.height)
    }
}
