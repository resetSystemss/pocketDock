import Foundation
import Observation
import PocketDockKit

/// Los botones del usuario, guardados en el iPhone.
@MainActor
@Observable
final class DeckStore {
    private static let storageKey = "deck.buttons"

    private(set) var buttons: [DockButton] = []

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.storageKey),
           let saved = try? JSONDecoder().decode([DockButton].self, from: data) {
            buttons = saved
        }
    }

    func add(_ button: DockButton) {
        buttons.append(button)
        save()
    }

    func remove(_ button: DockButton) {
        buttons.removeAll { $0.id == button.id }
        save()
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(buttons) else { return }
        UserDefaults.standard.set(data, forKey: Self.storageKey)
    }
}
