import XCTest
@testable import PocketDockKit

final class ModelsTests: XCTestCase {
    func testClientMessageRoundTrip() throws {
        let message = ClientMessage.run(.openApp(bundleID: "com.apple.Safari"))
        let data = try JSONEncoder().encode(message)
        let decoded = try JSONDecoder().decode(ClientMessage.self, from: data)

        guard case .run(.openApp(let bundleID)) = decoded else {
            return XCTFail("Se decodificó un mensaje distinto: \(decoded)")
        }
        XCTAssertEqual(bundleID, "com.apple.Safari")
    }

    func testHelloWithoutTokenRoundTrip() throws {
        let deviceID = UUID()
        let data = try JSONEncoder().encode(ClientMessage.hello(deviceID: deviceID, deviceName: "iPhone", token: nil))
        let decoded = try JSONDecoder().decode(ClientMessage.self, from: data)

        guard case .hello(let decodedID, let name, let token) = decoded else {
            return XCTFail("Se decodificó un mensaje distinto: \(decoded)")
        }
        XCTAssertEqual(decodedID, deviceID)
        XCTAssertEqual(name, "iPhone")
        XCTAssertNil(token)
    }

    func testDockButtonRoundTrip() throws {
        let button = DockButton(title: "Web", action: .openURL(URL(string: "https://apple.com")!))
        let data = try JSONEncoder().encode(button)
        XCTAssertEqual(try JSONDecoder().decode(DockButton.self, from: data), button)
    }
}
