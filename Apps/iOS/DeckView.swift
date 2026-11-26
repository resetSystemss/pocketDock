import PocketDockKit
import SwiftUI

struct DeckView: View {
    @Environment(DockClient.self) private var client
    @Environment(DeckStore.self) private var deck
    @State private var isPickingApp = false
    @State private var editingButton: DockButton?
    @State private var tapCount = 0

    var body: some View {
        GeometryReader { proxy in
            let layout = KeyLayout(area: proxy.size, keyCount: deck.buttons.count)

            ScrollView {
                LazyVGrid(
                    columns: Array(repeating: GridItem(.fixed(layout.keySize), spacing: layout.gap), count: layout.columns),
                    spacing: layout.gap
                ) {
                    ForEach(deck.buttons) { button in
                        key(for: button, size: layout.keySize)
                    }
                    ForEach(0..<layout.emptySlots, id: \.self) { _ in
                        EmptyKey(size: layout.keySize, enabled: !client.apps.isEmpty) {
                            isPickingApp = true
                        }
                    }
                }
                .padding(layout.gap)
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            TopStrip(onAdd: { isPickingApp = true })
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let error = client.lastError {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.white)
                    .padding(8)
                    .frame(maxWidth: .infinity)
                    .background(.red.opacity(0.35))
            }
        }
        .background(Chassis().ignoresSafeArea())
        .preferredColorScheme(.dark)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .sensoryFeedback(.impact(weight: .light), trigger: tapCount)
        // Es un teclado: la pantalla no se apaga mientras está abierto.
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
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
        .sheet(isPresented: .constant(pairingMacName != nil)) {
            if let pairingMacName {
                PairingView(macName: pairingMacName)
            }
        }
    }

    private func key(for button: DockButton, size: CGFloat) -> some View {
        Button(button.title) {
            tapCount += 1
            client.run(button.action)
        }
        .buttonStyle(DockTileButtonStyle(button: button, size: size))
        .contextMenu {
            Button("Editar", systemImage: "paintbrush") {
                editingButton = button
            }
            Button("Eliminar", systemImage: "trash", role: .destructive) {
                deck.remove(button)
            }
        }
    }

    private var pairingMacName: String? {
        if case .needsPairing(let name) = client.status { name } else { nil }
    }
}

/// Cuántas teclas caben y de qué tamaño, para llenar la pantalla como un teclado.
private struct KeyLayout {
    let columns: Int
    let keySize: CGFloat
    let gap: CGFloat
    let emptySlots: Int

    init(area: CGSize, keyCount: Int) {
        let isLandscape = area.width > area.height
        columns = isLandscape ? 6 : 4
        gap = isLandscape ? 16 : 14
        let fitWidth = (area.width - gap * CGFloat(columns + 1)) / CGFloat(columns)
        keySize = max(44, min(fitWidth, 150))

        // Filas que caben en la pantalla; siempre queda al menos una tecla vacía para agregar.
        let fittingRows = max(1, Int((area.height - gap) / (keySize + gap)))
        let neededRows = (keyCount + 1 + columns - 1) / columns
        let rows = max(fittingRows, neededRows)
        emptySlots = rows * columns - keyCount
    }
}

/// Hueco del teclado sin asignar. Al tocarlo se elige una app.
private struct EmptyKey: View {
    let size: CGFloat
    let enabled: Bool
    let action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 16 * size / 84, style: .continuous)
        Button(action: action) {
            shape
                .strokeBorder(.white.opacity(0.12), style: StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
                .background(shape.fill(.white.opacity(0.03)))
                .overlay {
                    Image(systemName: "plus")
                        .font(.system(size: size * 0.22, weight: .light))
                        .foregroundStyle(.white.opacity(enabled ? 0.3 : 0.1))
                }
                .frame(width: size, height: size)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel("Agregar tecla")
    }
}

/// Barra mínima arriba: a qué Mac está conectado y botón para agregar.
private struct TopStrip: View {
    @Environment(DockClient.self) private var client
    let onAdd: () -> Void

    var body: some View {
        HStack {
            ConnectionMenu()
            Spacer()
            Button("Agregar", systemImage: "plus", action: onAdd)
                .labelStyle(.iconOnly)
                .disabled(client.apps.isEmpty)
        }
        .font(.footnote.weight(.medium))
        .foregroundStyle(.white.opacity(0.6))
        .padding(.horizontal, 18)
        .padding(.vertical, 6)
    }
}

/// Fondo tipo carcasa de teclado.
private struct Chassis: View {
    var body: some View {
        LinearGradient(
            colors: [Color(white: 0.17), Color(white: 0.09)],
            startPoint: .top,
            endPoint: .bottom
        )
        .overlay(alignment: .top) {
            // Brillo del borde superior.
            LinearGradient(colors: [.white.opacity(0.06), .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: 60)
        }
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
        if let png, let image = TileImageCache.image(for: png) {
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
