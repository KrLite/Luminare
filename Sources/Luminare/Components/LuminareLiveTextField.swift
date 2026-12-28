import AppKit
import SwiftUI

/// Publishes each edit before a save panel can accept Return. The binding may parse, clamp or
/// reject input: the editor keeps the user's draft until editing ends or the model changes externally.
public struct LuminareLiveTextField: View {
    private let label: String
    @Binding private var text: String
    private let presets: [String]

    /// Pass a localized accessibility label and optional editable suggestions.
    public init(_ label: String, text: Binding<String>, presets: [String] = []) {
        self.label = label
        self._text = text
        self.presets = presets
    }

    public var body: some View {
        Field(label: label, text: $text, presets: presets)
            .id(presets.isEmpty)
    }
}

private struct Field: NSViewRepresentable {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.multilineTextAlignment) private var alignment
    @Environment(\.layoutDirection) private var direction
    let label: String
    @Binding var text: String
    let presets: [String]

    func makeCoordinator() -> Coordinator { Coordinator(text: $text) }

    func makeNSView(context: Context) -> NSTextField {
        let field: NSTextField = presets.isEmpty ? NSTextField() : NSComboBox()
        field.delegate = context.coordinator
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        let coordinator = context.coordinator
        coordinator.text = $text
        field.isEnabled = isEnabled
        field.setAccessibilityLabel(label)
        switch alignment {
        case .leading: field.alignment = direction == .leftToRight ? .left : .right
        case .trailing: field.alignment = direction == .leftToRight ? .right : .left
        case .center: field.alignment = .center
        }
        if let combo = field as? NSComboBox, presets != coordinator.presets {
            coordinator.presets = presets
            combo.removeAllItems()
            combo.addItems(withObjectValues: presets)
            combo.numberOfVisibleItems = min(10, presets.count)
        }
        guard coordinator.lastValue != text else { return }
        coordinator.lastValue = text
        if let editor = field.currentEditor() {
            editor.string = text
            editor.selectAll(nil)
        } else {
            field.stringValue = text
        }
    }

    final class Coordinator: NSObject, NSComboBoxDelegate {
        var text: Binding<String>
        var lastValue: String?
        var presets: [String] = []

        init(text: Binding<String>) { self.text = text }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            text.wrappedValue = field.currentEditor()?.string ?? field.stringValue
            // Remember the accepted model value, not an incomplete draft such as "0.".
            lastValue = text.wrappedValue
        }

        func comboBoxSelectionDidChange(_ notification: Notification) {
            guard let combo = notification.object as? NSComboBox,
                  let selected = combo.objectValueOfSelectedItem as? String else { return }
            text.wrappedValue = selected
        }

        func controlTextDidEndEditing(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            field.stringValue = text.wrappedValue
        }
    }
}
