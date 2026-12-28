//
//  LuminareSection.swift
//  Luminare
//
//  Created by Kai Azim on 2024-04-01.
//

import SwiftUI

public enum LuminareSectionLayout: Hashable, Equatable, Codable, Sendable {
    case section
    case stacked
}

extension EnvironmentValues {
    @Entry var luminarePinsSectionHeaders = false
    @Entry var luminareSectionScrollProxy: ScrollViewProxy? = nil
}

// MARK: - Section

/// A stylized content wrapper with a header and a footer.
public struct LuminareSection<Header, Content, Footer>: View where Header: View, Content: View, Footer: View {
    // MARK: Environments

    @Environment(\.luminareCornerRadii) private var cornerRadii
    @Environment(\.luminareBorderedStates) private var borderedStates
    @Environment(\.luminareHasDividers) private var hasDividers
    @Environment(\.luminareSectionLayout) private var layout
    @Environment(\.luminarePinsSectionHeaders) private var pinsHeader
    @Environment(\.luminareFormSpacing) private var formSpacing
    @Environment(\.luminareSectionMaxWidth) private var maxWidth

    @Environment(\.luminareSectionScrollProxy) private var scrollProxy
    @Namespace private var headerID
    private let isExpanded: Binding<Bool>?
    private let disclosureLabel: Text?

    private var expanded: Bool { isExpanded?.wrappedValue ?? true }

    @State private var headerHeight: CGFloat = 0
    @State private var visibleTail: CGFloat = 0

    // MARK: Fields

    private let headerSpacing: CGFloat
    private let footerSpacing: CGFloat
    private let outerPadding: CGFloat
    private let clipped: Bool

    @ViewBuilder private var content: () -> Content, header: () -> Header, footer: () -> Footer

    private var showHeader: Bool {
        Header.self != EmptyView.self
    }

    private var showFooter: Bool {
        Footer.self != EmptyView.self
    }

    // MARK: Initializers

    /// Initializes a ``LuminareSection``.
    ///
    /// - Parameters:
    ///   - headerSpacing: the spacing between header and content.
    ///   - footerSpacing: the spacing between footer and content.
    ///   - outerPadding: the padding around the contents.
    ///   - content: the content.
    ///   - header: the header.
    ///   - footer: the footer.
    public init(
        isExpanded: Binding<Bool>? = nil,
        disclosureLabel: Text? = nil,
        headerSpacing: CGFloat = 4,
        footerSpacing: CGFloat = 4,
        outerPadding: CGFloat = 4,
        clipped: Bool = true,
        @ViewBuilder content: @escaping () -> Content,
        @ViewBuilder header: @escaping () -> Header,
        @ViewBuilder footer: @escaping () -> Footer
    ) {
        self.isExpanded = isExpanded
        self.disclosureLabel = disclosureLabel
        self.headerSpacing = headerSpacing
        self.footerSpacing = footerSpacing
        self.outerPadding = outerPadding
        self.clipped = clipped
        self.content = content
        self.header = header
        self.footer = footer
    }

    // MARK: Body

    public var body: some View {
        switch layout {
        case .section where pinsHeader && showHeader:
            Section {
                pinnedContent
            } header: {
                if isExpanded != nil {
                    pinnedHeader
                        .id(headerID)
                        .onChange(of: expanded) { open in
                            if !open { scrollProxy?.scrollTo(headerID) }
                        }
                } else {
                    pinnedHeader
                }
            } footer: {
                wrappedFooter()
            }
        case .section:
            Section {
                wrappedContent()
                    .environment(\.luminarePinsSectionHeaders, false)
                    .environment(\.luminareSectionLayout, pinsHeader ? .stacked : layout)
            } header: {
                wrappedHeader()
            } footer: {
                wrappedFooter()
            }
        case .stacked:
            VStack(alignment: .leading, spacing: 0) {
                wrappedHeader()

                wrappedContent()

                wrappedFooter()
            }
        }
    }

