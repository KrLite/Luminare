//
//  EnvironmentValues+Controls.swift
//  Luminare
//
//  Created by KrLite on 2026/8/10.
//

import SwiftUI

public extension EnvironmentValues {
    // MARK: Color Picker

    @Entry var luminareColorPickerHasCancel: Bool = false
    @Entry var luminareColorPickerHasDone: Bool = false

    // MARK: Compact Picker

    @Entry var luminareCompactPickerStyle: LuminareCompactPickerStyle = .menu

    // MARK: Text Fields

    @Entry var luminareTextFieldStyle: LuminareTextFieldStyle = .automatic

    @Entry var luminareSearchFieldStyle: LuminareSearchFieldStyle = .automatic

    // MARK: List

    @Entry var luminareListItemCornerRadii: RectangleCornerRadii = .init(2)
    @Entry var luminareListItemHeight: CGFloat = 50
    @Entry var luminareListItemHighlightOnHover: Bool = false
    @Entry var luminareItemBeingHovered: Bool = false
    @Entry var luminareListFixedHeightUntil: CGFloat? = nil

    // MARK: Slider

    @Entry var luminareSliderLayout: LuminareSliderLayout = .regular

    // MARK: Slider Picker

    @Entry var luminareSliderPickerLayout: LuminareSliderPickerLayout = .regular
}

@available(macOS 15.0, *)
public extension EnvironmentValues {
    @Entry var luminareStepperAlignment: LuminareStepperAlignment = .trailing
    @Entry var luminareStepperDirection: LuminareStepperDirection = .horizontal
}
