import PocketDockKit
import SwiftUI

/// Lista de apps instaladas en la Mac conectada.
struct AppPickerView: View {
    let onPick: (AppInfo) -> Void
    /// Si no es nil, aparece la opción de elegir una pestaña de Chrome.
    var onPickTab: ((BrowserTab) -> Void)?

    @Environment(DockClient.self) private var client
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var source = Source.apps

    private enum Source { case apps, chromeTabs }

    private var filteredTabs: [BrowserTab] {
        let tabs = client.chromeTabs.filter { $0.url != nil }
        guard !search.isEmpty else { return tabs }
        return tabs.filter {
            $0.title.localizedCaseInsensitiveContains(search) || ($0.url?.absoluteString.localizedCaseInsensitiveContains(search) ?? false)
        }
    }

    private var filteredApps: [AppInfo] {
        guard !search.isEmpty else { return client.apps }
        return client.apps.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        NavigationStack {
            List {
                if onPickTab != nil {
                    Picker("Origen", selection: $source) {
                        Text("Apps").tag(Source.apps)
                        Text("Pestañas de Chrome").tag(Source.chromeTabs)
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }

                switch source {
                case .apps:
                    ForEach(filteredApps) { app in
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
                case .chromeTabs:
                    if filteredTabs.isEmpty {
                        Text("No hay pestañas abiertas en Chrome.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(filteredTabs) { tab in
                        Button {
                            onPickTab?(tab)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                AppIcon(png: client.chromeIcon)
                                    .frame(width: 36, height: 36)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(tab.title).lineLimit(1)
                                    Text(tab.url?.host() ?? "")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .onChange(of: source) { _, newValue in
                if newValue == .chromeTabs { client.requestChromeTabs() }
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
