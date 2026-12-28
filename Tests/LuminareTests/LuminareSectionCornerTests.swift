import AppKit
import Luminare
import SwiftUI
import Testing

@MainActor
struct LuminareSectionCornerTests {
    @Test func paddedControlsFollowOnlyTheOutsideCorners() {
        let samples = Samples()
        let view = VStack {
            LuminareSection {
                Button {} label: { samples.label("only") }
                    .buttonStyle(.luminare)
            }
            LuminareSection("Icon") {
                LuminarePicker(elements: ["left", "middle", "right"], selection: .constant("left"), columns: 3) {
                    samples.label($0)
                }
            }
            LuminareSection {
                Button {} label: { samples.label("first") }
                Button {} label: { samples.label("inner") }
                Button {} label: { samples.label("last") }
                    .luminareRoundingBehavior(bottomTrailing: false)
            }
            .buttonStyle(.luminare)
            LuminareSection {
                LuminarePicker(compactElements: [1, 2], selection: .constant(2)) {
                    samples.label("choice\($0)")
                }
                LuminareButtonRow {
                    Button {} label: { samples.label("start") }
                    Button {} label: { samples.label("end") }
                }
            }
        }
        .luminareCornerRadius(16)
        .frame(width: 320, height: 400)

        _ = NSApplication.shared
        let host = NSHostingView(rootView: view)
        let window = NSWindow(
            contentRect: .init(x: -5000, y: -5000, width: 320, height: 400),
            styleMask: .titled, backing: .buffered, defer: false
        )
        window.contentView = host
        host.layoutSubtreeIfNeeded()

        // The surface insets the 16 pt outer radius by the row's 4 pt padding.
        #expect(samples.corners["only"] == [12, 12, 12, 12])
        #expect(samples.corners["left"] == [12, 4, 12, 4])
        #expect(samples.corners["middle"] == [4, 4, 4, 4])
        #expect(samples.corners["right"] == [4, 12, 4, 12])
        #expect(samples.corners["first"] == [12, 12, 4, 4])
        #expect(samples.corners["inner"] == [4, 4, 4, 4])
        #expect(samples.corners["last"] == [4, 4, 12, 4])
        #expect(samples.corners["choice1"] == [12, 4, 4, 4])
        #expect(samples.corners["choice2"] == [4, 12, 4, 4])
        #expect(samples.corners["start"] == [4, 4, 12, 4])
        #expect(samples.corners["end"] == [4, 4, 4, 12])
    }

    @MainActor private final class Samples {
        var corners: [String: [CGFloat]] = [:]

        func label(_ name: String) -> some View {
            SurfaceLabel { radii in
                self.corners[name] = [radii.topLeading, radii.topTrailing, radii.bottomLeading, radii.bottomTrailing]
            }
        }
    }

    // Read the resolved surface inside the label, where the picker's selection stroke is drawn.
    private struct SurfaceLabel: NSViewRepresentable {
        let record: (RectangleCornerRadii) -> Void

        func makeNSView(context: Context) -> NSView { NSView() }

        func updateNSView(_ nsView: NSView, context: Context) {
            record(context.environment.luminareCornerRadii)
        }
    }
}
