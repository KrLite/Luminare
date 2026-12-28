import SwiftUI

/// A standalone track for toolbars and rows that already display the value.
public struct LuminareCompactSlider<Value: BinaryFloatingPoint>: View where Value.Stride: BinaryFloatingPoint {
    @Environment(\.luminareTintColor) private var tint
    private let title: Text
    private let track: LuminareNativeSlider<Value>

    public init(
        _ title: LocalizedStringKey,
        value: Binding<Value>,
        in range: ClosedRange<Value>,
        step: Value.Stride? = nil,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) {
        self.title = Text(title)
        self.track = LuminareNativeSlider(
            value: value, in: range, step: step, tickStorage: nil, onEditingChanged: onEditingChanged
        )
    }

    public var body: some View {
        track.tint(tint).accessibilityLabel(title)
    }
}

/// A native pair of increment/decrement arrows without a visible label or floating-point conversion.
public struct LuminareCompactStepper<Value: Strideable>: View {
    private let title: Text
    @Binding private var value: Value
    private let bounds: ClosedRange<Value>
    private let step: Value.Stride

    public init(
        _ title: LocalizedStringKey,
        value: Binding<Value>,
        in bounds: ClosedRange<Value>,
        step: Value.Stride = 1
    ) {
        self.title = Text(title)
        self._value = value
        self.bounds = bounds
        self.step = step
    }

    public var body: some View {
        Stepper(value: $value, in: bounds, step: step) { title }
            .labelsHidden()
    }
}
