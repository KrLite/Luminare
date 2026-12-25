import AppKit
import Luminare
import SwiftUI
import Testing

@MainActor
struct LuminareCompactPickerTests {
    private enum Tab: CaseIterable { case installed, discover }

    @Test(arguments: [false, true])
    func conditionalSegmentsSelectTheirForEachValues(toolbar: Bool) throws {
        var tab = Tab.installed
        let selection = Binding(get: { tab }, set: { tab = $0 })
        let picker = LuminareCompactPicker(selection: selection) {
            ForEach(Tab.allCases, id: \.self) { item in
                Group {
                    switch item {
                    case .installed: Text("Installed")
                    case .discover: Text("Discover")
                    }
                }
                .accessibilityAddTraits(item == selection.wrappedValue ? .isSelected : [])
            }
        }
        try clickRightSegment(picker.luminareToolbarControls(toolbar))
        #expect(tab == .discover)
    }

    @Test func conditionalSegmentsRespectReversedBooleanOrder() throws {
        var gallery = true
        let picker = LuminareCompactPicker(selection: Binding(get: { gallery }, set: { gallery = $0 })) {
            ForEach([true, false], id: \.self) { item in
                Group {
                    if item { Text("Gallery") } else { Text("Reports") }
                }
            }
        }
        try clickRightSegment(picker)
        #expect(!gallery)
    }

    @Test func explicitIDsRemainSelectable() throws {
        var tab = Tab.installed
        let picker = LuminareCompactPicker(selection: Binding(get: { tab }, set: { tab = $0 })) {
            Text("Installed").id(Tab.installed)
            Text("Discover").id(Tab.discover)
        }
        try clickRightSegment(picker)
        #expect(tab == .discover)
    }

    private func clickRightSegment(_ picker: some View) throws {
        _ = NSApplication.shared
        let host = NSHostingView(rootView: picker.luminareCompactPickerStyle(.segmented).frame(width: 212, height: 36))
        let window = NSWindow(
            contentRect: .init(x: -5000, y: -5000, width: 212, height: 36),
            styleMask: .titled, backing: .buffered, defer: false
        )
        window.contentView = host
        window.orderFront(nil)
        defer { window.orderOut(nil) }
        host.layoutSubtreeIfNeeded()
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            let event = try #require(NSEvent.mouseEvent(
                with: type, location: .init(x: 159, y: 18), modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                context: nil, eventNumber: 1, clickCount: 1, pressure: 1
            ))
            window.sendEvent(event)
        }
    }
}
