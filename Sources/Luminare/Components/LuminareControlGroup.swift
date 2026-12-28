import SwiftUI
import VariadicViews

/// Groups adjacent controls without adding a background, padding, or a button style.
/// Nest a horizontal group inside a vertical one to round just the perimeter of the combined layout.
public struct LuminareControlGroup<Content: View>: View {
    private let axis: Axis
    private let spacing: CGFloat
    private let content: Content

    public init(_ axis: Axis = .horizontal, spacing: CGFloat = 4, @ViewBuilder content: () -> Content) {
        self.axis = axis
        self.spacing = spacing
        self.content = content()
    }

    public var body: some View {
        UnaryVariadicView(content) { children in
            let layout = axis == .horizontal
                ? AnyLayout(HStackLayout(spacing: spacing))
                : AnyLayout(VStackLayout(spacing: spacing))
            let first = children.first?.id
            let last = children.last?.id
            layout {
                ForEach(children) { child in
                    child.luminareGroupPosition(axis, first: child.id == first, last: child.id == last)
                }
            }
        }
        .luminareGroupMember()
    }
}

extension View {
    // Intersect, never replace, the exposed edges inherited from the enclosing row or group.
    func luminareGroupPosition(_ axis: Axis, first: Bool, last: Bool) -> some View {
        transformEnvironment(\.luminareTopLeadingRounded) { $0 = $0 && first }
            .transformEnvironment(\.luminareTopTrailingRounded) { $0 = $0 && (axis == .horizontal ? last : first) }
            .transformEnvironment(\.luminareBottomLeadingRounded) { $0 = $0 && (axis == .horizontal ? first : last) }
            .transformEnvironment(\.luminareBottomTrailingRounded) { $0 = $0 && last }
    }

    func luminareGroupMember() -> some View {
        modifier(ControlGroupMember())
    }

    func luminareRowControls() -> some View {
        modifier(RowControls())
    }
}

// Rows accept arbitrary content, including nested HStacks and labels. Only surfaced
// controls participate. Reduce to the two ends instead of measuring or tracking every frame.
private struct SurfaceEnds: Equatable, PreferenceKey {
    var first: Namespace.ID?
    var last: Namespace.ID?
    static var defaultValue: Self { .init() }

    static func reduce(value: inout Self, nextValue: () -> Self) {
        let next = nextValue()
        value.first = value.first ?? next.first
        value.last = next.last ?? value.last
    }
}

private extension EnvironmentValues {
    @Entry var composeSurfaceEnds: SurfaceEnds?
}

private struct RowControls: ViewModifier {
    @State private var ends = SurfaceEnds()

    func body(content: Content) -> some View {
        content.environment(\.composeSurfaceEnds, ends)
            .onPreferenceChange(SurfaceEnds.self) { value in
                // A single surface already inherits every edge. Avoid a second update for it.
                let next = value.first == value.last ? SurfaceEnds() : value
                if next != ends { ends = next }
            }
            .transformPreference(SurfaceEnds.self) { $0 = .init() }
    }
}

private struct ControlGroupMember: ViewModifier {
    @Environment(\.composeSurfaceEnds) private var ends
    @Namespace private var id

    @ViewBuilder func body(content: Content) -> some View {
        if let ends {
            content
                .environment(\.composeSurfaceEnds, nil)
                .luminareGroupPosition(
                    .horizontal,
                    first: ends.first == nil || ends.first == id,
                    last: ends.last == nil || ends.last == id
                )
                .preference(key: SurfaceEnds.self, value: .init(first: id, last: id))
        } else {
            content
        }
    }
}
