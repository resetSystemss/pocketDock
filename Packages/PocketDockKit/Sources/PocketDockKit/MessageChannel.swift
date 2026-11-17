import Foundation
import Network

/// Envuelve una `NWConnection` TCP y manda/recibe mensajes `Codable`.
///
/// Formato en el cable: 4 bytes (UInt32 big-endian) con el largo, seguidos del JSON.
/// Los callbacks se entregan en el main thread.
public final class MessageChannel<Outgoing: Encodable, Incoming: Decodable>: @unchecked Sendable {
    public static var maxMessageSize: Int { 32 * 1024 * 1024 }

    public let connection: NWConnection
    public var onMessage: ((Incoming) -> Void)?
    public var onStateChange: ((NWConnection.State) -> Void)?

    private let queue = DispatchQueue(label: "PocketDock.MessageChannel")

    public init(connection: NWConnection) {
        self.connection = connection
    }

    public func start() {
        connection.stateUpdateHandler = { [weak self] state in
            DispatchQueue.main.async { self?.onStateChange?(state) }
        }
        connection.start(queue: queue)
        receiveHeader()
    }

    public func cancel() {
        connection.cancel()
    }

    public func send(_ message: Outgoing) {
        guard let body = try? JSONEncoder().encode(message) else { return }
        var length = UInt32(body.count).bigEndian
        var frame = Data(bytes: &length, count: 4)
        frame.append(body)
        connection.send(content: frame, completion: .contentProcessed { _ in })
    }

    // MARK: - Recepción

    private func receiveHeader() {
        connection.receive(minimumIncompleteLength: 4, maximumLength: 4) { [weak self] data, _, _, error in
            guard let self else { return }
            guard error == nil, let data, data.count == 4 else {
                self.connection.cancel()
                return
            }
            let length = Int(data.withUnsafeBytes { $0.loadUnaligned(as: UInt32.self) }.bigEndian)
            guard length > 0, length <= Self.maxMessageSize else {
                self.connection.cancel()
                return
            }
            self.receiveBody(length: length)
        }
    }

    private func receiveBody(length: Int) {
        connection.receive(minimumIncompleteLength: length, maximumLength: length) { [weak self] data, _, _, error in
            guard let self else { return }
            guard error == nil, let data, data.count == length else {
                self.connection.cancel()
                return
            }
            if let message = try? JSONDecoder().decode(Incoming.self, from: data) {
                DispatchQueue.main.async { self.onMessage?(message) }
            }
            self.receiveHeader()
        }
    }
}
