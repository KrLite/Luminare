import SwiftUI

extension EnvironmentValues {
    @Entry var luminareToolbarControls = false
}

public extension View {
    /// Use toolbar search and segmented controls. Enabled automatically in pane headers.
    func luminareToolbarControls(_ enabled: Bool = true) -> some View {
        environment(\.luminareToolbarControls, enabled)
    }
}

struct ToolbarControlSurface: ViewModifier {
    @Environment(\.luminareToolbarControls) private var toolbar

    func body(content: Content) -> some View {
        if #available(macOS 26.0, *), toolbar {
            content
                .environment(\.luminareMinHeight, 36)
                .environment(\.luminareHasDividers, false)
                .frame(height: 36)
                .glassEffect(.regular, in: .capsule)
        } else {
            content.luminareSurface(style: .flat)
        }
    }
}

/// A pane action with a visible title rather than a square icon target.
public struct LuminareToolbarTextButtonStyle: PrimitiveButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        if #available(macOS 26.0, *) {
            Button(configuration)
                .buttonBorderShape(.capsule)
                .buttonStyle(.glass(.regular.interactive()))
                .controlSize(.large)
                .modifier(ToolbarGlassDrag())
        } else {
            Button(configuration).buttonStyle(.luminare)
        }
    }
}

public extension PrimitiveButtonStyle where Self == LuminareToolbarTextButtonStyle {
    static var luminareToolbarText: Self { .init() }
}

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
            .modifier(ToolbarGlassDrag())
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
                .glassEffect(.regular.interactive(), in: .capsule)
                .modifier(ToolbarGlassDrag(grouped: true))
        } else {
            HStack(spacing: 8) { content }
                .buttonStyle(.luminareToolbar)
        }
    }
}

@available(macOS 26.0, *)
private struct ToolbarGlassDrag: ViewModifier {
    var grouped = false
    @GestureState(resetTransaction: Transaction(animation: .snappy(duration: 0.24)))
    private var pull: CGSize = .zero

    func body(content: Content) -> some View {
        let offset = pull
        Group {
            if grouped {
                content.buttonStyle(GroupedToolbarButtonStyle(pull: $pull))
            } else {
                content.modifier(ToolbarDragInput(pull: $pull))
            }
        }
        .visualEffect { view, proxy in
            // Stretch the dragged edge without changing layout or the buttons' hit regions.
            view.scaleEffect(
                x: 1 + abs(offset.width) / max(1, proxy.size.width),
                y: 1 + abs(offset.height) / max(1, proxy.size.height)
            )
            .offset(x: offset.width / 2, y: offset.height / 2)
        }
    }
}

@available(macOS 26.0, *)
private struct ToolbarDragInput: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled
    let pull: GestureState<CGSize>

    func body(content: Content) -> some View {
        content.simultaneousGesture(
            DragGesture(minimumDistance: 1, coordinateSpace: .global)
                .updating(pull) { value, state, _ in
                    let delta = value.translation
                    let resistance = 4 / (16 + hypot(delta.width, delta.height))
                    state = CGSize(width: delta.width * resistance, height: delta.height * resistance)
                },
            isEnabled: isEnabled && !reduceMotion
        )
    }
}

@available(macOS 26.0, *)
private struct GroupedToolbarButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovering = false
    let pull: GestureState<CGSize>

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3)
            .foregroundStyle(Color.primary)
            .frame(width: 36, height: 36)
            .contentShape(.rect)
            .background {
                Circle()
                    .inset(by: 4)
                    .fill(.primary.opacity(configuration.isPressed ? 0.14 : 0.08))
                    .opacity(isEnabled && (configuration.isPressed || isHovering) ? 1 : 0)
            }
            .onHover { isHovering = $0 }
            .opacity(isEnabled ? 1 : 0.5)
            .modifier(ToolbarDragInput(pull: pull))
    }
}
