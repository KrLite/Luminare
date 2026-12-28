import AppKit
import Luminare
import SwiftUI
import Testing

@MainActor
struct LuminareLiveTextFieldTests {
    @Test func editingPublishesImmediatelyWithoutReplacingDraft() throws {
        _ = NSApplication.shared
        var seconds = 1.0
        func field() -> some View {
            let binding = Binding<String>(
                get: { String(seconds) },
                set: { if let value = Double($0) { seconds = max(0.1, value) } }
            )
            return LuminareLiveTextField("Duration", text: binding).frame(width: 120)
        }
        let host = NSHostingView(rootView: field())
        let window = NSWindow(
            contentRect: .init(x: -5000, y: -5000, width: 120, height: 32),
            styleMask: .titled, backing: .buffered, defer: false
        )
        window.contentView = host
        window.orderFront(nil)
        defer { window.orderOut(nil) }
        host.layoutSubtreeIfNeeded()
        let input = try #require(textField(in: host))
        window.makeFirstResponder(input)
        let editor = try #require(input.currentEditor())
        editor.string = "0."
        NotificationCenter.default.post(name: NSControl.textDidChangeNotification, object: input)
        #expect(seconds == 0.1)
        host.rootView = field()
        host.layoutSubtreeIfNeeded()
        #expect(editor.string == "0.")
        editor.string = "0.75"
        NotificationCenter.default.post(name: NSControl.textDidChangeNotification, object: input)
        #expect(seconds == 0.75)
        seconds = 2.5
        host.rootView = field()
        host.layoutSubtreeIfNeeded()
        #expect(editor.string == "2.5")
    }

    @Test func editablePresetUpdatesBindingBeforeFocusChanges() throws {
        _ = NSApplication.shared
        var value = "10"
        let binding = Binding(get: { value }, set: { value = $0 })
        let host = NSHostingView(rootView: LuminareLiveTextField("Rate", text: binding, presets: ["10", "20"]))
        host.layoutSubtreeIfNeeded()
        let combo = try #require(textField(in: host) as? NSComboBox)
        combo.selectItem(at: 1)
        #expect(value == "20")
    }

    private func textField(in view: NSView) -> NSTextField? {
        if let field = view as? NSTextField { return field }
        for child in view.subviews {
            if let field = textField(in: child) { return field }
        }
        return nil
    }
}
