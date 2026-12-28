//
//  LuminareSurfaceModifier.swift
//  Luminare
//
//  Created by Kai Azim on 2025-11-28.
//

import SwiftUI

public struct LuminareSurfaceModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.luminareCornerRadii) private var cornerRadii
    @Environment(\.luminareIsInsideSection) private var isInsideSection
    @Environment(\.luminareSurfaceStyle) private var style
    @Environment(\.luminareTopLeadingRounded) private var topLeadingRounded
    @Environment(\.luminareTopTrailingRounded) private var topTrailingRounded
    @Environment(\.luminareBottomLeadingRounded) private var bottomLeadingRounded
    @Environment(\.luminareBottomTrailingRounded) private var bottomTrailingRounded
    @State private var disableInnerPadding: Bool? = nil

    private let isHovering: Bool
    private let isPressed: Bool
    private let respectsDisablement: Bool

    public init(
        isHovering: Bool = false,
        isPressed: Bool = false
    ) {
        self.isHovering = isHovering
        self.isPressed = isPressed
        self.respectsDisablement = true
    }

    init(
        isHovering: Bool = false,
        isPressed: Bool = false,
        respectsDisablement: Bool
    ) {
        self.isHovering = isHovering
        self.isPressed = isPressed
        self.respectsDisablement = respectsDisablement
    }

    private var radii: RectangleCornerRadii {
        let padded = isInsideSection && disableInnerPadding != true
        let outer = padded ? cornerRadii.inset(by: 4) : cornerRadii
        // A pinned header squares the section seam, not the padded controls below it.
        func inner(_ radius: CGFloat) -> CGFloat { padded ? 4 : min(4, radius) }
        return RectangleCornerRadii(
            topLeading: topLeadingRounded ? outer.topLeading : inner(outer.topLeading),
            bottomLeading: bottomLeadingRounded ? outer.bottomLeading : inner(outer.bottomLeading),
            bottomTrailing: bottomTrailingRounded ? outer.bottomTrailing : inner(outer.bottomTrailing),
            topTrailing: topTrailingRounded ? outer.topTrailing : inner(outer.topTrailing)
        )
    }

    public func body(content: Content) -> some View {
        let resolvedStyle = colorScheme == .dark ? style.darkStyle : style.lightStyle
        let radii = self.radii

        content
            .compositingGroup()
            .luminareCornerRadii(radii)
            .background {
                SurfaceBackground(
                    shape: UnevenRoundedRectangle(cornerRadii: radii),
                    style: resolvedStyle, isHovering: isHovering, isPressed: isPressed
                )
            }
            .compositingGroup()
            .shadow(
                color: resolvedStyle.shadowStyle?.color ?? .clear,
                radius: resolvedStyle.shadowStyle?.radius ?? 0,
                x: resolvedStyle.shadowStyle?.x ?? 0,
                y: resolvedStyle.shadowStyle?.y ?? 0
            )
            .opacity(!respectsDisablement || isEnabled ? 1 : 0.5)
            .readPreference(LuminareSectionStackDisableInnerPaddingKey.self, to: $disableInnerPadding)
    }
}

private struct SurfaceBackground<S: InsettableShape>: View {
    let shape: S
    let style: LuminareSurfaceStyle.Style
    let isHovering: Bool
    let isPressed: Bool

    var body: some View {
        if let fill = style.fillStyle {
            LuminareFill(isHovering: isHovering, isPressed: isPressed, shape: shape, style: fill)
        }
        if let border = style.borderStyle {
            LuminareBorder(isHovering: isHovering, isPressed: isPressed, shape: shape, style: border)
        }
    }
}

// The slider owns this capsule. Its fill and stroke must not adopt the section's row edges.
private struct SliderValueSurface: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled
    let isPressed: Bool

    func body(content: Content) -> some View {
        let style = LuminareSurfaceStyle.flat
        content
            .padding(.vertical, 4)
            .padding(.horizontal, 8)
            .background {
                SurfaceBackground(
                    shape: Capsule(style: .circular),
                    style: colorScheme == .dark ? style.darkStyle : style.lightStyle,
                    isHovering: false, isPressed: isPressed
                )
            }
            .compositingGroup()
            .opacity(isEnabled ? 1 : 0.5)
    }
}

extension View {
    func luminareSliderValueSurface(isPressed: Bool = false) -> some View {
        modifier(SliderValueSurface(isPressed: isPressed))
            .luminareRoundingBehavior(top: true, bottom: true)
            .luminareIndependentSurface()
    }
}
