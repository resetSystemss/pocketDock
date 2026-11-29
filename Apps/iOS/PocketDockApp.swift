import SwiftUI

@main
struct PocketDockApp: App {
    @State private var client = DockClient()
    @State private var deck = DeckStore()
    @State private var settings = SettingsStore()

    var body: some Scene {
        WindowGroup {
            DeckView()
                .environment(client)
                .environment(deck)
                .environment(settings)
        }
    }
}
