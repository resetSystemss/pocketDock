import SwiftUI

@main
struct PocketDockMacApp: App {
    @State private var server = DockServer()

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(server: server)
        } label: {
            // El ícono cambia cuando hay un código esperando, para que el usuario abra el menú.
            Image(systemName: server.pendingPairings.isEmpty ? "square.grid.3x3.fill" : "number.square.fill")
        }
        .menuBarExtraStyle(.window)
    }
}
