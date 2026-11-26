import Foundation
import Network
import Observation
import PocketDockKit

/// Anuncia la Mac por Bonjour y atiende a los iPhones que se conectan.
@MainActor
@Observable
final class DockServer {
    typealias Channel = MessageChannel<ServerMessage, ClientMessage>

    /// Un iPhone esperando que el usuario escriba el código que muestra la Mac.
    struct PendingPairing: Identifiable {
        let id: ObjectIdentifier
        let deviceName: String
        let code: String
    }

    private struct Client {
        let channel: Channel
        var deviceID: UUID?
        var name: String?
        var isAuthenticated = false
        var pairingCode: String?
        var attemptsLeft = Pairing.maxAttempts
    }

    private(set) var isListening = false
    private(set) var statusText = "Iniciando…"
    private(set) var connectedDevices: [String] = []
    private(set) var pendingPairings: [PendingPairing] = []

    let pairing = PairingStore()

    private var listener: NWListener?
    private var clients: [ObjectIdentifier: Client] = [:]
    private let runner = ActionRunner()
    private let catalog = AppCatalog()

    init() {
        start()
    }

    private var macName: String {
        Host.current().localizedName ?? "Mac"
    }

    /// Olvida el dispositivo y corta su conexión si está activa.
    func forget(_ device: PairingStore.Device) {
        pairing.forget(device)
        for (key, client) in clients where client.deviceID == device.id {
            client.channel.cancel()
            clients[key] = nil
        }
        refresh()
    }

    private func start() {
        do {
            let listener = try NWListener(using: .tcp)
            listener.service = NWListener.Service(name: macName, type: PocketDockService.type)
            listener.stateUpdateHandler = { [weak self] state in
                Task { @MainActor in self?.listenerChanged(state) }
            }
            listener.newConnectionHandler = { [weak self] connection in
                Task { @MainActor in self?.accept(connection) }
            }
            listener.start(queue: .main)
            self.listener = listener
        } catch {
            statusText = "No se pudo iniciar: \(error.localizedDescription)"
        }
    }

    private func listenerChanged(_ state: NWListener.State) {
        switch state {
        case .ready:
            isListening = true
            statusText = "Esperando conexiones"
        case .failed(let error):
            isListening = false
            statusText = "Error: \(error.localizedDescription)"
        default:
            break
        }
    }

    private func accept(_ connection: NWConnection) {
        let channel = Channel(connection: connection)
        let key = ObjectIdentifier(channel)
        clients[key] = Client(channel: channel)

        channel.onMessage = { [weak self] message in
            Task { @MainActor in self?.handle(message, from: key) }
        }
        channel.onStateChange = { [weak self] state in
            switch state {
            case .failed, .cancelled:
                Task { @MainActor in self?.drop(key) }
            default:
                break
            }
        }
        channel.start()
    }

    private func drop(_ key: ObjectIdentifier) {
        clients[key] = nil
        refresh()
    }

    private func refresh() {
        connectedDevices = clients.values
            .filter(\.isAuthenticated)
            .compactMap(\.name)
            .sorted()
        pendingPairings = clients.compactMap { key, client in
            guard let code = client.pairingCode else { return nil }
            return PendingPairing(id: key, deviceName: client.name ?? "Dispositivo", code: code)
        }
    }

    // MARK: - Mensajes

    private func handle(_ message: ClientMessage, from key: ObjectIdentifier) {
        guard let client = clients[key] else { return }

        switch message {
        case .hello(let deviceID, let deviceName, let token):
            clients[key]?.deviceID = deviceID
            clients[key]?.name = deviceName
            if let token, pairing.isValid(deviceID: deviceID, token: token) {
                authenticate(key)
            } else {
                clients[key]?.pairingCode = PairingStore.randomCode()
                client.channel.send(.pairingRequired(macName: macName))
            }
            refresh()

        case .pair(let code):
            handlePairingAttempt(code, from: key)

        case .requestApps, .requestChromeTabs, .run:
            // Nada se ejecuta sin emparejar primero.
            guard client.isAuthenticated else {
                client.channel.cancel()
                return
            }
            handleAuthenticated(message, channel: client.channel)
        }
    }

    private func handlePairingAttempt(_ code: String, from key: ObjectIdentifier) {
        guard let client = clients[key],
              let expected = client.pairingCode,
              let deviceID = client.deviceID else { return }

        if code == expected {
            let token = pairing.pair(deviceID: deviceID, name: client.name ?? "Dispositivo")
            client.channel.send(.paired(token: token))
            authenticate(key)
        } else {
            let attemptsLeft = client.attemptsLeft - 1
            clients[key]?.attemptsLeft = attemptsLeft
            client.channel.send(.pairingFailed(attemptsLeft: attemptsLeft))
            if attemptsLeft <= 0 {
                client.channel.cancel()
                clients[key] = nil
            }
        }
        refresh()
    }

    private func authenticate(_ key: ObjectIdentifier) {
        clients[key]?.isAuthenticated = true
        clients[key]?.pairingCode = nil
        clients[key]?.channel.send(.welcome(macName: macName))
    }

    private func handleAuthenticated(_ message: ClientMessage, channel: Channel) {
        switch message {
        case .requestApps:
            Task {
                let apps = await catalog.installedApps()
                channel.send(.apps(apps))
            }

        case .requestChromeTabs:
            channel.send(.chromeTabs(ChromeBridge.openTabs()))

        case .run(let action):
            Task {
                do {
                    try await runner.run(action)
                    channel.send(.result(ok: true, error: nil))
                } catch {
                    channel.send(.result(ok: false, error: error.localizedDescription))
                }
            }

        case .hello, .pair:
            break
        }
    }
}
