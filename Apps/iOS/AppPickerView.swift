import PocketDockKit
import SwiftUI

/// Lista de apps instaladas en la Mac conectada.
struct AppPickerView: View {
    let onPick: (AppInfo) -> Void

    @Environment(DockClient.self) private var client
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""

    private var filteredApps: [AppInfo] {
        guard !search.isEmpty else { return client.apps }
        return client.apps.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        NavigationStack {
            List(filteredApps) { app in
                Button {
                    onPick(app)
                    dismiss()
                } label: {
                    HStack(spacing: 12) {
                        AppIcon(png: app.iconPNG)
                            .frame(width: 36, height: 36)
                        Text(app.name)
                    }
                }
                .buttonStyle(.plain)
            }
            .searchable(text: $search, prompt: "Buscar app")
            .navigationTitle("Apps de tu Mac")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
            }
        }
    }
}
