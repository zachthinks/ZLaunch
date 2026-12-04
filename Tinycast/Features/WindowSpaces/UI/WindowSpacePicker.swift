import SwiftUI

struct WindowSpacePicker: View {
    @Environment(\.metrics) private var metrics
    @Bindable var selection: WindowSpaceSelection

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: metrics.spacing.sm) {
                    ForEach(selection.destinations) { destination in
                        Button {
                            selection.selectedID = destination.id
                        } label: {
                            HStack {
                                Text("Desktop \(destination.number)")
                                Spacer()
                                if selection.selectedID == destination.id {
                                    SymbolImage(name: "checkmark", size: metrics.size.menuIcon)
                                }
                            }
                            .padding(metrics.spacing.md)
                            .frame(maxWidth: .infinity)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .background(selection.selectedID == destination.id
                                    ? Theme.Colors.selection : Color.clear)
                        .accessibilityAddTraits(selection.selectedID == destination.id ? .isSelected : [])
                        .id(destination.id)
                    }
                }
            }
            .frame(maxHeight: metrics.size.dialogCompactWidth / 2)
            .onChange(of: selection.selectedID) { _, id in proxy.scrollTo(id) }
        }
    }
}
