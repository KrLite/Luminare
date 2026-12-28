//
//  LuminareCompactPicker.swift
//  Luminare
//
//  Created by KrLite on 2024/10/26.
//

import SwiftUI
import VariadicViews

/// The style for a ``LuminareCompactPicker``.
public enum LuminareCompactPickerStyle: Hashable, Equatable, Codable, Sendable {
    /// A menu that presents a popup list to toggle selection.
    ///
    /// Works great in most cases, especially with an enormous amount of choises.
    case menu

    /// A row of segmented knobs, each representing a selectable value.
    ///
    /// Often used for brief, flatten choises.
    case segmented
}

// MARK: - Compact Picker

/// A stylized, compact picker.
public struct LuminareCompactPicker<Content, V>: View where Content: View, V: Hashable & Equatable {
    public typealias PickerStyle = LuminareCompactPickerStyle

    // MARK: Environments

    @Environment(\.luminareCompactPickerStyle) private var style
    @Environment(\.luminareIsInsideSection) private var isInsideSection
    @Environment(\.luminareMinHeight) private var minHeight

    // MARK: Fields

    @Binding private var selection: V
    @ViewBuilder private var content: () -> Content

    @State private var isHovering: Bool = false

    // MARK: Initializers

    /// Initializes a ``LuminareCompactPicker``.
    ///
    /// - Parameters:
    ///   - selection: the binding of the selected value.
    ///   - content: the selectable values.
    public init(
        selection: Binding<V>,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self._selection = selection
        self.content = content
    }

    // MARK: Body

