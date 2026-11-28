import SwiftUI

struct SecureItemRow: View {
    let item: SecureItem
    let isSelected: Bool
    let isRevealed: Bool
    let select: () -> Void
    let copy: () -> Void
    let reveal: () -> Void
    @Environment(\.metrics) private var metrics

    var body: some View {
        VStack(alignment: .leading, spacing: metrics.spacing.sm) {
            HStack(spacing: metrics.spacing.md) {
                HStack(spacing: metrics.spacing.md) {
                    SymbolImage(name: symbol, size: metrics.scaled(16))
                        .frame(width: metrics.size.rowIcon, height: metrics.scaled(18))
                        .foregroundStyle(Theme.Colors.textSecondary)
                    Text(verbatim: item.name)
                        .font(metrics.typography.rowTitle)
                        .lineLimit(1)
                        .layoutPriority(1)
                    if !item.tags.isEmpty {
                        Text(verbatim: item.tags.joined(separator: " · "))
                            .font(metrics.typography.rowTrailing)
                            .foregroundStyle(Theme.Colors.textSecondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: metrics.spacing.sm)
                }
                .contentShape(Rectangle())
                .onTapGesture(count: 2, perform: copy)
                .onTapGesture(perform: select)
                Button(action: reveal) {
                    Label(revealTitle, systemImage: isRevealed ? "eye.slash" : "eye")
                        .font(metrics.typography.rowTrailing)
                }
                .buttonStyle(.borderless)
                .fixedSize()
                .accessibilityValue(item.name)
            }
            if isRevealed {
                Text(verbatim: item.value)
                    .font(metrics.typography.rowTrailing.monospaced())
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .lineLimit(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .privacySensitive()
            }
        }
        .padding(.horizontal, metrics.spacing.md)
        .padding(.vertical, metrics.spacing.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
        .background(isSelected ? Theme.Colors.selection : .clear,
                    in: RoundedRectangle(cornerRadius: metrics.radius.row))
        .accessibilityElement(children: .contain)
    }

    private var revealTitle: String {
        isRevealed ? String(localized: "Hide") : String(localized: "Show")
    }

    private var symbol: String {
        if item.value.hasPrefix("https://") || item.value.hasPrefix("http://") { return "link" }
        return item.value.contains("\n") ? "note.text" : "key"
    }
}
