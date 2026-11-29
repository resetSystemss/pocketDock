import SwiftUI

struct MenuBarView: View {
    let server: DockServer

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(server.statusText, systemImage: server.isListening ? "dot.radiowaves.left.and.right" : "exclamationmark.triangle")
                .font(.headline)

            ForEach(server.pendingPairings) { pending in
                VStack(alignment: .leading, spacing: 4) {
                    Text("Código para \(pending.deviceName)")
                        .font(.callout)
                    Text(pending.code)
                        .font(.system(size: 32, weight: .semibold, design: .monospaced))
                        .tracking(6)
                        .textSelection(.enabled)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.tint.opacity(0.12), in: .rect(cornerRadius: 8))
            }

            if server.connectedDevices.isEmpty && server.pendingPairings.isEmpty {
                Text("Abre PocketDock en tu iPhone (misma red Wi-Fi).")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(server.connectedDevices, id: \.self) { name in
                    Label(name, systemImage: "iphone")
                }
            }

            if !server.pairing.devices.isEmpty {
                Divider()
                Text("Dispositivos emparejados")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach(server.pairing.devices) { device in
                    HStack {
                        Text(device.name)
                        Spacer()
                        Button("Olvidar") { server.forget(device) }
                            .buttonStyle(.link)
                    }
                }
            }

            Divider()

            Button("Salir de PocketDock") { NSApplication.shared.terminate(nil) }
        }
        .padding()
        .frame(width: 280)
    }
}
