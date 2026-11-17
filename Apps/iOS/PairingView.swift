import PocketDockKit
import SwiftUI

/// Pide el código de 6 dígitos que muestra la Mac en la barra de menú.
struct PairingView: View {
    let macName: String

    @Environment(DockClient.self) private var client
    @State private var code = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "lock.laptopcomputer")
                    .font(.system(size: 48))
                    .foregroundStyle(.tint)

                Text("Escribe el código que aparece en la barra de menú de **\(macName)**.")
                    .multilineTextAlignment(.center)

                TextField("000000", text: $code)
                    .keyboardType(.numberPad)
                    .textContentType(.oneTimeCode)
                    .font(.system(size: 36, weight: .semibold, design: .monospaced))
                    .multilineTextAlignment(.center)
                    .focused($isFocused)
                    .onChange(of: code) { _, newValue in
                        code = String(newValue.filter(\.isNumber).prefix(Pairing.codeLength))
                        if code.count == Pairing.codeLength {
                            client.pair(code: code)
                        }
                    }

                if let error = client.pairingError {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }

                Spacer()
            }
            .padding(24)
            .navigationTitle("Emparejar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { client.cancelPairing() }
                }
            }
            .onAppear { isFocused = true }
            .onChange(of: client.pairingError) { _, error in
                if error != nil { code = "" }
            }
        }
        .interactiveDismissDisabled()
    }
}