    public var body: some View {
        Group {
            switch style {
            case .menu:
                Picker("", selection: $selection, content: content)
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .buttonStyle(.borderless)
                    .padding(.leading, 6)
                    .padding(.trailing, 4)
                    .frame(minHeight: minHeight)
                    .luminareSurface(isHovering: isHovering, style: .flat)
                    .luminareFilledStates(.all)
            case .segmented:
                let labels = content()
                UnaryVariadicView(labels) { children in
                    let identified = children.compactMap { Segment(child: $0) }
                    if identified.count == children.count {
                        segments(identified)
                    } else if #available(macOS 15.0, *) {
                        // Conditional labels can have a structural ID. ForEach still supplies
                        // the selection tag on the original subview, before variadic extraction.
                        Group(subviews: labels) { subviews in
                            segments(zip(children, subviews).compactMap { child, subview in
                                Segment(child: child, tag: subview.containerValues.tag(for: V.self))
                            })
                        }
                    } else {
                        Picker("", selection: $selection) { labels }
                            .labelsHidden()
                            .pickerStyle(.segmented)
                    }
                }
            }
        }
        .onHover { isHovering = $0 }
        .preference(key: LuminareComposeIgnoreSafeAreaEdgesKey.self, value: isInsideSection ? .trailing : nil)
    }

    // MARK: - Layout

    private func segments(_ segments: [Segment]) -> some View {
        SegmentedVariadic(segments: segments, isHovering: isHovering, selection: $selection)
            .padding(.horizontal, 4)
            .modifier(ToolbarControlSurface())
    }

    struct Segment {
        let child: VariadicViewChildren.Element
        let value: V

        @MainActor init?(child: VariadicViewChildren.Element, tag: @autoclosure () -> V? = nil) {
            guard let value = child.id(as: V.self) ?? tag() else { return nil }
            self.child = child
            self.value = value
        }
    }

    struct SegmentedVariadic: View {
        @Environment(\.luminareMinHeight) private var minHeight
        @Environment(\.luminareHasDividers) private var hasDividers

        var segments: [Segment]
        var isHovering: Bool

        @Binding var selection: V

        @Namespace private var namespace

        private static var spacing: CGFloat { 4 }

        var body: some View {
            ProposedHeightLayout(minimumHeight: minHeight) {
                HStack(spacing: Self.spacing) {
                    ForEach(segments.indices, id: \.self) { index in
                        let segment = segments[index]
                        let isSelected = selection == segment.value
                        let extendLeading = hasDividers && index > 0 &&
                            (isSelected || segments[index - 1].value == selection)
                        let extendTrailing = hasDividers && index < segments.count - 1 &&
                            (isSelected || segments[index + 1].value == selection)
                        SegmentedKnob(
                            child: segment.child,
                            namespace: namespace,
                            isParentHovering: isHovering,
                            selection: $selection,
                            value: segment.value,
                            index: index,
                            maxIndex: segments.count - 1,
                            extendLeading: extendLeading,
                            extendTrailing: extendTrailing
                        )
                        .foregroundStyle(isSelected ? .primary : .secondary)
                        .zIndex(1)

                        if hasDividers, index < segments.count - 1 {
                            Divider()
                                .frame(height: minHeight / 2)
                                .opacity(extendTrailing ? 0 : 1)
                                .zIndex(0)
                        }
                    }
                }
            }
        }

        struct ProposedHeightLayout: Layout {
            let minimumHeight: CGFloat

            func sizeThatFits(
                proposal: ProposedViewSize,
                subviews: Subviews,
                cache _: inout ()
            ) -> CGSize {
                guard let subview = subviews.first else {
                    return .zero
                }

                let proposedWidth = proposal.width.flatMap { $0.isFinite ? $0 : nil }
                let proposedHeight = proposal.height.flatMap { $0.isFinite ? $0 : nil }
                let size = subview.sizeThatFits(.init(
                    width: proposedWidth,
                    height: proposedHeight
                ))

                return .init(
                    width: proposedWidth ?? size.width,
                    height: max(minimumHeight, proposedHeight ?? size.height)
                )
            }

            func placeSubviews(
                in bounds: CGRect,
                proposal _: ProposedViewSize,
                subviews: Subviews,
                cache _: inout ()
            ) {
                subviews.first?.place(
                    at: bounds.origin,
                    anchor: .topLeading,
                    proposal: .init(bounds.size)
                )
            }
        }

        struct SegmentedKnob: View {
            @Environment(\.luminareAnimation) private var animation
            @Environment(\.luminareToolbarControls) private var toolbar
            @Environment(\.luminareMinHeight) private var minHeight
            @Environment(\.luminareCornerRadii) private var cornerRadii
            @Environment(\.luminareBorderedStates) private var borderedStates

            var child: VariadicViewChildren.Element
            var namespace: Namespace.ID
            var isParentHovering: Bool

            @Binding var selection: V
            var value: V
            var index: Int
            var maxIndex: Int
            var extendLeading: Bool
            var extendTrailing: Bool

            @State private var isHovering: Bool = false

            var body: some View {
                Button {
                    withAnimation(animation) {
                        selection = value
                    }
                } label: {
                    child
                        .frame(maxWidth: .infinity, minHeight: minHeight - 8, maxHeight: .infinity)
                        .padding(.horizontal, 12)
                }
                .buttonStyle(.borderless)
                .accessibilityAddTraits(selection == value ? .isSelected : [])
                .frame(minHeight: minHeight - 8, maxHeight: .infinity)
                .onHover { isHovering = $0 }
                .background {
                    Group {
                        if selection == value {
                            knob
                                .matchedGeometryEffect(id: "knob", in: namespace)
                        } else if isHovering {
                            knob
                        }
                    }
                }
                .padding(.vertical, 4)
                .frame(minHeight: minHeight, maxHeight: .infinity)
            }

            private var constrainedCornerRadii: RectangleCornerRadii {
                if #available(macOS 26.0, *), toolbar {
                    return .init((minHeight - 8) / 2)
                }
                let baseRadii = if borderedStates.contains(.normal) || isParentHovering {
                    cornerRadii.inset(by: 2, minRadius: 2)
                } else {
                    cornerRadii
                }

                return .init(
                    topLeading: index == 0 ? baseRadii.topLeading : 2,
                    bottomLeading: index == 0 ? baseRadii.bottomLeading : 2,
                    bottomTrailing: index == maxIndex ? baseRadii.bottomTrailing : 2,
                    topTrailing: index == maxIndex ? baseRadii.topTrailing : 2
                )
            }

            private var knob: some View {
                UnevenRoundedRectangle(cornerRadii: constrainedCornerRadii)
                    .foregroundStyle(selection == value && isHovering ? .quaternary : .quinary)
                    // Each fill reclaims half a spacing unit beside a hidden divider.
                    .padding(.leading, extendLeading ? -SegmentedVariadic.spacing / 2 : 0)
                    .padding(.trailing, extendTrailing ? -SegmentedVariadic.spacing / 2 : 0)
                    .allowsHitTesting(false)
            }
        }
    }
}

// MARK: - Preview

private struct PickerPreview<V>: View where V: Hashable & Equatable {
    let elements: [V]
    @State var selection: V

    var body: some View {
        LuminareCompactPicker(selection: $selection) {
            ForEach(elements, id: \.self) { element in
                Text(verbatim: "\(element)")
            }
        }
    }
}

@available(macOS 15.0, *)
#Preview(
    "LuminareCompactPicker",
    traits: .sizeThatFitsLayout
) {
    LuminareSection {
        LuminareCompose("Pick from a menu") {
            PickerPreview(elements: Array(0 ..< 200), selection: 42)
        }

        LuminareCompose("Pick from segments") {
            PickerPreview(elements: ["Inline", "Fixed"], selection: "Inline")
                .luminareCompactPickerStyle(.segmented)
        }

        PickerPreview(
            elements: ["macOS", "Linux", "Windows"],
            selection: "macOS"
        )
        .luminareCompactPickerStyle(.segmented)
        .luminareCornerRadius(12)

        PickerPreview(elements: [40, 41, 42, 43, 44], selection: 42)
            .luminareCompactPickerStyle(.segmented)
            .luminareRoundingBehavior(bottom: true)
    }
}
