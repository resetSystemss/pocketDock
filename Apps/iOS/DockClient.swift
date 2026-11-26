import Foundation
import Network
import Observation
import PocketDockKit
import UIKit

/// Busca Macs con PocketDock en la red local y mantiene la conexión con una.
@MainActor
@Observable
final class DockClient {
    typealias Channel = MessageChannel<ClientMessage, ServerMessage>

    enum Status: Equatable {
        case searching
        case connecting(String)
        case needsPairing(String)
        case connected(String)
    }

    private static let deviceIDKey = "device.id"

    private(set) var status: Status = .searching
    private(set) var availableMacs: [NWBrowser.Result] = []
    private(set) var apps: [AppInfo] = []
    private(set) var chromeTabs: [BrowserTab] = []
    private(set) var lastError: String?
    private(set) var pairingError: String?

    private var browser: NWBrowser?
    private var channel: Channel?
    private var connectedMacName: String?

    /// Identificador estable de este iPhone para la Mac.
    private let deviceID: UUID = {
        if let saved = UserDefaults.standard.string(forKey: deviceIDKey), let id = UUID(uuidString: saved) {
            return id
        }
        let id = UUID()
        UserDefaults.standard.set(id.uuidString, forKey: deviceIDKey)
        return id
    }()

    init() {
        startBrowsing()
    }

    var isConnected: Bool {
        if case .connected = status { return true }
        return false
    }

    // MARK: - Descubrimiento

    private func startBrowsing() {
        let browser = NWBrowser(for: .bonjour(type: PocketDockService.type, domain: nil), using: .tcp)
        browser.browseResultsChangedHandler = { [weak self] results, _ in
            Task { @MainActor in self?.resultsChanged(results) }
        }
        browser.start(queue: .main)
        self.browser = browser
    }

    private func resultsChanged(_ results: Set<NWBrowser.Result>) {
        availableMacs = results.sorted { Self.name(of: $0) < Self.name(of: $1) }

        // Con una sola Mac en la red, nos conectamos solos.
        if channel == nil, availableMacs.count == 1, let mac = availableMacs.first {
            connect(to: mac)
        }
    }

    static func name(of result: NWBrowser.Result) -> String {
        if case .service(let name, _, _, _) = result.endpoint { return name }
        return "Mac"
    }

    // MARK: - Conexión

    func connect(to result: NWBrowser.Result) {
        channel?.cancel()

        let name = Self.name(of: result)
        let channel = Channel(connection: NWConnection(to: result.endpoint, using: .tcp))
        channel.onMessage = { [weak self] message in
            Task { @MainActor in self?.handle(message) }
        }
        channel.onStateChange = { [weak self, weak channel] state in
            Task { @MainActor in self?.connectionChanged(state, channel: channel) }
        }
        self.channel = channel
        connectedMacName = name
        pairingError = nil
        status = .connecting(name)
        channel.start()
        channel.send(.hello(
            deviceID: deviceID,
            deviceName: UIDevice.current.name,
            token: TokenStore.token(forMac: name)
        ))
    }

    private func connectionChanged(_ state: NWConnection.State, channel: Channel?) {
        guard let channel, channel === self.channel else { return }
        switch state {
        case .failed, .cancelled:
            self.channel = nil
            // Si se cortó durante el emparejamiento (cancelado o demasiados intentos),
            // no reconectamos solos para no generar códigos nuevos en bucle.
            let wasPairing = if case .needsPairing = status { true } else { false }
            status = .searching
            if !wasPairing {
                resultsChanged(Set(availableMacs))
            }
        default:
            break
        }
    }

    private func handle(_ message: ServerMessage) {
        switch message {
        case .welcome(let macName):
            status = .connected(macName)
            lastError = nil
            pairingError = nil
            channel?.send(.requestApps)
        case .pairingRequired(let macName):
            status = .needsPairing(macName)
        case .pairingFailed(let attemptsLeft):
            pairingError = attemptsLeft > 0
                ? "Código incorrecto. Te quedan \(attemptsLeft) intentos."
                : "Demasiados intentos. Vuelve a conectarte para recibir un código nuevo."
        case .paired(let token):
            if let connectedMacName {
                TokenStore.save(token, forMac: connectedMacName)
            }
        case .apps(let apps):
            self.apps = apps
        case .chromeTabs(let tabs):
            chromeTabs = tabs
        case .result(let ok, let error):
            lastError = ok ? nil : error
        }
    }

    // MARK: - Acciones

    func pair(code: String) {
        pairingError = nil
        channel?.send(.pair(code: code))
    }

    func cancelPairing() {
        channel?.cancel()
    }

    /// Ícono de Chrome tomado de la lista de apps de la Mac.
    var chromeIcon: Data? {
        apps.first { $0.bundleID == ChromeApp.bundleID }?.iconPNG
    }

    func requestChromeTabs() {
        guard isConnected else { return }
        channel?.send(.requestChromeTabs)
    }

    func run(_ action: DockAction) {
        guard let channel, isConnected else {
            lastError = "No hay una Mac conectada"
            return
        }
        channel.send(.run(action))
    }
}
