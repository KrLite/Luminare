import SwiftUI

public enum LuminareSearchFieldStyle: Sendable {
    /// A framed control that manages Command-F, Escape and clearing the query.
    case automatic
    /// A borderless field for panels that own their own focus, shortcuts and dismissal.
    case plain
}

/// A single-line search field that updates its binding as you type.
///
/// Command-F focuses the field. Escape clears the query, or releases focus if it's empty.
/// Use `onSubmit` to handle Return.
public struct LuminareSearchField: View {
    @Environment(\.luminareSectionHorizontalPadding) private var horizontalPadding
    @Environment(\.luminareSearchFieldStyle) private var style
    @FocusState private var isFocused: Bool

    @Binding private var text: String
    private let title: Text
    private let prompt: Text?
    private let iconSize: CGFloat = 20
    private let spacing: CGFloat = 4

    @_disfavoredOverload
    public init(_ title: some StringProtocol, text: Binding<String>, prompt: Text? = nil) {
        self.title = Text(title)
        self._text = text
        self.prompt = prompt
    }

    public init(_ titleKey: LocalizedStringKey, text: Binding<String>, prompt: Text? = nil) {
        self.title = Text(titleKey)
        self._text = text
        self.prompt = prompt
    }

    public var body: some View {
        switch style {
        case .automatic:
            framedField
        case .plain:
            HStack(spacing: 11) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                field
            }
        }
    }

    private var field: some View {
        TextField(text: $text, prompt: prompt) { title }
            .textFieldStyle(.plain)
            .accessibilityLabel(title)
    }

    private var framedField: some View {
        HStack(spacing: spacing) {
            field
                .focused($isFocused)
                .onExitCommand {
                    if text.isEmpty {
                        isFocused = false
                    } else {
                        text = ""
                    }
                }

            if !text.isEmpty {
                Button {
                    text = ""
                    isFocused = true
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .frame(width: iconSize, height: iconSize)
                }
                .accessibilityLabel("Clear Search")
            }
        }
        .padding(.leading, iconSize + spacing)
        .padding(.horizontal, horizontalPadding)
        .luminareContentSize(contentMode: .fill, hasFixedHeight: true)
        .background {
            Button {
                isFocused = true
            } label: {
                Image(systemName: "magnifyingglass")
                    .frame(width: iconSize, height: iconSize)
                    .padding(.horizontal, horizontalPadding)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
            .keyboardShortcut("f", modifiers: .command)
            .accessibilityHidden(true)
        }
        .buttonStyle(.luminareIcon)
        .modifier(ToolbarControlSurface())
    }
}

@available(macOS 15.0, *)
#Preview("LuminareSearchField", traits: .sizeThatFitsLayout) {
    @Previewable @State var query = ""

    LuminareSection {
        LuminareSearchField("Search", text: $query)
            .luminareRoundingBehavior(top: true, bottom: true)
    }
    .frame(width: 320)
    .padding()
}
