import SwiftUI

/// A single surface for contextual actions overlaid on a preview or selection.
public struct LuminareFloatingBar<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        let bar = HStack(spacing: 12) { content }
            .buttonStyle(.borderless)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(minHeight: 40)

        if #available(macOS 26.0, *) {
            bar.glassEffect(.regular, in: .capsule)
        } else {
            bar.background(.regularMaterial, in: Capsule())
        }
    }
}
