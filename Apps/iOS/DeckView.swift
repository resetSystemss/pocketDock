import PocketDockKit
import SwiftUI

struct DeckView: View {
    @Environment(DockClient.self) private var client
    @Environment(DeckStore.self) private var deck
    @State private var isPickingApp = false
    @State private var editingButton: DockButton?
    @State private var tapCount = 0

    private let columns = [GridItem(.adaptive(minimum: 84), spacing: 16)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 24) {
                    ForEach(deck.buttons) { button in
                        Button(button.title) {
                            tapCount += 1
                            client.run(button.action)
                        }
                        .buttonStyle(DockTileButtonStyle(button: button))
                        .contextMenu {
                            Button("Editar", systemImage: "paintbrush") {
                                editingButton = button
                            }
                            Button("Eliminar", systemImage: "trash", role: .destructive) {
                                deck.remove(button)
                            }
                        }
                    }
                }
                .padding()
            }
            .sensoryFeedback(.impact(weight: .light), trigger: tapCount)
            .overlay {
                if deck.buttons.isEmpty {
                    ContentUnavailableView(
                        "Sin botones",
                        systemImage: "square.grid.3x3",
                        description: Text("Toca + para agregar una app de tu Mac.")
                    )
                }
            }
            .navigationTitle("PocketDock")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    ConnectionMenu()
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Agregar", systemImage: "plus") { isPickingApp = true }
                        .disabled(client.apps.isEmpty)
                }
            }
            .safeAreaInset(edge: .bottom) {
                if let error = client.lastError {
                    Text(error)
                        .font(.footnote)
                        .padding(8)
                        .frame(maxWidth: .infinity)
                        .background(.red.opacity(0.15))
                }
            }
            .sheet(isPresented: $isPickingApp) {
                AppPickerView { app in
                    // Los botones nuevos toman el estilo del último, para que el deck se vea parejo.
                    deck.add(DockButton(
                        title: app.name,
                        iconPNG: app.iconPNG,
                        look: deck.buttons.last?.look,
                        action: .openApp(bundleID: app.bundleID)
                    ))
                }
            }
            .sheet(item: $editingButton) { button in
                ButtonEditorView(button: button)
            }
        }
        .sheet(isPresented: .constant(pairingMacName != nil)) {
            if let pairingMacName {
                PairingView(macName: pairingMacName)
            }
        }
    }

    private var pairingMacName: String? {
        if case .needsPairing(let name) = client.status { name } else { nil }
    }
}

private struct ConnectionMenu: View {
    @Environment(DockClient.self) private var client

    var body: some View {
        Menu {
            if client.availableMacs.isEmpty {
                Text("Buscando Macs…")
            }
            ForEach(client.availableMacs, id: \.self) { mac in
                Button(DockClient.name(of: mac)) { client.connect(to: mac) }
            }
        } label: {
            switch client.status {
            case .searching:
                Label("Buscando", systemImage: "antenna.radiowaves.left.and.right")
            case .connecting(let name):
                Label(name, systemImage: "ellipsis.circle")
            case .needsPairing(let name):
                Label(name, systemImage: "lock")
            case .connected(let name):
                Label(name, systemImage: "desktopcomputer")
            }
        }
        .labelStyle(.titleAndIcon)
    }
}

struct AppIcon: View {
    let png: Data?

    var body: some View {
        if let png, let image = UIImage(data: png) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
        } else {
            RoundedRectangle(cornerRadius: 14)
                .fill(.quaternary)
                .overlay(Image(systemName: "app"))
        }
    }
}
