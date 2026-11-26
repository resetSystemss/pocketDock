import PocketDockKit
import SwiftUI

/// Tablero con las pestañas abiertas en Chrome. Se actualiza solo mientras está visible.
struct ChromeTabsBoard: View {
    @Environment(DockClient.self) private var client
    @Environment(DeckStore.self) private var deck
    let onTap: () -> Void

    var body: some View {
        GeometryReader { proxy in
            let layout = KeyLayout(area: proxy.size, keyCount: client.chromeTabs.count, reserveEmptySlot: false)

            ScrollView {
                LazyVGrid(
                    columns: Array(repeating: GridItem(.fixed(layout.keySize), spacing: layout.gap), count: layout.columns),
                    spacing: layout.gap
                ) {
                    ForEach(client.chromeTabs) { tab in
                        key(for: tab, size: layout.keySize)
                    }
                }
                .padding(layout.gap)
                .frame(maxWidth: .infinity, minHeight: proxy.size.height, alignment: .top)
            }
            .scrollBounceBehavior(.basedOnSize)
            .overlay {
                if client.chromeTabs.isEmpty {
                    ContentUnavailableView(
                        "Sin pestañas",
                        systemImage: "globe",
                        description: Text("Abre Chrome en la Mac. Si no aparecen, revisa que la Mac tenga permiso de controlar Chrome.")
                    )
                }
            }
        }
    }

    private func key(for tab: BrowserTab, size: CGFloat) -> some View {
        let button = DockButton(
            id: Self.stableID(for: tab),
            title: tab.title,
            iconPNG: client.chromeIcon,
            look: deck.buttons.first?.look,
            action: .focusChromeTab(windowID: tab.windowID, tabID: tab.id)
        )
        return Button(tab.title) {
            onTap()
            client.run(button.action)
        }
        .buttonStyle(DockTileButtonStyle(button: button, size: size))
        .contextMenu {
            if let url = tab.url {
                Button("Fijar como tecla", systemImage: "pin") {
                    deck.add(DockButton(title: tab.title, iconPNG: client.chromeIcon, look: button.look, action: .openInChrome(url)))
                }
            }
        }
    }

    /// Mismo UUID para la misma pestaña, para que el estilo "Dibujado" no cambie en cada refresco.
    private static func stableID(for tab: BrowserTab) -> UUID {
        var bytes = [UInt8](repeating: 0, count: 16)
        withUnsafeBytes(of: UInt64(truncatingIfNeeded: tab.id).littleEndian) { bytes.replaceSubrange(0..<8, with: $0) }
        withUnsafeBytes(of: UInt64(truncatingIfNeeded: tab.windowID).littleEndian) { bytes.replaceSubrange(8..<16, with: $0) }
        return UUID(uuid: (bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
                           bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]))
    }
}
