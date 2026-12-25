//
//  LuminarePicker.swift
//  Luminare
//
//  Created by Kai Azim on 2024-04-05.
//

import SwiftUI

// MARK: - Picker

/// A stylized, grid based picker.
public struct LuminarePicker<Content, V>: View where Content: View, V: Equatable {
    // MARK: Environments

    @Environment(\.appearsActive) private var appearsActive
    @Environment(\.luminareTintColor) private var tintColor
    @Environment(\.luminareAnimation) private var animation
    @Environment(\.luminareTopLeadingRounded) private var topLeadingRounded
    @Environment(\.luminareTopTrailingRounded) private var topTrailingRounded
    @Environment(\.luminareBottomLeadingRounded) private var bottomLeadingRounded
    @Environment(\.luminareBottomTrailingRounded) private var bottomTrailingRounded

    // MARK: Fields

    private let innerPadding: CGFloat

    private let elements: [V]
    private let columns: Int

    @Binding private var selectedItem: V
    @State private var internalSelection: V

    @ViewBuilder private var content: (V) -> Content

    // MARK: Initializers

    /// Initializes a ``LuminarePicker``.
    ///
    /// - Parameters:
    ///   - elements: the selectable elements.
    ///   - selection: the binding of the selected value.
    ///   - columns: the columns of the grid.
    ///   - innerPadding: the padding between the buttons.
    ///   - content: the content generator that accepts a value.
    public init(
        elements: [V],
        selection: Binding<V>,
        columns: Int = 4,
        innerPadding: CGFloat = 4,
        @ViewBuilder content: @escaping (V) -> Content
    ) {
        self.elements = elements
        self.columns = max(1, columns)
        self.innerPadding = innerPadding
        self.content = content

        self._selectedItem = selection
        self.internalSelection = selection.wrappedValue
    }

    /// Initializes a ``LuminarePicker`` that is vertically compact, which has exactly 1 row of elements.
    ///
    /// - Parameters:
    ///   - compactElements: the selectable elements.
    ///   The columns of the picker will be aligned with the count of elements.
    ///   - selection: the binding of the selected value.
    ///   - innerPadding: the padding between the buttons.
    ///   - content: the content generator that accepts a value.
    public init(
        compactElements: [V],
        selection: Binding<V>,
        innerPadding: CGFloat = 4,
        @ViewBuilder content: @escaping (V) -> Content
    ) {
        self.init(
            elements: compactElements,
            selection: selection,
            columns: compactElements.count,
            innerPadding: innerPadding,
            content: content
        )
    }

    // MARK: Body

    public var body: some View {
        Group {
            if rows == 1 {
                pickerRow(0)
            } else if rows > 1 {
                VStack(spacing: innerPadding) {
                    ForEach(0..<rows, id: \.self) { row in
                        pickerRow(row)
                    }
                }
                .frame(minHeight: 150)
            }
        }
        // this improves animation performance
        .onChange(of: internalSelection) { _ in
            // Don't echo a value that just came from the binding back into it
            guard selectedItem != internalSelection else { return }
            selectedItem = internalSelection
        }
        .onChange(of: selectedItem) { _ in
            withAnimation(animation) {
                internalSelection = selectedItem
            }
        }
        .buttonStyle(.luminare)
        .luminareTint(overridingWith: appearsActive ? tintColor : .disabledControlTextColor)
    }

    private var rows: Int {
        elements.isEmpty ? 0 : 1 + (elements.count - 1) / columns
    }

    private func pickerRow(_ row: Int) -> some View {
        HStack(spacing: innerPadding) {
            ForEach(0..<columns, id: \.self) { column in
                pickerButton(row: row, column: column)
            }
        }
    }

    private func pickerButton(row: Int, column: Int) -> some View {
        let index = row * columns + column
        return Group {
            if elements.indices.contains(index) {
                let element = elements[index]
                Button {
                    internalSelection = element
                } label: {
                    ZStack {
                        PickerSelection(isActive: internalSelection == element)
                        content(element)
                    }
                }
                .accessibilityAddTraits(internalSelection == element ? .isSelected : [])
                .disabled(isDisabled(element))
            } else {
                Color.clear
                    .luminareSurface(style: .flat)
                    .luminareFilledStates(.none)
            }
        }
        .luminareRoundingBehavior(
            topLeading: row == 0 && column == 0 && topLeadingRounded,
            topTrailing: row == 0 && column == columns - 1 && topTrailingRounded,
            bottomLeading: row == rows - 1 && column == 0 && bottomLeadingRounded,
            bottomTrailing: row == rows - 1 && column == columns - 1 && bottomTrailingRounded
        )
    }

    private func isDisabled(_ element: V) -> Bool {
        (element as? LuminareSelectionData)?.isSelectable == false
    }
}

// Read the radii resolved by the button surface, including any section inset.
private struct PickerSelection: View {
    @Environment(\.luminareCornerRadii) private var cornerRadii
    @Environment(\.luminareAnimation) private var animation
    let isActive: Bool

    var body: some View {
        let shape = UnevenRoundedRectangle(cornerRadii: cornerRadii)
        shape
            .fill(.tint.opacity(isActive ? 0.15 : 0))
            .overlay {
                shape.strokeBorder(.tint, lineWidth: isActive ? 1.5 : 0)
                    .animation(animation, value: isActive)
            }
    }
}

// MARK: - Preview

@available(macOS 15.0, *)
#Preview(
    "LuminarePicker",
    traits: .sizeThatFitsLayout
) {
    @Previewable @State var selection = 42

    LuminareSection {
        LuminarePicker(
            elements: Array(32...42),
            selection: $selection
        ) { num in
            VStack {
                Image(systemName: "\(num).circle")
                    .font(.title)
                Text("\(num)")
            }
            .frame(height: 70)
            .background(.red)
        }
        .luminareRoundingBehavior(top: true)
        .luminareContentSize(hasFixedHeight: true)

        LuminarePicker(
            elements: Array(32 ..< 36),
            selection: $selection
        ) { num in
            Text("\(num)")
        }
        .luminareRoundingBehavior(bottom: true)
    }
}
