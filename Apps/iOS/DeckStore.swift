import Foundation
import Observation
import PocketDockKit

/// Los botones del usuario, guardados en el iPhone.
///
/// Se guardan como JSON en Application Support (no en UserDefaults) porque
/// las imágenes propias pueden pesar.
@MainActor
@Observable
final class DeckStore {
    private static let legacyDefaultsKey = "deck.buttons"

    private static var fileURL: URL {
        URL.applicationSupportDirectory.appending(path: "deck.json")
    }

    private(set) var buttons: [DockButton] = []

    init() {
        if let data = try? Data(contentsOf: Self.fileURL),
           let saved = try? JSONDecoder().decode([DockButton].self, from: data) {
            buttons = saved
        } else if let data = UserDefaults.standard.data(forKey: Self.legacyDefaultsKey),
                  let saved = try? JSONDecoder().decode([DockButton].self, from: data) {
            // Migración desde la primera versión, que guardaba en UserDefaults.
            buttons = saved
            save()
            UserDefaults.standard.removeObject(forKey: Self.legacyDefaultsKey)
        }
    }

    func add(_ button: DockButton) {
        buttons.append(button)
        save()
    }

    func update(_ button: DockButton) {
        guard let index = buttons.firstIndex(where: { $0.id == button.id }) else { return }
        buttons[index] = button
        save()
    }

    func applyLook(_ look: DockButtonLook) {
        for index in buttons.indices {
            buttons[index].look = look
        }
        save()
    }

    func remove(_ button: DockButton) {
        buttons.removeAll { $0.id == button.id }
        save()
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(buttons) else { return }
        try? FileManager.default.createDirectory(at: URL.applicationSupportDirectory, withIntermediateDirectories: true)
        try? data.write(to: Self.fileURL, options: .atomic)
    }
}
