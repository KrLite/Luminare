//
//  LuminareToggle.swift
//  Luminare
//
//  Created by KrLite on 2024/12/17.
//

import SwiftUI

/// A standalone switch with a hidden visual label and a persistent accessibility name.
public struct LuminareCompactToggle: View {
    @Environment(\.luminareComposeControlSize) private var controlSize
    @Environment(\.luminareTintColor) private var tintColor
    @Binding private var isOn: Bool
    private let title: Text

    public init(_ title: Text, isOn: Binding<Bool>) {
        self.title = title
        self._isOn = isOn
    }

    public init(_ title: LocalizedStringKey, isOn: Binding<Bool>) {
        self.init(Text(title), isOn: isOn)
    }

    @_disfavoredOverload
    public init(_ title: some StringProtocol, isOn: Binding<Bool>) {
        self.init(Text(title), isOn: isOn)
    }

    public var body: some View {
        Toggle(isOn: $isOn) { title }
            .labelsHidden()
            .toggleStyle(.switch)
            .tint(tintColor)
            .accentColor(tintColor)
            .controlSize(controlSize.proposal ?? .small)
    }
}

// MARK: - Toggle (Compose)

public struct LuminareToggle<Label>: View where Label: View {
    // MARK: Fields

    @Binding private var value: Bool
    @ViewBuilder private var label: () -> Label

    // MARK: Initializers

    public init(
        isOn value: Binding<Bool>,
        @ViewBuilder label: @escaping () -> Label
    ) {
        self._value = value
        self.label = label
    }

    @_disfavoredOverload
    public init(
        _ title: some StringProtocol,
        isOn value: Binding<Bool>
    ) where Label == Text {
        self.init(isOn: value) {
            Text(title)
        }
    }

    public init(
        _ titleKey: LocalizedStringKey,
        isOn value: Binding<Bool>
    ) where Label == Text {
        self.init(isOn: value) {
            Text(titleKey)
        }
    }

    // MARK: Body

    public var body: some View {
        LuminareCompose {
            LuminareCompactToggle(Text(""), isOn: $value)
                .luminareAccessibilityLabel(label)
        } label: {
            HStack(spacing: 4) {
                label()
            }
        }
    }
}

// MARK: - Preview

@available(macOS 15.0, *)
#Preview(
    "LuminareToggle",
    traits: .sizeThatFitsLayout
) {
    @Previewable @State var value = false

    LuminareSection {
        LuminareToggle("Toggle", isOn: $value)

        LuminareToggle(isOn: $value) {
            HStack(spacing: 6) {
                Text("With an info")
                LuminareToolTip(systemImage: "info.circle.fill", text: "Dolore pariatur quis cupidatat irure Lorem exercitation do nulla culpa sint.")
            }
        }
    }
}
