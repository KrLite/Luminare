//
//  LuminareForm.swift
//  Luminare
//
//  Created by Kai Azim on 2026-05-13.
//

import SwiftUI

public enum LuminareFormLayout: Equatable, Hashable, Codable, Sendable {
    case none
    @available(macOS 15.0, *)
    case form
    case stacked
}

enum LuminareFormViewport: Hashable {
    case scroll
}

private struct FormScrollEdge: ViewModifier {
    static let gap: CGFloat = 8
    let hasFixedHeader: Bool

    func body(content: Content) -> some View {
        if #available(macOS 14.0, *), hasFixedHeader {
            // Only fade overflow; the viewport and its pinning origin stay unchanged.
            content.scrollClipDisabled()
                .padding(.top, Self.gap)
                .mask {
                    VStack(spacing: 0) {
                        LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                            .frame(height: Self.gap)
                        Color.black
                    }
                }
                .padding(.top, -Self.gap)
        } else {
            content.clipped()
        }
    }
}

public struct LuminareForm<Content>: View where Content: View {
    @Environment(\.luminareFormLayout) private var layout
    @Environment(\.luminareFormSpacing) private var spacing

    @ViewBuilder private var content: () -> Content
    private let pinsSectionHeaders: Bool
    private let fixedHeader: AnyView?

    @State private var luminareClickedOutside = false

    /// Initializes a ``LuminareForm``.
    ///
    /// - Parameters:
    ///   - content: the content view.
    public init(
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.content = content
        self.pinsSectionHeaders = false
        self.fixedHeader = nil
    }

    /// A scrolling form whose `LuminareSection` headers can pin below the pane title.
    public init(pinsSectionHeaders: Bool, @ViewBuilder content: @escaping () -> Content) {
        self.content = content
        self.pinsSectionHeaders = pinsSectionHeaders
        self.fixedHeader = nil
    }

    /// Places controls above the scroll viewport, independent of the current section.
    public init(
        pinsSectionHeaders: Bool = false,
        @ViewBuilder fixedHeader: () -> some View,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.content = content
        self.pinsSectionHeaders = pinsSectionHeaders
        self.fixedHeader = AnyView(fixedHeader())
    }

    public var body: some View {
        Group {
            if fixedHeader != nil || pinsSectionHeaders {
                VStack(alignment: .leading, spacing: 0) {
                    if let fixedHeader {
                        fixedHeader
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.bottom, FormScrollEdge.gap)
                    }
                    ScrollViewReader { proxy in
                        AutoScrollView(showsIndicators: false) {
                            LazyVStack(alignment: .leading, spacing: spacing, pinnedViews: pinsSectionHeaders ? [.sectionHeaders] : []) {
                                content()
                            }
                            .environment(\.luminareSectionScrollProxy, proxy)
                            .padding(.bottom, 16)
                            .background(content: clickedOutsideObserver)
                        }
                        .coordinateSpace(name: LuminareFormViewport.scroll)
                        .modifier(FormScrollEdge(hasFixedHeader: fixedHeader != nil))
                    }
                }
                .padding([.horizontal, .top], 16)
                .luminareListFixedHeight(until: .infinity)
                .environment(\.luminarePinsSectionHeaders, pinsSectionHeaders)
                .luminareSectionLayout(pinsSectionHeaders ? .section : .stacked)
            } else {
                standardForm
            }
        }
        .environment(\.luminareClickedOutside, luminareClickedOutside)
        .background(content: clickedOutsideObserver)
    }

    @ViewBuilder private var standardForm: some View {
        switch layout {
        case .none:
            content()
        case .form:
            if #available(macOS 15.0, *) {
                Form {
                    content()
                }
                .formStyle(.luminare)
            }
        case .stacked:
            AutoScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: spacing) {
                    content()
                }
                .padding(16)
                .background(content: clickedOutsideObserver)
            }
        }
    }

    private func clickedOutsideObserver() -> some View {
        Color.white.opacity(0.0001)
            .onTapGesture {
                luminareClickedOutside.toggle()
            }
            .ignoresSafeArea()
    }
}
