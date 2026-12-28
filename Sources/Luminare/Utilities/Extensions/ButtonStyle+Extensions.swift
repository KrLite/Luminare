//
//  ButtonStyle+Extensions.swift
//  Luminare
//
//  Created by KrLite on 2024/12/8.
//

import SwiftUI

public extension ButtonStyle where Self == LuminareSurfaceButtonStyle {
    static var luminare: Self {
        .init()
    }

    static func luminare(
        tinted: Bool = false,
        overrideUseMainStyle: Bool = false,
        overrideIsHovering: Bool = false,
        overrideIsPressed: Bool = false
    ) -> Self {
        LuminareSurfaceButtonStyle(
            tinted: tinted,
            overrideUseMainStyle: overrideUseMainStyle,
            overrideIsHovering: overrideIsHovering,
            overrideIsPressed: overrideIsPressed
        )
    }
}

public extension ButtonStyle where Self == LuminareRowButtonStyle {
    /// A leading-aligned action that fills its share of a row, without a persistent surface.
    static var luminareRow: Self { .init() }
}

public extension ButtonStyle where Self == LuminareSelectionButtonStyle {
    /// A neutral row highlight. Selection and pointer navigation stay with the caller.
    static func luminareSelection(isSelected: Bool, cornerRadius: CGFloat = 9) -> Self {
        .init(isSelected: isSelected, cornerRadius: cornerRadius)
    }
}

public extension ButtonStyle where Self == LuminareIconButtonStyle {
    static var luminareIcon: Self {
        .init()
    }

    static func luminareIcon(isActive: Bool) -> Self {
        LuminareIconButtonStyle(isActive: isActive)
    }

    /// A selectable icon with a tinted background and matching accessibility selection state.
    static func luminareIcon(isSelected: Bool) -> Self {
        LuminareIconButtonStyle(isSelected: isSelected)
    }
}
