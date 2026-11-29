import CryptoKit
import Foundation
import Observation
import PocketDockKit

/// Dispositivos emparejados con esta Mac.
///
/// Solo se guarda el hash SHA-256 del token; el token en claro vive en el Keychain del iPhone.
@Observable
final class PairingStore {
    struct Device: Codable, Identifiable, Hashable {
        var id: UUID
        var name: String
        var tokenHash: String
        var pairedAt: Date
    }

    private static let storageKey = "pairing.devices"

    private(set) var devices: [Device] = []

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.storageKey),
           let saved = try? JSONDecoder().decode([Device].self, from: data) {
            devices = saved
        }
    }

    func isValid(deviceID: UUID, token: String) -> Bool {
        guard let device = devices.first(where: { $0.id == deviceID }) else { return false }
        return device.tokenHash == Self.hash(token)
    }

    /// Registra el dispositivo y devuelve el token nuevo que debe guardar el iPhone.
    func pair(deviceID: UUID, name: String) -> String {
        let token = Self.randomToken()
        devices.removeAll { $0.id == deviceID }
        devices.append(Device(id: deviceID, name: name, tokenHash: Self.hash(token), pairedAt: .now))
        save()
        return token
    }

    func forget(_ device: Device) {
        devices.removeAll { $0.id == device.id }
        save()
    }

    static func randomCode() -> String {
        let upperBound = Int(pow(10, Double(Pairing.codeLength)))
        return String(format: "%0\(Pairing.codeLength)d", Int.random(in: 0..<upperBound))
    }

    private static func randomToken() -> String {
        let bytes = (0..<32).map { _ in UInt8.random(in: .min ... .max) }
        return Data(bytes).base64EncodedString()
    }

    private static func hash(_ token: String) -> String {
        SHA256.hash(data: Data(token.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(devices) else { return }
        UserDefaults.standard.set(data, forKey: Self.storageKey)
    }
}
