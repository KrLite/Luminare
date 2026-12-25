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

/// Adjacent pane header actions sharing one glass capsule, with independent button targets.
public struct LuminareToolbarButtonGroup<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        if #available(macOS 26.0, *) {
            HStack(spacing: 0) { content }
                .buttonStyle(GroupedToolbarButtonStyle())
                .glassEffect(.regular, in: .capsule)
        } else {
            HStack(spacing: 8) { content }
                .buttonStyle(.luminareToolbar)
        }
    }
}

@available(macOS 26.0, *)
private struct GroupedToolbarButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3)
            .foregroundStyle(Color.primary)
            .frame(width: 36, height: 36)
            .contentShape(.rect)
            .background {
                if configuration.isPressed {
                    Circle().fill(.quaternary)
                }
            }
            .opacity(isEnabled ? 1 : 0.5)
    }
}
