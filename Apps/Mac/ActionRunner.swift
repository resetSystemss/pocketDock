import AppKit
import PocketDockKit

/// Ejecuta en la Mac las acciones que llegan del iPhone.
@MainActor
struct ActionRunner {
    enum RunError: LocalizedError {
        case appNotFound(String)
        case couldNotOpen(URL)

        var errorDescription: String? {
            switch self {
            case .appNotFound(let bundleID): "No se encontró la app \(bundleID)"
            case .couldNotOpen(let url): "No se pudo abrir \(url.absoluteString)"
            }
        }
    }

    func run(_ action: DockAction) async throws {
        switch action {
        case .openApp(let bundleID):
            guard let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else {
                throw RunError.appNotFound(bundleID)
            }
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = true
            _ = try await NSWorkspace.shared.openApplication(at: appURL, configuration: configuration)

        case .openURL(let url):
            guard NSWorkspace.shared.open(url) else {
                throw RunError.couldNotOpen(url)
            }

        case .openInChrome(let url):
            try ChromeBridge.open(url)

        case .focusChromeTab(let windowID, let tabID):
            try ChromeBridge.focus(windowID: windowID, tabID: tabID)
        }
    }
}