    private var pinnedHeader: some View {
        wrappedHeader()
            .padding(.top, headerSpacing)
            .frame(maxWidth: maxWidth == 0 ? nil : maxWidth, alignment: .leading)
            .background {
                if expanded && borderedStates.contains(.normal) {
                    Color.clear
                        .modifier(LuminareSurfaceModifier(respectsDisablement: false))
                        // Draw the same bottom arc as the rows, then keep only its header slice.
                        .padding(.bottom, -visibleTail)
                        .clipped()
                        .allowsHitTesting(false)
                }
            }
            .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { headerHeight = $0 }
    }

    private var pinnedContent: some View {
        let tailLimit = 2 * max(cornerRadii.bottomLeading, cornerRadii.bottomTrailing) + 1
        let headerHeight = self.headerHeight
        var radii = cornerRadii
        radii.topLeading = 0
        radii.topTrailing = 0
        return VStack(spacing: 0) {
            wrappedContent()
        }
        .environment(\.luminarePinsSectionHeaders, false)
        .luminareSectionLayout(.stacked)
        .luminareCornerRadii(radii)
        // Keep the mask as wide as the header even when the last row disappears.
        .frame(maxWidth: maxWidth == 0 ? nil : maxWidth, alignment: .leading)
        .onGeometryChange(for: CGFloat.self) { geometry in
            let frame = geometry.frame(in: .named(LuminareFormViewport.scroll))
            let remaining = max(0, min(frame.height, frame.maxY - headerHeight))
            return min(remaining, tailLimit)
        } action: { remaining in
            visibleTail = remaining
        }
        .mask {
            // Clip the scrolling rows below their pinned header, including its transparent corners.
            GeometryReader { geometry in
                let top = geometry.frame(in: .named(LuminareFormViewport.scroll)).minY
                Rectangle().offset(y: max(0, headerHeight - top))
            }
        }
        // LazyVStack also inserts its inter-group spacing between a section's header and body.
        .padding(.top, -formSpacing)
    }

    @ViewBuilder private func wrappedContent() -> some View {
        if expanded {
            sectionContent
        }
    }

    private var sectionContent: some View {
        Group {
            if borderedStates.contains(.normal) {
                LuminareSectionStack(hasDividers: hasDividers, content: content)
                    .frame(maxWidth: maxWidth == 0 ? nil : maxWidth)
                    .fixedSize(horizontal: maxWidth == 0, vertical: false)
                    .modifier(SectionContentClipModifier(isClipped: clipped))
                    .compositingGroup()
                    .environment(\.luminareIsInsideSection, true)
                    // A pinned header occupies the top of the surface, above the first padded row.
                    .luminareRoundingBehavior(top: !(pinsHeader && showHeader), bottom: true)
                    .modifier(LuminareSurfaceModifier(respectsDisablement: false))
            } else {
                content()
                    .modifier(SectionContentClipModifier(isClipped: clipped))
            }
        }
        .padding(.top, showHeader && !pinsHeader ? outerPadding : 0)
        .padding(.bottom, showFooter ? outerPadding : 0)
    }

    @ViewBuilder private func wrappedHeader() -> some View {
        if showHeader {
            if let isExpanded {
                DisclosureHeader(isExpanded: isExpanded, disclosureLabel: disclosureLabel, label: header)
                    .padding(.bottom, headerSpacing)
            } else {
                header()
                    .foregroundStyle(.secondary)
                    .padding(.bottom, headerSpacing)
                    .padding(.horizontal, outerPadding)
                    .padding(.leading, cornerRadii.topLeading / 2)
                    .padding(.trailing, cornerRadii.topTrailing / 2)
            }
        }
    }

    @ViewBuilder private func wrappedFooter() -> some View {
        if showFooter && expanded {
            footer()
                .foregroundStyle(.secondary)
                .padding(.top, footerSpacing)
                .padding(.horizontal, outerPadding)
                .padding(.leading, cornerRadii.bottomLeading / 2)
                .padding(.trailing, cornerRadii.bottomTrailing / 2)
        }
    }
}

