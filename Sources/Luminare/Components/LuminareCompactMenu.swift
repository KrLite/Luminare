import SwiftUI

/// A native menu for rows that mix checked options and commands.
/// Use ``LuminareCompactPicker`` for a single selection without extra actions.
public struct LuminareCompactMenu<Content: View, Label: View>: View {
    @Environment(\.luminareMinHeight) private var minHeight
    @Environment(\.luminareIsInsideSection) private var isInsideSection
    @State private var isHovering = false

    private let showsIndicator: Bool
    private let content: () -> Content
    private let label: () -> Label

    /// Set `showsIndicator` to false for an icon-only command menu. Supply its name with `accessibilityLabel`.
    public init(
        showsIndicator: Bool = true,
        @ViewBuilder content: @escaping () -> Content,
        @ViewBuilder label: @escaping () -> Label
    ) {
        self.showsIndicator = showsIndicator
        self.content = content
        self.label = label
    }

    public var body: some View {
        Menu(content: content) {
            HStack(spacing: 6) {
                label()
                if showsIndicator {
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
            }
            .lineLimit(1)
            .padding(.horizontal, showsIndicator ? 10 : 0)
            .frame(minWidth: minHeight, minHeight: minHeight)
            .contentShape(.rect)
            .luminareSurface(isHovering: isHovering, style: .flat)
            .luminareFilledStates(.all)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .onHover { isHovering = $0 }
        .preference(key: LuminareComposeIgnoreSafeAreaEdgesKey.self, value: isInsideSection ? .trailing : nil)
    }
}
