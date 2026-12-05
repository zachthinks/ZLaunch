import AppKit
import SwiftUI

@main
@MainActor
struct SecureItemsRowPreview {
    enum PreviewError: Error {
        case missingOutputDirectory
        case imageUnavailable(String)
    }

    static func main() throws {
        guard CommandLine.arguments.count == 2 else { throw PreviewError.missingOutputDirectory }
        let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.regular)
        NSApp.finishLaunching()
        let sizes: [(String, InterfaceMetrics)] = [
            ("standard", InterfaceSize.standard.metrics),
            ("large", InterfaceSize.large.metrics),
            ("larger", InterfaceSize.larger.metrics)
        ]
        for (sizeName, metrics) in sizes {
            for dark in [false, true] {
                NSApp.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
                for selected in [false, true] {
                    for revealed in [false, true] {
                        let name = [
                            sizeName, dark ? "dark" : "light",
                            selected ? "selected" : "unselected", revealed ? "revealed" : "masked"
                        ].joined(separator: "-")
                        let content = PreviewRows(selected: selected, revealed: revealed)
                            .environment(\.metrics, metrics)
                            .environment(\.colorScheme, dark ? .dark : .light)
                            .foregroundStyle(Theme.Colors.textPrimary)
                            .padding(12)
                            .frame(width: metrics.size.panelWidth)
                            .background(Theme.Colors.classicBarSurface)
                            .fixedSize(horizontal: false, vertical: true)
                        let hosting = NSHostingView(rootView: content)
                        hosting.appearance = NSApp.appearance
                        hosting.frame = NSRect(x: 0, y: 0, width: metrics.size.panelWidth, height: 600)
                        let window = NSWindow(
                            contentRect: hosting.frame, styleMask: [.titled, .closable],
                            backing: .buffered, defer: false)
                        window.isReleasedWhenClosed = false
                        window.title = "Synthetic Secure Items Preview — " + name
                        window.appearance = NSApp.appearance
                        window.contentView = hosting
                        window.center()
                        window.makeKeyAndOrderFront(nil)
                        NSApp.activate()
                        RunLoop.main.run(until: Date().addingTimeInterval(0.15))
                        hosting.layoutSubtreeIfNeeded()
                        window.setContentSize(hosting.fittingSize)
                        RunLoop.main.run(until: Date().addingTimeInterval(0.15))
                        hosting.layoutSubtreeIfNeeded()
                        hosting.displayIfNeeded()
                        guard let bitmap = hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds)
                        else { throw PreviewError.imageUnavailable(name) }
                        hosting.cacheDisplay(in: hosting.bounds, to: bitmap)
                        guard let png = bitmap.representation(using: .png, properties: [:])
                        else { throw PreviewError.imageUnavailable(name) }
                        let destination = output.appendingPathComponent(name + ".png")
                        try png.write(to: destination, options: .atomic)
                        print("\(name): \(bitmap.pixelsWide) × \(bitmap.pixelsHigh) pixels")
                        window.close()
                    }
                }
            }
        }
    }
}

private struct PreviewRows: View {
    let selected: Bool
    let revealed: Bool

    private let samples = [
        SecureItem(name: "Demo API key", value: "DEMO_ONLY_NOT_A_REAL_SECRET_12345", tags: ["Demo", "Development"]),
        SecureItem(name: "Example project", value: "https://example.invalid/demo", tags: ["Links"]),
        SecureItem(name: "A longer synthetic item name to inspect title and tag compression",
                   value: "Line one of a synthetic note.\nLine two has no personal information.",
                   tags: ["Work", "Reference", "Demonstration"]),
        SecureItem(name: "Untagged item", value: "SYNTHETIC_PREVIEW_VALUE")
    ]

    var body: some View {
        VStack(spacing: 4) {
            ForEach(samples) { item in
                SecureItemRow(
                    item: item, isSelected: selected, isRevealed: revealed,
                    select: {}, copy: {}, reveal: {})
            }
        }
    }
}
