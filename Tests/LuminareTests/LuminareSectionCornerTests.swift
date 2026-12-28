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

    @Test(arguments: [LayoutDirection.leftToRight, .rightToLeft])
    func neighboringSurfacesIntersectTheirExposedEdges(_ direction: LayoutDirection) async throws {
        _ = NSApplication.shared
        let samples = Samples()
        func rows(pair: Bool) -> some View {
            VStack {
                LuminareSection {
                    LuminareCompose("Actions") {
                        HStack {
                            Text("Status")
                            Button {} label: { samples.label("a") }
                            if pair { Button {} label: { samples.label("b") } }
                        }
                        .buttonStyle(.luminare)
                    }
                }
                LuminareSection {
                    HStack {
                        Text("Actions")
                        Spacer()
                        Button {} label: { samples.label("first") }
                        Button {} label: { samples.label("second") }
                    }
                    .buttonStyle(.luminare)
                    LuminareButton("Title", content: { samples.label("single") }, action: {})
                }
                LuminareControlGroup(.vertical, spacing: 8) {
                    LuminareButtonRow {
                        Button {} label: { samples.label("manage") }
                        Button {} label: { samples.label("reveal") }
                    }
                    Button {} label: { samples.label("more") }.buttonStyle(.luminare)
                }
                LuminareControlGroup {
                    ForEach(0..<3, id: \.self) { index in
                        samples.label("small\(index)").luminareSurface()
                    }
                }
                .luminareCornerRadius(2)
            }
            .environment(\.layoutDirection, direction)
            .frame(width: 360, height: 340)
        }
        let host = NSHostingView(rootView: rows(pair: true))
        let window = NSWindow(
            contentRect: .init(x: -5000, y: -5000, width: 360, height: 340),
            styleMask: .titled, backing: .buffered, defer: false
        )
        window.contentView = host
        window.orderFront(nil)
        defer { window.orderOut(nil) }
        try await samples.waitForLayout(in: host, matching: ["a": [8, 4, 8, 4], "first": [8, 4, 4, 4]])
        #expect(samples.corners["b"] == [4, 8, 4, 8])
        #expect(samples.corners["second"] == [4, 8, 4, 4])
        #expect(samples.corners["single"] == [4, 4, 8, 8])
        #expect(samples.corners["manage"] == [12, 4, 4, 4])
        #expect(samples.corners["reveal"] == [4, 12, 4, 4])
        #expect(samples.corners["more"] == [4, 4, 12, 12])
        #expect(samples.corners["small1"] == [2, 2, 2, 2])
        host.rootView = rows(pair: false)
        try await samples.waitForLayout(in: host, matching: ["a": [8, 8, 8, 8]])
    }

    @Test func sliderValuesStayRoundAndGridFieldsFollowTheirAxis() async throws {
        _ = NSApplication.shared
        let samples = Samples()
        func controls(horizontal: Bool) -> some View {
            VStack {
                LuminareSection {
                    LuminareSliderPicker("Interval", [5, 10], selection: .constant(10)) { _ in
                        samples.label("picker").frame(width: 72, height: 20).luminareSurface()
                    }
                    LuminareSlider("Scale", value: .constant(1.0), in: 0...2, format: .number) { value in
                        value.background(samples.label("slider").luminareSurface())
                    }
                }
                LuminareSection {
                    Grid {
                        ForEach(0..<3) { index in
                            GridRow {
                                Text("Field \(index)")
                                samples.label("field\(index)").frame(width: 88, height: 24).luminareSurface()
                            }
                        }
                    }
                }
                LuminareSection {
                    let layout = horizontal ? AnyLayout(HStackLayout()) : AnyLayout(VStackLayout())
                    layout {
                        samples.label("one").frame(width: 60, height: 24).luminareSurface()
                        samples.label("two").frame(width: 60, height: 24).luminareSurface()
                    }
                }
            }
            .frame(width: 340, height: 400)
        }
        let host = NSHostingView(rootView: controls(horizontal: false))
        let window = NSWindow(
            contentRect: .init(x: -5000, y: -5000, width: 340, height: 400),
            styleMask: .titled, backing: .buffered, defer: false
        )
        window.contentView = host
        window.orderFront(nil)
        defer { window.orderOut(nil) }
        try await samples.waitForLayout(in: host, matching: [
            "field0": [8, 8, 4, 4], "field1": [4, 4, 4, 4], "field2": [4, 4, 8, 8],
            "one": [8, 8, 4, 4], "two": [4, 4, 8, 8]
        ])
        for name in ["picker", "slider"] {
            let radii = try #require(samples.corners[name])
            #expect(radii == [8, 8, 8, 8])
        }
        host.rootView = controls(horizontal: true)
        try await samples.waitForLayout(in: host, matching: ["one": [8, 4, 8, 4], "two": [4, 8, 4, 8]])
    }

    @MainActor private final class Samples {
        var corners: [String: [CGFloat]] = [:]

        func waitForLayout(in host: NSView, matching expected: [String: [CGFloat]]) async throws {
            // Other window tests can occupy the main actor before SwiftUI delivers row preferences.
            for _ in 0..<20 {
                host.layoutSubtreeIfNeeded()
                if expected.allSatisfy({ corners[$0.key] == $0.value }) { return }
                try await Task.sleep(for: .milliseconds(10))
            }
            for (key, radii) in expected {
                let actual = corners[key]
                #expect(actual == radii, "Unexpected corners for \(key)")
            }
        }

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
