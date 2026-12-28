import AppKit
@testable import Luminare
import SwiftUI
import Testing

@MainActor
struct LuminareNestedModalTests {
    @MainActor private final class State: ObservableObject {
        @Published var showingParent = false
        @Published var showingChild = false
        var renderedChildVisibility = false
        weak var parent: NSWindow?
        weak var child: NSWindow?
    }

    private struct WindowProbe: NSViewRepresentable {
        let record: (NSWindow) -> Void

        func makeNSView(context: Context) -> NSView { NSView() }

        func updateNSView(_ view: NSView, context: Context) {
            DispatchQueue.main.async {
                if let window = view.window { record(window) }
            }
        }
    }

    private struct Parent: View {
        @ObservedObject var state: State

        var body: some View {
            WindowProbe { [showingChild = state.showingChild] window in
                state.parent = window
                state.renderedChildVisibility = showingChild
            }
            .frame(width: 280, height: 200)
            .luminareModal(isPresented: $state.showingChild) {
                WindowProbe { state.child = $0 }
                    .frame(width: 280, height: 120)
            }
        }
    }

    private struct Root: View {
        @ObservedObject var state: State

        var body: some View {
            Color.clear.frame(width: 320, height: 240)
                .luminareModal(isPresented: $state.showingParent) {
                    Parent(state: state)
                }
        }
    }

    @Test func nestedModalProtectsParentUntilDismissed() async throws {
        _ = NSApplication.shared
        let state = State()
        let root = LuminareWindow { Root(state: state) }
        root.isReleasedWhenClosed = false
        defer {
            state.child?.close()
            state.parent?.close()
            root.close()
        }
        root.orderFront(nil)
        state.showingParent = true
        try await waitFor { state.parent?.isVisible == true }
        let parent = try #require(state.parent)
        #expect(parent.parent == nil)

        state.showingChild = true
        try await waitFor { state.renderedChildVisibility && state.child?.isVisible == true }
        let child = try #require(state.child)
        #expect(child.parent === parent)
        #expect(!parent.canBecomeKey)
        parent.performClose(nil)
        #expect(parent.isVisible && child.isVisible)
        child.cancelOperation(nil)
        // Wait for SwiftUI to consume the false value before simulating the next user action.
        try await waitFor { !state.renderedChildVisibility && !child.isVisible }
        #expect(child.parent == nil)
        #expect(parent.canBecomeKey)

        state.showingChild = true
        try await waitFor { state.renderedChildVisibility && state.child?.isVisible == true }
        let reopened = try #require(state.child)
        #expect(reopened.parent === parent)
        state.showingParent = false
        try await waitFor { !parent.isVisible && !reopened.isVisible && !state.showingChild }
        #expect(reopened.parent == nil)
    }

    private func waitFor(sourceLocation: SourceLocation = #_sourceLocation, _ condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now + .seconds(2)
        while !condition(), ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
        try #require(condition(), sourceLocation: sourceLocation)
    }
}
