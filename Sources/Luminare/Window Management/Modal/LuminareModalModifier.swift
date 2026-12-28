//
//  LuminareModalModifier.swift
//  Luminare
//
//  Created by Kai Azim on 2024-04-16.
//

import SwiftUI

// A separate hosting tree is created for each floating modal. The key window can
// be unrelated to the presenter when a binding changes programmatically.
private final class ModalHost {
    weak var window: LuminareWindow?
}

private extension EnvironmentValues {
    @Entry var modalHost: ModalHost?
}

struct LuminareModalModifier<ModalContent>: ViewModifier
    where ModalContent: View {
    @Environment(\.luminareTintColor) private var tintColor
    @Environment(\.luminareModalStyle) private var style
    @Environment(\.luminareModalCornerRadius) private var modalCornerRadius
    @Environment(\.luminareModalPresentation) private var modalPresentation
    @Environment(\.luminareModalClosesOnDefocus) private var modalClosesOnDefocus
    @Environment(\.modalHost) private var modalHost

    @State private var panelController: NSWindowController?

    @Binding var isPresented: Bool
    let blocksParent: Bool
    let preventsDismissal: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ViewBuilder var content: () -> ModalContent

    func body(content: Content) -> some View {
        switch style {
        case .sheet where blocksParent:
            content.sheet(isPresented: $isPresented) {
                LuminareModalView { self.content() }
                    .luminareTint(overridingWith: tintColor)
                    .environment(\.modalHost, nil)
                    .environment(\.luminareDismiss) { isPresented = false }
                    .interactiveDismissDisabled(preventsDismissal)
            }
        case .sheet:
            content
                .onChange(of: preventsDismissal) { disabled in
                    (panelController?.window as? LuminareWindow)?.preventsDismissal = disabled
                }
                // The legacy single-argument onChange captures the previous binding and content.
                // A keyed task uses the current snapshot, including on first appearance on macOS 13.
                .task(id: isPresented) { @MainActor in
                    guard !Task.isCancelled else { return }
                    if isPresented {
                        presentSheet()
                    } else {
                        closeSheet()
                    }
                }
                .onDisappear {
                    isPresented = false
                    closeSheet()
                }
        case let .popover(attachmentAnchor, arrowEdge):
            content
                .popover(
                    isPresented: $isPresented,
                    attachmentAnchor: attachmentAnchor,
                    arrowEdge: arrowEdge
                ) {
                    self.content()
                        .luminareTint(overridingWith: tintColor)
                        .environment(\.modalHost, nil)
                        .environment(\.luminareDismiss) { isPresented = false }
                        .interactiveDismissDisabled(preventsDismissal)
                }
        }
    }

    private func presentSheet() {
        guard panelController?.window == nil else { return }
        let presenter = modalHost?.window
        let parent = presenter ?? NSApp.keyWindow ?? NSApp.mainWindow
        let host = ModalHost()
        let responder = parent?.firstResponder
        let binding = $isPresented
        let modalContent = {
            LuminareModalView {
                content()
                    .luminareTint(overridingWith: tintColor)
                    .environment(\.modalHost, host)
                    .environment(\.luminareDismiss) { binding.wrappedValue = false }
            }
        }
        let initialOrigin: (CGRect) -> CGPoint = { [weak parent] in modalPresentation.origin(of: $0, parent: parent) }
        let onClose = { [weak parent, weak responder] in
            if binding.wrappedValue { binding.wrappedValue = false }
            guard let parent, parent.isVisible, NSApp.isActive,
                  NSApp.keyWindow == nil || parent.isKeyWindow else { return }
            parent.makeKey()
            if let responder, (responder as? NSView)?.window === parent {
                parent.makeFirstResponder(responder)
            }
        }

        // Only override the corner radius when one is specified,
        // so that macOS can otherwise adjust it, such as to match a display's rounded corners
        let panel: LuminareWindow = if let modalCornerRadius {
            LuminareCustomCornerRadiusWindow(
                _internalConfiguration: (),
                cornerRadius: modalCornerRadius,
                titleBarButtonConfiguration: nil,
                canBecomeMain: false,
                closesOnDefocus: modalClosesOnDefocus,
                initialOrigin: initialOrigin,
                onClose: onClose,
                content: modalContent
            )
        } else {
            LuminareWindow(
                _internalConfiguration: (),
                titleBarButtonConfiguration: nil,
                canBecomeMain: false,
                closesOnDefocus: modalClosesOnDefocus,
                initialOrigin: initialOrigin,
                onClose: onClose,
                content: modalContent
            )
        }
        panel.level = .floating
        panel.collectionBehavior.formUnion(.fullScreenAuxiliary)
        panel.animationBehavior = reduceMotion ? .none : .documentWindow
        panel.preventsDismissal = preventsDismissal
        panel.isFloatingModal = true
        host.window = panel

        DispatchQueue.main.async {
            guard binding.wrappedValue, panelController?.window === panel else { return }
            presenter?.addChildWindow(panel, ordered: .above)
            panel.makeKeyAndOrderFront(nil)
            panel.makeFirstResponder(panel.contentView)
        }

        panelController = .init(window: panel)
    }

    private func closeSheet() {
        panelController?.close()
        panelController = nil
    }
}
