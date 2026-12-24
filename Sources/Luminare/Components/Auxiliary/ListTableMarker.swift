import SwiftUI

@MainActor
final class ListTableReference {
    weak var table: NSTableView?
    weak var start: NSView?
}

/// Bound the search to this List, even when several lists share a hosting view.
struct ListTableMarker: NSViewRepresentable {
    enum Edge { case start, end }

    let reference: ListTableReference
    let edge: Edge

    init(_ reference: ListTableReference, edge: Edge) {
        self.reference = reference
        self.edge = edge
    }

    func makeNSView(context _: Context) -> NSView {
        switch edge {
        case .start:
            let start = NSView()
            reference.start = start
            return start
        case .end:
            let end = EndMarker()
            end.reference = reference
            return end
        }
    }

    func updateNSView(_: NSView, context _: Context) {}

    func sizeThatFits(_: ProposedViewSize, nsView _: NSView, context _: Context) -> CGSize? { .zero }

    private final class EndMarker: NSView {
        weak var reference: ListTableReference?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard window != nil, let start = reference?.start else { return }

            // Changing this during row creation discards visible rows and writes a partial selection back.
            var end: NSView = self
            while let parent = end.superview {
                if start.isDescendant(of: parent) {
                    let siblings = parent.subviews.drop(while: { !start.isDescendant(of: $0) }).dropFirst()
                    for sibling in siblings.prefix(while: { $0 !== end }) {
                        if let table = tableView(in: sibling) {
                            reference?.table = table
                            if table.selectionHighlightStyle != .none {
                                table.selectionHighlightStyle = .none
                            }
                            return
                        }
                    }
                    return
                }
                end = parent
            }
        }

        private func tableView(in view: NSView) -> NSTableView? {
            if let table = view as? NSTableView { return table }
            for child in view.subviews {
                if let table = tableView(in: child) { return table }
            }
            return nil
        }
    }
}
