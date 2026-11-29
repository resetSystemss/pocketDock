import AppKit
import PocketDockKit

/// Habla con Google Chrome por AppleScript.
///
/// La primera vez macOS pregunta si PocketDock puede controlar Chrome
/// (Ajustes del Sistema → Privacidad y seguridad → Automatización).
@MainActor
enum ChromeBridge {
    enum ChromeError: LocalizedError {
        case notInstalled
        case script(String)

        var errorDescription: String? {
            switch self {
            case .notInstalled: "Chrome no está instalado en la Mac"
            case .script(let message): "Chrome: \(message)"
            }
        }
    }

    private static var isRunning: Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: ChromeApp.bundleID).isEmpty
    }

    /// Pestañas abiertas en todas las ventanas. Vacío si Chrome no está abierto (no lo lanza).
    static func openTabs() -> [BrowserTab] {
        guard isRunning else { return [] }

        // Separadores ASCII 30/31 para que títulos con tabs o comas no rompan el parseo.
        let script = """
        tell application id "\(ChromeApp.bundleID)"
            set fieldSep to ASCII character 31
            set rowSep to ASCII character 30
            set out to ""
            repeat with w in windows
                set wid to id of w
                repeat with t in tabs of w
                    set out to out & wid & fieldSep & (id of t) & fieldSep & (title of t) & fieldSep & (URL of t) & rowSep
                end repeat
            end repeat
            return out
        end tell
        """
        guard let output = try? run(script) else { return [] }

        return output.split(separator: "\u{1E}").compactMap { row in
            let fields = row.split(separator: "\u{1F}", omittingEmptySubsequences: false).map(String.init)
            guard fields.count == 4, let windowID = Int(fields[0]), let tabID = Int(fields[1]) else { return nil }
            let url = URL(string: fields[3])
            let title = fields[2].isEmpty ? (url?.host() ?? "Pestaña") : fields[2]
            return BrowserTab(id: tabID, windowID: windowID, title: title, url: url)
        }
    }

    /// Trae al frente la ventana y activa la pestaña.
    static func focus(windowID: Int, tabID: Int) throws {
        let script = """
        tell application id "\(ChromeApp.bundleID)"
            repeat with w in windows
                if id of w is \(windowID) then
                    set i to 0
                    repeat with t in tabs of w
                        set i to i + 1
                        if id of t is \(tabID) then
                            set active tab index of w to i
                            set index of w to 1
                            activate
                            return "ok"
                        end if
                    end repeat
                end if
            end repeat
            return "missing"
        end tell
        """
        if try run(script) == "missing" {
            throw ChromeError.script("esa pestaña ya se cerró")
        }
    }

    /// Abre la URL en Chrome. Si ya hay una pestaña con esa URL en cualquier ventana, salta a ella;
    /// si no, la abre en una pestaña nueva de la ventana de enfrente.
    static func open(_ url: URL) throws {
        guard NSWorkspace.shared.urlForApplication(withBundleIdentifier: ChromeApp.bundleID) != nil else {
            throw ChromeError.notInstalled
        }
        let target = escape(url.absoluteString)
        let script = """
        tell application id "\(ChromeApp.bundleID)"
            repeat with w in windows
                set i to 0
                repeat with t in tabs of w
                    set i to i + 1
                    if URL of t is "\(target)" then
                        set active tab index of w to i
                        set index of w to 1
                        activate
                        return "ok"
                    end if
                end repeat
            end repeat
            if (count of windows) is 0 then
                make new window
                set URL of active tab of front window to "\(target)"
            else
                tell front window to make new tab with properties {URL:"\(target)"}
            end if
            activate
            return "ok"
        end tell
        """
        _ = try run(script)
    }

    private static func escape(_ text: String) -> String {
        text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
    }

    private static func run(_ source: String) throws -> String {
        var errorInfo: NSDictionary?
        guard let script = NSAppleScript(source: source) else { throw ChromeError.script("script inválido") }
        let result = script.executeAndReturnError(&errorInfo)
        if let errorInfo {
            let message = errorInfo[NSAppleScript.errorMessage] as? String ?? "error desconocido"
            throw ChromeError.script(message)
        }
        return result.stringValue ?? ""
    }
}
