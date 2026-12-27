# ``Luminare/LuminareSection``

@Row {
    @Column {
        It's intuitive to use and is much like a SwiftUI `Section` specially designed for ``Luminare``.
        
        Direct children of the content will be separated by horizontal dividers just as expected.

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
