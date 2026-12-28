//
//  LuminareWindow.swift
//  Luminare
//
//  Created by Kai Azim on 2024-09-29.
//

import SwiftUI

/// Owns one content-sized window until it closes. Keep the controller for subsequent presentations.
@MainActor
public final class LuminareWindowController {
    public private(set) var window: LuminareWindow?
    private let content: () -> AnyView
    private let onShow: (LuminareWindow) -> Void
    private let onClose: () -> Void

    public init(
        onShow: @escaping (LuminareWindow) -> Void = { _ in },
        onClose: @escaping () -> Void = {},
        @ViewBuilder content: @escaping () -> some View
    ) {
        self.content = { AnyView(content()) }
        self.onShow = onShow
        self.onClose = onClose
    }

    public func show() {
        let window = self.window ?? LuminareWindow(_internalConfiguration: (), onClose: { [weak self] in
            self?.window = nil
            self?.onClose()
        }, content: content)
        window.isReleasedWhenClosed = false
        self.window = window
        if NSApp.isHidden { NSApp.unhide(nil) }
        if window.isMiniaturized { window.deminiaturize(nil) }
        window.makeKeyAndOrderFront(nil)
        if !NSApp.isActive {
            if #available(macOS 14, *) { NSApp.activate() } else { NSApp.activate(ignoringOtherApps: true) }
        }
        onShow(window)
    }

    public func close() {
        window?.performClose(nil)
    }
}

/// A stylized window with a materialized appearance.
public class LuminareWindow: LuminareStyledWindow {
    private let resizeAnimator: LuminareWindowResizeAnimator
    private let windowCanBecomeMain: Bool
    private let closesOnDefocus: Bool
    private let initialOrigin: ((CGRect) -> CGPoint)?
    private var onClose: (() -> ())?
    var preventsDismissal = false
    var isFloatingModal = false
    private var hasPositionedWindow = false

    private var hasNestedModal: Bool {
        isFloatingModal && childWindows?.contains { ($0 as? LuminareWindow)?.isFloatingModal == true } == true
    }

    /// Initializes a ``LuminareWindow`` that uses the system's window corner radius.
    ///
    /// Because the corner radius isn't overridden, macOS can still adjust it, such as rounding the window's corners to match a display's rounded corners.
    /// To use a specific corner radius instead, use ``LuminareCustomCornerRadiusWindow``.
    ///
    /// - Parameters:
    ///   - titleBarButtonConfiguration: The titlebar button padding and spacing.
    ///   - content: the content view of the window, wrapped in a ``LuminareView``.
    public convenience init(
        titleBarButtonConfiguration: LuminareTitleBarButtonConfiguration? = .default,
        content: @escaping () -> some View
    ) {
        self.init(
            _internalConfiguration: (),
            titleBarButtonConfiguration: titleBarButtonConfiguration,
            content: content
        )
    }

    /// Initializes a ``LuminareWindow``.
    ///
    /// - Parameters:
    ///   - titleBarButtonConfiguration: The titlebar button padding and spacing.
    ///   - level: The AppKit window level.
    ///   - canBecomeMain: Whether the window can become the main window.
    ///   - closesOnDefocus: Whether the window closes when it resigns key status.
    ///   - dragRegionHeight: A top-edge region that can drag the window.
    ///   - initialOrigin: Optional initial origin provider after first sizing.
    ///   - onClose: A callback invoked when the window closes.
    ///   - content: the content view of the window, wrapped in a ``LuminareView``.
    init(
        _internalConfiguration _: () = (),
        titleBarButtonConfiguration: LuminareTitleBarButtonConfiguration? = .default,
        canBecomeMain: Bool = true,
        closesOnDefocus: Bool = false,
        initialOrigin: ((CGRect) -> CGPoint)? = nil,
        onClose: (() -> ())? = nil,
        content: @escaping () -> some View
    ) {
        self.resizeAnimator = .init()
        self.windowCanBecomeMain = canBecomeMain
        self.closesOnDefocus = closesOnDefocus
        self.initialOrigin = initialOrigin
        self.onClose = onClose

        super.init(
            contentRect: .zero,
            styleMask: [.titled, .fullSizeContentView, .closable],
            backing: .buffered,
            defer: false
        )

        let luminareView = LuminareWindowHostingView(
            rootView: LuminareWindowMeasuredContentView(content: content) { [weak self] in
                self?.setSize($0)
            }
        )
        let view = LuminareWindowHostingContainerView(hostedView: luminareView)

        self.titleBarButtonConfiguration = titleBarButtonConfiguration
        alphaValue = 0
        contentView = view
        contentView?.wantsLayer = true
        titlebarAppearsTransparent = true
        titleVisibility = .hidden
        layoutIfNeeded()
        resizeAnimator.onUpdate = { [weak self] size in
            self?.applyContentSize(size)
        }

        DispatchQueue.main.async { [weak self, weak luminareView] in
            guard let self, !self.hasPositionedWindow, let luminareView else {
                return
            }

            snapToInitialSize(luminareView.fittingSize)
        }
    }

    func setSize(_ size: CGSize) {
        let newSize = CGSize(
            width: ceil(size.width),
            height: ceil(size.height)
        )

        guard newSize.width > 0, newSize.height > 0 else {
            return
        }

        if resizeAnimator.hasNoTarget || NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            snapToInitialSize(newSize)
            return
        }

        resizeAnimator.animate(to: newSize)
    }

    private func snapToInitialSize(_ size: CGSize) {
        let newSize = CGSize(
            width: ceil(size.width),
            height: ceil(size.height)
        )

        guard newSize.width > 0, newSize.height > 0 else {
            return
        }

        resizeAnimator.snap(to: newSize)
        applyContentSize(newSize)
        if !hasPositionedWindow {
            if let initialOrigin {
                setFrameOrigin(initialOrigin(frame))
            } else {
                center()
            }
            alphaValue = 1
            hasPositionedWindow = true
        }
    }

    private func applyContentSize(_ size: CGSize) {
        let newOrigin = NSPoint(
            x: frame.origin.x,
            y: frame.maxY - size.height
        )

        setFrame(.init(origin: newOrigin, size: size), display: true)
    }

    // Ordering children above us does not by itself keep keyboard focus off the exposed parent.
    override public var canBecomeKey: Bool {
        !hasNestedModal
    }

    override public func performClose(_ sender: Any?) {
        if !preventsDismissal, !hasNestedModal { super.performClose(sender) }
    }

    override public func cancelOperation(_ sender: Any?) {
        if isFloatingModal { performClose(sender) } else { super.cancelOperation(sender) }
    }

    override public func close() {
        resizeAnimator.stop()
        let callback = onClose
        onClose = nil
        let presentingWindow = isFloatingModal ? parent : nil
        let shouldRestoreKey = isKeyWindow && NSApp.isActive
        if isFloatingModal {
            presentingWindow?.removeChildWindow(self)
            for case let child as LuminareWindow in childWindows ?? [] where child.isFloatingModal {
                child.close()
            }
        }
        super.close()
        // AppKit may have picked the main window instead of the non-main floating presenter.
        if shouldRestoreKey, let presentingWindow, presentingWindow.isVisible, presentingWindow.canBecomeKey {
            presentingWindow.makeKey()
        }
        callback?()
    }

    override public var canBecomeMain: Bool {
        windowCanBecomeMain
    }

    override public func resignKey() {
        super.resignKey()
        if closesOnDefocus, !preventsDismissal, !hasNestedModal {
            close()
        }
    }
}
