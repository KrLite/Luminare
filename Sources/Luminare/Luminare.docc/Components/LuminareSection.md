# ``Luminare/LuminareSection``

@Row {
    @Column {
        It's intuitive to use and is much like a SwiftUI `Section` specially designed for ``Luminare``.
        
        Direct children are separated by horizontal dividers. The first and last rows automatically follow the section’s outer corners. A single row gets both edges. Use `.luminareRoundingBehavior` on a row to override individual corners.

        Pass an expansion binding to make the entire header toggle the section. For a custom title, use `LuminareSection(isExpanded: $expanded) { ... } header: { ... }` with a noninteractive label.

        For interactive headers, pass `disclosureLabel: Text(name)` after `isExpanded:`. Only the leading arrow toggles the section; the header remains independent.

        ```swift
        LuminareSection("Advanced", isExpanded: $expanded) {
            LuminareToggle("Enable logging", isOn: $logging)
        }
        ```
        
        ```swift
        LuminareSection {
            // Content
        } header: {
            // Header
        } footer: {
            // Footer
        }
        ```
    }
    
    @Column {
        ![LuminareSection](LuminareSection)
    }
}