/// An inline disclosure for secondary details, without a section surface or row padding.
public struct LuminareDisclosure<Label: View, Content: View>: View {
    @Binding private var isExpanded: Bool
    private let content: () -> Content
    private let label: () -> Label

    public init(
        isExpanded: Binding<Bool>,
        @ViewBuilder content: @escaping () -> Content,
        @ViewBuilder label: @escaping () -> Label
    ) {
        self._isExpanded = isExpanded
        self.content = content
        self.label = label
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            DisclosureHeader(isExpanded: $isExpanded, disclosureLabel: nil, label: label, inline: true)
            if isExpanded { content().transition(.opacity) }
        }
    }
}

private struct DisclosureHeader<Label: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.luminareAnimation) private var animation
    @Environment(\.isEnabled) private var isEnabled
    @Binding var isExpanded: Bool
    let disclosureLabel: Text?
    let label: () -> Label
    var inline = false
    @State private var hovering = false

    private func toggle() {
        withAnimation(reduceMotion ? nil : animation) { isExpanded.toggle() }
    }

    private var arrow: some View {
        Image(systemName: "chevron.forward")
            .imageScale(.small)
            .rotationEffect(.degrees(isExpanded ? 90 : 0))
    }

    private var stateDescription: Text { isExpanded ? Text("Expanded") : Text("Collapsed") }

    var body: some View {
        if let disclosureLabel {
            HStack(spacing: 4) {
                Button(action: toggle) {
                    arrow.frame(width: 24, height: 24).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(disclosureLabel)
                .accessibilityValue(stateDescription)
                label()
            }
        } else {
            rowButton
        }
    }

    private var rowButton: some View {
        Button(action: toggle) {
            HStack(spacing: inline ? 4 : nil) {
                label()
                if !inline { Spacer(minLength: 4) }
                arrow.accessibilityHidden(true)
            }
            .foregroundStyle(isEnabled && hovering ? .primary : .secondary)
            .padding(.horizontal, inline ? 0 : 12)
            .frame(minHeight: inline ? nil : 24)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .accessibilityValue(stateDescription)
    }
}

private struct SectionContentClipModifier: ViewModifier {
    @Environment(\.luminareCornerRadii) private var cornerRadii
    @Environment(\.luminareBorderedStates) private var borderedStates
    let isClipped: Bool

    func body(content: Content) -> some View {
        if !isClipped {
            content
        } else if borderedStates.contains(.normal) {
            content.clipShape(.rect(cornerRadii: cornerRadii).inset(by: 1))
        } else {
            content.clipped()
        }
    }
}

// MARK: - Preview

@available(macOS 15.0, *)
#Preview(
    "LuminareSection",
    traits: .sizeThatFitsLayout
) {
    LuminareSection {
        VStack {
            Image(systemName: "apple.logo")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(height: 32)
                .foregroundStyle(.secondary)
        }
        .frame(height: 100)

        LuminareButton(
            "Button",
            "Click Me!"
        ) {}

        Text("""
        Lorem eu cupidatat consectetur cupidatat est labore irure dolore dolore deserunt consequat. \
        Proident non est aliquip consectetur quis dolor. Incididunt aute do ea fugiat dolor. \
        Cillum cillum enim exercitation dolor do. \
        Deserunt ipsum aute non occaecat commodo adipisicing non. In est incididunt esse et.
        """)
        .padding(8)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    } header: {
        HStack(alignment: .bottom) {
            Text("Section Header")

            Spacer()

            HStack(alignment: .bottom) {
                Button {} label: {
                    Image(systemName: "square.and.arrow.up")
                        .foregroundStyle(.tint)
                }

                Button {} label: {
                    Image(systemName: "location")
                }
            }
            .buttonStyle(.borderless)
        }
    } footer: {
        HStack {
            Text("Section Footer")

            Spacer()
        }
    }
    .frame(width: 450)
}
