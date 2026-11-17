import SwiftUI

struct MenuBarView: View {
    let server: DockServer

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(server.statusText, systemImage: server.isListening ? "dot.radiowaves.left.and.right" : "exclamationmark.triangle")
                .font(.headline)

            if server.connectedDevices.isEmpty {
                Text("Abre PocketDock en tu iPhone (misma red Wi-Fi).")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(server.connectedDevices, id: \.self) { name in
                    Label(name, systemImage: "iphone")
                }
            }

            Divider()

            Button("Salir de PocketDock") { NSApplication.shared.terminate(nil) }
        }
        .padding()
        .frame(width: 280)
    }
}
