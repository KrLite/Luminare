import AppKit
import Luminare
import SwiftUI
import Testing

@MainActor
struct LuminareDynamicPickerTests {
    @Test(arguments: [true, false])
    func emptyPickerCanLoadOptions(compact: Bool) {
        _ = NSApplication.shared
        var selection = 2
        let binding = Binding(get: { selection }, set: { selection = $0 })
        @ViewBuilder func picker(_ options: [Int]) -> some View {
            if compact {
                LuminarePicker(compactElements: options, selection: binding) { Text("\($0)") }
            } else {
                LuminarePicker(elements: options, selection: binding, columns: 2) { Text("\($0)") }
            }
        }

        let host = NSHostingView(rootView: picker([]))
        #expect(host.fittingSize.height == 0)
        host.rootView = picker([3, 2, 1])
        #expect(host.fittingSize.height > 0)
        #expect(selection == 2)
    }

    @Test func sliderSurvivesRemovedSelectionsWithoutWritingBack() {
        _ = NSApplication.shared
        var selection = 2
        var writes: [Int] = []
        let binding = Binding(get: { selection }, set: { writes.append($0) })
        func picker(_ options: [Int]) -> some View {
            LuminareSliderPicker("Preset", options, selection: binding) { value in
                Text("\(value)")
            }
            .frame(width: 320)
        }

        let host = NSHostingView(rootView: picker([1, 2, 3]))
        let height = host.fittingSize.height
        selection = 3
        for options in [[1, 3], [3], [], [1, 2], [3, 2, 1]] {
            host.rootView = picker(options)
            #expect(host.fittingSize.height == height)
        }
        #expect(writes.isEmpty)
    }
}
