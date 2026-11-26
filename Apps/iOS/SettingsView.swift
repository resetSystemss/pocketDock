import Observation
import SwiftUI

/// Preferencias del usuario, guardadas en UserDefaults.
@MainActor
@Observable
final class SettingsStore {
    /// Permite agregar pestañas de Chrome como teclas fijas (se abren siempre en Chrome).
    var chromeTabKeys: Bool {
        didSet { UserDefaults.standard.set(chromeTabKeys, forKey: "settings.chromeTabKeys") }
    }

    /// Muestra un segundo tablero, deslizando, con las pestañas abiertas en Chrome.
    var chromeTabsBoard: Bool {
        didSet { UserDefaults.standard.set(chromeTabsBoard, forKey: "settings.chromeTabsBoard") }
    }

    init() {
        chromeTabKeys = UserDefaults.standard.bool(forKey: "settings.chromeTabKeys")
        chromeTabsBoard = UserDefaults.standard.bool(forKey: "settings.chromeTabsBoard")
    }
}

struct SettingsView: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var settings = settings

        NavigationStack {
            Form {
                Section {
                    Toggle("Teclas de pestañas", isOn: $settings.chromeTabKeys)
                } header: {
                    Label("Chrome", systemImage: "globe")
                } footer: {
                    Text("Al agregar una tecla podrás elegir una pestaña abierta. Siempre se abre en Chrome; si ya está abierta en alguna ventana, salta a ella.")
                }

                Section {
                    Toggle("Tablero de pestañas abiertas", isOn: $settings.chromeTabsBoard)
                } footer: {
                    Text("Desliza a la izquierda para ver un tablero solo con tus pestañas de Chrome. Toca una para ir a ella; mantén presionada para fijarla como tecla.")
                }

                Section {
                    Text("La primera vez, la Mac pedirá permiso para que PocketDock controle Chrome.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Ajustes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                }
            }
        }
    }
}
