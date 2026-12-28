import SwiftUI

/// A single surface for contextual actions overlaid on a preview or selection.
public struct LuminareFloatingBar<Content: View>: View {
    private let content: Content

    private let edgeToEdge: Bool

    /// With `edgeToEdge`, give the bar a height and place buttons directly in the builder.
    /// The buttons own the entire capsule, including the space between their labels.
    public init(edgeToEdge: Bool = false, @ViewBuilder content: () -> Content) {
        self.edgeToEdge = edgeToEdge
        self.content = content()
    }

    @ViewBuilder private var controls: some View {
        if edgeToEdge {
            HStack(spacing: 0) { content }.buttonStyle(GroupedToolbarButtonStyle(iconOnly: false))
        } else {
            HStack(spacing: 12) { content }
                .buttonStyle(.borderless)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
        }
    }

    public var body: some View {
        let bar = controls.frame(minHeight: 40)

        if #available(macOS 26.0, *) {
            bar.glassEffect(.regular, in: .capsule)
        } else {
            bar.background(.regularMaterial, in: Capsule())
        }
    }
}
