import SwiftUI

/// A single icon in a pane header, such as the button that toggles an inspector.
public struct LuminareToolbarButtonStyle: PrimitiveButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        if #available(macOS 26.0, *) {
            Button(role: configuration.role, action: configuration.trigger) {
                configuration.label
                    .font(.title3)
                    .foregroundStyle(Color.primary)
                    .frame(width: 28, height: 28)
            }
            .buttonBorderShape(.circle)
            .buttonStyle(.glass(.regular.interactive()))
            .tint(.clear)
        } else {
            Button(configuration)
                .buttonStyle(.luminare)
                .luminareContentSize(aspectRatio: 1, contentMode: .fit, hasFixedHeight: true)
        }
    }
}

public extension PrimitiveButtonStyle where Self == LuminareToolbarButtonStyle {
    static var luminareToolbar: Self { .init() }
}
