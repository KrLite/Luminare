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

    func luminareIndependentSurface() -> some View {
        environment(\.rowNeighbors, nil)
    }

    func luminareGroupMember() -> some View {
        modifier(ControlGroupMember())
    }

    func luminareRowControls() -> some View {
        modifier(RowControls())
    }
}

// A single section child can contain a Grid or several stacks. Source order alone cannot
// distinguish a horizontal pair from two fields in successive rows.
private struct RowSurface: Equatable, PreferenceKey {
    let id: Namespace.ID
    let bounds: CGRect

    static var defaultValue: [Self] { [] }

    static func reduce(value: inout [Self], nextValue: () -> [Self]) {
        value.append(contentsOf: nextValue())
    }

    static func resolve(_ surfaces: [Self], direction: LayoutDirection) -> [Namespace.ID: Edge.Set] {
        guard surfaces.count > 1 else { return [:] }
        var result: [Namespace.ID: Edge.Set] = [:]
        for surface in surfaces where !surface.bounds.isEmpty {
            let frame = surface.bounds
            var neighbors: Edge.Set = []
            for candidate in surfaces where !candidate.bounds.isEmpty && candidate.id != surface.id {
                let other = candidate.bounds
                if frame.minY < other.maxY, other.minY < frame.maxY {
                    if other.maxX <= frame.minX { neighbors.insert(direction == .leftToRight ? .leading : .trailing) }
                    if other.minX >= frame.maxX { neighbors.insert(direction == .leftToRight ? .trailing : .leading) }
                }
                if frame.minX < other.maxX, other.minX < frame.maxX {
                    if other.maxY <= frame.minY { neighbors.insert(.top) }
                    if other.minY >= frame.maxY { neighbors.insert(.bottom) }
                }
            }
            if !neighbors.isEmpty { result[surface.id] = neighbors }
        }
        return result
    }
}

private struct RowGeometry: Equatable {
    let space: Namespace.ID
    let neighbors: [Namespace.ID: Edge.Set]
}

private extension EnvironmentValues {
    @Entry var rowNeighbors: RowGeometry?
}

private struct RowControls: ViewModifier {
    @Environment(\.layoutDirection) private var direction
    @Namespace private var space
    @State private var neighbors: [Namespace.ID: Edge.Set] = [:]

    func body(content: Content) -> some View {
        content.environment(\.rowNeighbors, RowGeometry(space: space, neighbors: neighbors))
            .coordinateSpace(name: space)
            .onPreferenceChange(RowSurface.self) { surfaces in
                let next = RowSurface.resolve(surfaces, direction: direction)
                if next != neighbors { neighbors = next }
            }
            .transformPreference(RowSurface.self) { $0 = [] }
    }
}

private struct ControlGroupMember: ViewModifier {
    @Environment(\.rowNeighbors) private var row
    @Namespace private var id

    @ViewBuilder func body(content: Content) -> some View {
        if let row {
            let edges = row.neighbors[id] ?? []
            content
                .luminareIndependentSurface()
                .luminareGroupPosition(.horizontal, first: !edges.contains(.leading), last: !edges.contains(.trailing))
                .luminareGroupPosition(.vertical, first: !edges.contains(.top), last: !edges.contains(.bottom))
                .background {
                    GeometryReader { proxy in
                        Color.clear.preference(
                            key: RowSurface.self,
                            value: [.init(id: id, bounds: proxy.frame(in: .named(row.space)))]
                        )
                    }
                }
        } else {
            content
        }
    }
}
