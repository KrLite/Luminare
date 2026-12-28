//
//  LuminareBorder.swift
//  Luminare
//
//  Created by KrLite on 2025/4/12.
//

import SwiftUI

public struct LuminareBorderStates: OptionSet, Sendable {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public static let normal: Self = .init(rawValue: 1 << 0)
    public static let hovering: Self = .init(rawValue: 1 << 1)
    public static let pressed: Self = .init(rawValue: 1 << 2)

    public static let all: Self = [.normal, .hovering, .pressed]
    public static let `default`: Self = [.normal, .pressed]
    public static let none: Self = []
}

public struct LuminareBorderStyle<F: ShapeStyle, H: ShapeStyle, P: ShapeStyle>: Sendable {
    public let normal: F
    public let hovering: H
    public let pressed: P

    public init(
        normal: F,
        hovering: H = Color.clear,
        pressed: P = Color.clear
    ) {
        self.normal = normal
        self.hovering = hovering
        self.pressed = pressed
    }

    public static var `default`: LuminareBorderStyle<HierarchicalShapeStyle, HierarchicalShapeStyle, HierarchicalShapeStyle> {
        .init(
            normal: .quaternary,
            hovering: .quaternary,
            pressed: .quaternary
        )
    }
}

struct LuminareBorder<S: InsettableShape, F: ShapeStyle, H: ShapeStyle, P: ShapeStyle>: View {
    @Environment(\.luminareBorderedStates) private var luminareBorderedStates

    let isHovering: Bool
    let isPressed: Bool
    let shape: S
    let style: LuminareBorderStyle<F, H, P>

    var body: some View {
        if luminareBorderedStates.contains(.pressed), isPressed {
            shape
                .strokeBorder(style.pressed)
        } else if luminareBorderedStates.contains(.hovering), isHovering {
            shape
                .strokeBorder(style.hovering)
        } else if luminareBorderedStates.contains(.normal) {
            shape
                .strokeBorder(style.normal)
        }
    }
}
