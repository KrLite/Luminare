//
//  LuminareIconButtonStyle.swift
//  Luminare
//
//  Created by Kai Azim on 2026-11-23.
//

import SwiftUI

/// Neutral selection for custom rows, including non-button drag targets.
public struct LuminareSelectionHighlight: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private let cornerRadius: CGFloat

    public init(cornerRadius: CGFloat = 9) {
        self.cornerRadius = cornerRadius
    }

    public var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(highlight)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var highlight: Color {
        if reduceTransparency { return Color(nsColor: .unemphasizedSelectedContentBackgroundColor) }
        let opacity = scheme == .dark ? 0.13 : 0.08
        return .primary.opacity(contrast == .increased ? 0.22 : opacity)
    }
}

/// A selection surface for search results and other rows outside a section.
public struct LuminareSelectionButtonStyle: ButtonStyle {
    let isSelected: Bool
    let cornerRadius: CGFloat

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                if isSelected || configuration.isPressed { LuminareSelectionHighlight(cornerRadius: cornerRadius) }
            }
            .contentShape(.rect)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
/// A plain icon button: secondary, and primary while it's pressed or what it opens is shown
public struct LuminareIconButtonStyle: ButtonStyle {
    @Environment(\.luminareAnimationFast) private var animationFast
    @Environment(\.isEnabled) private var isEnabled

    private let isActive: Bool
    private let selection: Bool?

    init(isSelected: Bool) {
        self.isActive = false
        self.selection = isSelected
    }

    /// - Parameter isActive: whether what the button opens is shown, which keeps it primary
    public init(isActive: Bool = false) {
        self.isActive = isActive
        self.selection = nil
    }

    public func makeBody(configuration: Configuration) -> some View {
        let isHighlighted = configuration.isPressed || isActive

        if let selection {
            configuration.label
                .foregroundStyle(selection ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                .background(.tint.opacity(selection ? 0.22 : 0), in: .rect(cornerRadius: 8))
                .contentShape(.rect)
                .opacity(!isEnabled ? 0.5 : configuration.isPressed ? 0.65 : 1)
                .accessibilityAddTraits(selection ? .isSelected : [])
        } else {
            configuration.label
                .foregroundStyle(isHighlighted ? .primary : .secondary)
                .contentShape(.rect)
                .animation(animationFast, value: isHighlighted)
        }
    }
}
