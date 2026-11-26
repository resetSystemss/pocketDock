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
    /// Abre la página siempre en Chrome; si ya está abierta en alguna ventana, salta a esa pestaña.
    case openInChrome(URL)
    /// Salta a una pestaña abierta de Chrome (del tablero de pestañas).
    case focusChromeTab(windowID: Int, tabID: Int)
}

/// Una pestaña abierta en Chrome en la Mac.
public struct BrowserTab: Codable, Hashable, Identifiable, Sendable {
    public var id: Int
    public var windowID: Int
    public var title: String
    public var url: URL?

    public init(id: Int, windowID: Int, title: String, url: URL?) {
        self.id = id
        self.windowID = windowID
        self.title = title
        self.url = url
    }
}

public enum ChromeApp {
    public static let bundleID = "com.google.Chrome"
}

/// Apariencia de un botón en la cuadrícula.
public enum DockButtonLook: String, Codable, CaseIterable, Identifiable, Sendable {
    case flat
    case keycap3D
    case sketch
    case vintage

    public var id: String { rawValue }
}

/// Un botón de la cuadrícula del iPhone.
public struct DockButton: Codable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var title: String
    public var iconPNG: Data?
    /// Imagen elegida por el usuario; si existe, reemplaza al ícono de la app.
    public var customImage: Data?
    /// `nil` en botones guardados antes de que existieran los estilos.
    public var look: DockButtonLook?
    public var action: DockAction

    public init(
        id: UUID = UUID(),
        title: String,
        iconPNG: Data? = nil,
        customImage: Data? = nil,
        look: DockButtonLook? = nil,
        action: DockAction
    ) {
        self.id = id
        self.title = title
        self.iconPNG = iconPNG
        self.customImage = customImage
        self.look = look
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
///
/// Flujo de conexión:
/// 1. `hello` con el token guardado (o `nil` la primera vez).
/// 2. Si el token es válido, la Mac responde `welcome`.
///    Si no, responde `pairingRequired` y muestra un código de 6 dígitos en la barra de menú.
/// 3. El iPhone manda `pair(code:)`; si es correcto recibe `paired(token:)` y luego `welcome`.
public enum ClientMessage: Codable, Sendable {
    case hello(deviceID: UUID, deviceName: String, token: String?)
    case pair(code: String)
    case requestApps
    case requestChromeTabs
    case run(DockAction)
}

/// Mensajes Mac → iPhone.
public enum ServerMessage: Codable, Sendable {
    case welcome(macName: String)
    case pairingRequired(macName: String)
    case pairingFailed(attemptsLeft: Int)
    case paired(token: String)
    case apps([AppInfo])
    case chromeTabs([BrowserTab])
    case result(ok: Bool, error: String?)
}

/// Reglas del emparejamiento compartidas por ambas apps.
public enum Pairing {
    public static let codeLength = 6
    public static let maxAttempts = 3
}
