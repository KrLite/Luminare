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
        for index in 0..<3 {
            #expect(table.rowView(atRow: index, makeIfNecessary: false) != nil)
        }
    }

    @Test(arguments: [40, 244])
    func preselectionSurvivesScrollingToLastRow(count: Int) async throws {
        _ = NSApplication.shared
        let initial: Set<Int> = [0, count - 1]
        var selected = initial
        let host = NSHostingView(rootView: LuminareForm(pinsSectionHeaders: true) {
            LuminareSection("Applications") {
                LuminareList(
                    items: .constant(Array(0..<count)),
                    selection: Binding(get: { selected }, set: { selected = $0 }),
                    id: \.self
                ) { item in
                    Text(verbatim: "\(item.wrappedValue)")
                }
            }
        })
        let window = NSWindow(
            contentRect: .init(x: 0, y: 0, width: 300, height: 240),
            styleMask: .titled,
            backing: .buffered,
            defer: false
        )
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        let table = try #require(tableView(in: host))
        #expect(table.rowView(atRow: 0, makeIfNecessary: false) != nil)
        let scroll = try #require(table.enclosingScrollView?.enclosingScrollView)
        let document = try #require(scroll.documentView)

        // Let any first-layout selection write reach the binding before exposing the last row.
        await withCheckedContinuation { continuation in
            DispatchQueue.main.async { continuation.resume() }
        }
        #expect(selected == initial)
        scroll.contentView.scroll(to: CGPoint(x: 0, y: document.bounds.height - scroll.contentSize.height))
        scroll.reflectScrolledClipView(scroll.contentView)
        host.layoutSubtreeIfNeeded()
        #expect(table.selectedRowIndexes == IndexSet(initial))
    }

    @Test(arguments: [198, 199, 244])
    func listWithMarginsHasAllRowsAndSelectionOnFirstLayout(count: Int) throws {
        _ = NSApplication.shared
        let host = NSHostingView(rootView: LuminareList(
            items: .constant(Array(0..<count)),
            selection: .constant([1]),
            id: \.self
        ) { item in
            Text(verbatim: "\(item.wrappedValue)")
        }
        .luminareContentMargins(.top, 6)
        .luminareContentMargins(.bottom, 10))
        let window = NSWindow(
            contentRect: .init(x: 0, y: 0, width: 300, height: 240),
            styleMask: .titled,
            backing: .buffered,
            defer: false
        )
        window.contentView = host
        host.layoutSubtreeIfNeeded()

        let table = try #require(tableView(in: host))
        #expect(table.numberOfRows == count + 2)
        #expect(table.selectedRowIndexes == IndexSet(integer: 2))
    }

    @Test(arguments: [0, 39, nil] as [Int?], [false, true])
    func lastRowFitsWhenScrollingToEndOfForm(preselected: Int?, pageByPage: Bool) throws {
        _ = NSApplication.shared
        let count = preselected == nil ? 244 : 40
        let rowHeight: CGFloat = preselected == nil ? 36 : 50
        let selection = Set([preselected].compactMap { $0 })
        let host = NSHostingView(rootView: LuminareForm(pinsSectionHeaders: true) {
            LuminareSection("Applications") {
                LuminareList(items: .constant(Array(0..<count)), selection: .constant(selection), id: \.self) { item in
                    Text(verbatim: "\(item.wrappedValue)")
                }
                .luminareListItemHeight(rowHeight)
                .luminareContentMargins(.top, preselected == nil ? 6 : 0)
                .luminareContentMargins(.bottom, preselected == nil ? 10 : 0)
            }
        })
        let window = NSWindow(
            contentRect: .init(x: 0, y: 0, width: 300, height: 240),
            styleMask: .titled,
            backing: .buffered,
            defer: false
        )
        window.contentView = host
        host.layoutSubtreeIfNeeded()

        let table = try #require(tableView(in: host))
        #expect(table.numberOfRows == count)
        let inner = try #require(table.enclosingScrollView)
        #expect(inner.bounds.height == CGFloat(count) * rowHeight)
        let scroll = try #require(inner.enclosingScrollView)
        let document = try #require(scroll.documentView)
        let end = document.bounds.height - scroll.contentSize.height
        try #require(end > 0)
        let step = pageByPage ? scroll.contentSize.height : end
        for offset in stride(from: step, to: end + step, by: step) {
            scroll.contentView.scroll(to: CGPoint(x: 0, y: min(offset, end)))
            scroll.reflectScrolledClipView(scroll.contentView)
            host.layoutSubtreeIfNeeded()
        }

        let last = table.rect(ofRow: count - 1)
        #expect(last.minY == CGFloat(count - 1) * rowHeight)
        #expect(last.height == rowHeight)
        #expect(table.visibleRect.minY > 0)
        #expect(table.visibleRect.maxY == last.maxY)
        #expect(table.selectedRowIndexes == IndexSet(selection))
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
