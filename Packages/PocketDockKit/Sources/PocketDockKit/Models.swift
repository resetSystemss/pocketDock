import Foundation

/// Nombre del servicio Bonjour que anuncia la Mac y busca el iPhone.
/// Debe coincidir con `NSBonjourServices` en el Info.plist de ambas apps.
public enum PocketDockService {
    public static let type = "_pocketdock._tcp"
}

/// Lo que la Mac sabe ejecutar. Agregar casos nuevos aquí (teclas, Atajos, etc.).
public enum DockAction: Codable, Hashable, Sendable {
    case openApp(bundleID: String)
    case openURL(URL)
}

/// Un botón de la cuadrícula del iPhone.
public struct DockButton: Codable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var title: String
    public var iconPNG: Data?
    public var action: DockAction

    public init(id: UUID = UUID(), title: String, iconPNG: Data? = nil, action: DockAction) {
        self.id = id
        self.title = title
        self.iconPNG = iconPNG
        self.action = action
    }
}

/// Una app instalada en la Mac, para que el iPhone pueda elegirla.
public struct AppInfo: Codable, Hashable, Identifiable, Sendable {
    public var bundleID: String
    public var name: String
    public var iconPNG: Data?

    public var id: String { bundleID }

    public init(bundleID: String, name: String, iconPNG: Data?) {
        self.bundleID = bundleID
        self.name = name
        self.iconPNG = iconPNG
    }
}

/// Mensajes iPhone → Mac.
public enum ClientMessage: Codable, Sendable {
    case hello(deviceName: String)
    case requestApps
    case run(DockAction)
}

/// Mensajes Mac → iPhone.
public enum ServerMessage: Codable, Sendable {
    case welcome(macName: String)
    case apps([AppInfo])
    case result(ok: Bool, error: String?)
}
