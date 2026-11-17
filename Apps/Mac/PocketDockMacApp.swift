import SwiftUI

@main
struct PocketDockMacApp: App {
    @State private var server = DockServer()

    var body: some Scene {
        MenuBarExtra("PocketDock", systemImage: "square.grid.3x3.fill") {
            MenuBarView(server: server)
        }
        .menuBarExtraStyle(.window)
    }
}
