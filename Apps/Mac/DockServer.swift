import Foundation
import Network
import Observation
import PocketDockKit

/// Anuncia la Mac por Bonjour y atiende a los iPhones que se conectan.
@MainActor
@Observable
final class DockServer {
    typealias Channel = MessageChannel<ServerMessage, ClientMessage>

    private(set) var isListening = false
    private(set) var statusText = "Iniciando…"
    private(set) var connectedDevices: [String] = []

    private var listener: NWListener?
    private var clients: [ObjectIdentifier: (channel: Channel, name: String?)] = [:]
    private let runner = ActionRunner()
    private let catalog = AppCatalog()

    init() {
        start()
    }

    private var macName: String {
        Host.current().localizedName ?? "Mac"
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
        clients[key] = (channel, nil)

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
        refreshDevices()
    }

    private func refreshDevices() {
        connectedDevices = clients.values.compactMap(\.name).sorted()
    }

    private func handle(_ message: ClientMessage, from key: ObjectIdentifier) {
        guard let channel = clients[key]?.channel else { return }

        switch message {
        case .hello(let deviceName):
            clients[key]?.name = deviceName
            refreshDevices()
            channel.send(.welcome(macName: macName))

        case .requestApps:
            Task {
                let apps = await catalog.installedApps()
                channel.send(.apps(apps))
            }

        case .run(let action):
            Task {
                do {
                    try await runner.run(action)
                    channel.send(.result(ok: true, error: nil))
                } catch {
                    channel.send(.result(ok: false, error: error.localizedDescription))
                }
            }
        }
    }
}
