import AppKit

@MainActor
final class FocusModeBackdropView: NSView {
    private let effect = NSVisualEffectView()
    private let tint = NSView()
    private var tintName: String?

    override init(frame: NSRect) {
        super.init(frame: frame)
        effect.material = .underWindowBackground
        effect.blendingMode = .behindWindow
        effect.state = .active
        effect.autoresizingMask = [.width, .height]
        tint.wantsLayer = true
        tint.autoresizingMask = [.width, .height]
        addSubview(effect)
        addSubview(tint)
    }

    required init?(coder: NSCoder) { nil }

    func update(dimOnly: Bool, tint name: String) {
        guard effect.isHidden != dimOnly || tintName != name else { return }
        tintName = name
        effect.isHidden = dimOnly
        let color: NSColor
        switch name {
        case "warm": color = NSColor(srgbRed: 0.32, green: 0.16, blue: 0.05, alpha: 1)
        case "cool": color = NSColor(srgbRed: 0.05, green: 0.12, blue: 0.28, alpha: 1)
        default: color = .black
        }
        let alpha: CGFloat = dimOnly ? 1 : name == "neutral" ? 0 : 0.15
        tint.layer?.backgroundColor = color.withAlphaComponent(alpha).cgColor
    }
}
