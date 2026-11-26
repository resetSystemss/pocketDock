import PocketDockKit
import SwiftUI
import UIKit

extension DockButtonLook {
    var displayName: String {
        switch self {
        case .flat: "Plano"
        case .keycap3D: "3D"
        case .sketch: "Dibujado"
        case .vintage: "Vintage"
        }
    }
}

/// Estilo de botón que dibuja la tecla según el `look` del botón y reacciona al presionarla.
struct DockTileButtonStyle: ButtonStyle {
    let button: DockButton
    var size: CGFloat = 84

    func makeBody(configuration: Configuration) -> some View {
        DockTile(button: button, size: size, isPressed: configuration.isPressed)
            .contentShape(.rect)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(button.title)
    }
}

/// La tecla dibujada, siempre de `size` × `size`. También se usa en las vistas previas del editor.
struct DockTile: View {
    let button: DockButton
    var size: CGFloat = 84
    var isPressed = false

    var body: some View {
        Group {
            switch button.look ?? .flat {
            case .flat: FlatTile(button: button, size: size, isPressed: isPressed)
            case .keycap3D: KeycapTile(button: button, size: size, isPressed: isPressed)
            case .sketch: SketchTile(button: button, size: size, isPressed: isPressed)
            case .vintage: VintageTile(button: button, size: size, isPressed: isPressed)
            }
        }
        .frame(width: size, height: size)
    }
}

/// Decodifica cada imagen una sola vez. Antes se decodificaba el PNG en cada redibujo,
/// lo que trababa el editor al cambiar de estilo (5 teclas redibujándose a la vez).
enum TileImageCache {
    private static let cache = NSCache<NSData, UIImage>()

    static func image(for data: Data) -> UIImage? {
        let key = data as NSData
        if let cached = cache.object(forKey: key) { return cached }
        guard let decoded = UIImage(data: data) else { return nil }
        let ready = decoded.preparingForDisplay() ?? decoded
        cache.setObject(ready, forKey: key)
        return ready
    }
}

/// La imagen del botón: la propia del usuario o, si no hay, el ícono de la app.
struct TileImage: View {
    let button: DockButton

    var body: some View {
        if let data = button.customImage, let image = TileImageCache.image(for: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .clipShape(.rect(cornerRadius: 10))
        } else {
            AppIcon(png: button.iconPNG)
        }
    }
}

// MARK: - Plano

private struct FlatTile: View {
    let button: DockButton
    let size: CGFloat
    let isPressed: Bool

    var body: some View {
        let k = size / 84
        let shape = RoundedRectangle(cornerRadius: 16 * k, style: .continuous)

        VStack(spacing: 5 * k) {
            TileImage(button: button)
                .frame(width: 46 * k, height: 46 * k)
            Text(button.title)
                .font(.system(size: 11 * k, weight: .medium))
                .foregroundStyle(.white.opacity(0.85))
                .lineLimit(1)
                .padding(.horizontal, 6 * k)
        }
        .frame(width: size, height: size)
        .background(shape.fill(Color(white: isPressed ? 0.28 : 0.18)))
        .overlay(shape.strokeBorder(.white.opacity(0.08), lineWidth: 1))
        .scaleEffect(isPressed ? 0.96 : 1)
        .animation(.spring(duration: 0.12), value: isPressed)
    }
}

// MARK: - 3D

private struct KeycapTile: View {
    let button: DockButton
    let size: CGFloat
    let isPressed: Bool

    var body: some View {
        let k = size / 84
        let depth = 7 * k
        let face = size - depth
        let shape = RoundedRectangle(cornerRadius: 16 * k, style: .continuous)

        ZStack(alignment: .top) {
            // Base de la tecla: lo que se ve como "grosor".
            shape
                .fill(LinearGradient(colors: [Color(white: 0.55), Color(white: 0.42)], startPoint: .top, endPoint: .bottom))
                .frame(width: size, height: face)
                .offset(y: depth)
                .shadow(color: .black.opacity(isPressed ? 0.15 : 0.35), radius: isPressed ? 2 : 6, y: isPressed ? 1 : 5)

            // Cara superior, que baja al presionar.
            shape
                .fill(LinearGradient(colors: [Color(white: 0.99), Color(white: 0.84)], startPoint: .top, endPoint: .bottom))
                .overlay(shape.strokeBorder(.white.opacity(0.9), lineWidth: 1.5))
                .overlay {
                    VStack(spacing: 4 * k) {
                        TileImage(button: button)
                            .frame(width: 40 * k, height: 40 * k)
                        Text(button.title)
                            .font(.system(size: 10 * k, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color(white: 0.25))
                            .lineLimit(1)
                            .padding(.horizontal, 6 * k)
                    }
                }
                .frame(width: size, height: face)
                .offset(y: isPressed ? depth - 1 : 0)
        }
        .frame(width: size, height: size, alignment: .top)
        .animation(.spring(duration: 0.12), value: isPressed)
    }
}

// MARK: - Dibujado

private struct SketchTile: View {
    let button: DockButton
    let size: CGFloat
    let isPressed: Bool

    private var seed: UInt64 {
        withUnsafeBytes(of: button.id.uuid) { $0.load(as: UInt64.self) }
    }

    /// Una leve inclinación distinta por botón, para que no se vean idénticos.
    private var tilt: Double {
        Double(seed % 5) - 2
    }

    var body: some View {
        let k = size / 84
        let paper = Color(red: 1, green: 0.98, blue: 0.92)
        let ink = Color(red: 0.12, green: 0.12, blue: 0.16)
        let outline = WobblyRect(seed: seed, amount: 3 * k)

        VStack(spacing: 4 * k) {
            TileImage(button: button)
                .frame(width: 42 * k, height: 42 * k)
            Text(button.title)
                .font(.custom("Noteworthy-Bold", size: 12 * k))
                .foregroundStyle(ink)
                .lineLimit(1)
                .padding(.horizontal, 6 * k)
        }
        .frame(width: size * 0.94, height: size * 0.94)
        .background(outline.fill(isPressed ? Color(red: 1, green: 0.93, blue: 0.6) : paper))
        // Dos trazos ligeramente distintos imitan una línea hecha a mano.
        .overlay(outline.stroke(ink, style: .init(lineWidth: 2.2 * k, lineCap: .round, lineJoin: .round)))
        .overlay(WobblyRect(seed: seed &+ 1, amount: 3 * k).stroke(ink.opacity(0.45), style: .init(lineWidth: 1, lineCap: .round, lineJoin: .round)))
        .rotationEffect(.degrees(tilt))
        .scaleEffect(isPressed ? 0.94 : 1)
        .animation(.spring(duration: 0.15), value: isPressed)
    }
}

/// Rectángulo con bordes irregulares, siempre igual para la misma semilla.
private struct WobblyRect: Shape {
    let seed: UInt64
    var amount: CGFloat = 3

    func path(in rect: CGRect) -> Path {
        var generator = SeededGenerator(seed: seed)
        func jitter() -> CGFloat { CGFloat.random(in: -amount...amount, using: &generator) }

        let inset = rect.insetBy(dx: amount, dy: amount)
        let corners = [
            CGPoint(x: inset.minX + jitter(), y: inset.minY + jitter()),
            CGPoint(x: inset.maxX + jitter(), y: inset.minY + jitter()),
            CGPoint(x: inset.maxX + jitter(), y: inset.maxY + jitter()),
            CGPoint(x: inset.minX + jitter(), y: inset.maxY + jitter())
        ]

        var path = Path()
        path.move(to: corners[0])
        for index in corners.indices {
            let from = corners[index]
            let to = corners[(index + 1) % corners.count]
            let control = CGPoint(x: (from.x + to.x) / 2 + jitter(), y: (from.y + to.y) / 2 + jitter())
            path.addQuadCurve(to: to, control: control)
        }
        path.closeSubpath()
        return path
    }
}

/// Generador SplitMix64: mismos números para la misma semilla.
private struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

// MARK: - Vintage (tecla de máquina de escribir)

private struct VintageTile: View {
    let button: DockButton
    let size: CGFloat
    let isPressed: Bool

    var body: some View {
        let k = size / 84
        let ivory = Color(red: 0.96, green: 0.92, blue: 0.82)
        let ink = Color(red: 0.2, green: 0.15, blue: 0.1)

        ZStack {
            // Aro metálico.
            Circle()
                .fill(AngularGradient(
                    colors: [Color(white: 0.85), Color(white: 0.45), Color(white: 0.95), Color(white: 0.5), Color(white: 0.85)],
                    center: .center
                ))
                .frame(width: 80 * k, height: 80 * k)
                .shadow(color: .black.opacity(isPressed ? 0.2 : 0.45), radius: isPressed ? 1 : 4, y: isPressed ? 1 : 4)

            // Cara de marfil, un poco cóncava.
            Circle()
                .fill(RadialGradient(colors: [ivory, ivory.opacity(0.85), Color(red: 0.82, green: 0.76, blue: 0.62)], center: .init(x: 0.45, y: 0.4), startRadius: 4 * k, endRadius: 40 * k))
                .frame(width: 68 * k, height: 68 * k)
                .overlay {
                    VStack(spacing: 2 * k) {
                        TileImage(button: button)
                            .frame(width: 30 * k, height: 30 * k)
                            .saturation(0.55)
                        Text(button.title.uppercased())
                            .font(.custom("AmericanTypewriter-Bold", size: 9 * k))
                            .foregroundStyle(ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .padding(.horizontal, 8 * k)
                    }
                }
        }
        .offset(y: isPressed ? 3 * k : 0)
        .scaleEffect(isPressed ? 0.97 : 1)
        .animation(.spring(duration: 0.12), value: isPressed)
    }
}

#Preview {
    HStack(spacing: 16) {
        ForEach(DockButtonLook.allCases) { look in
            DockTile(button: DockButton(title: "Safari", look: look, action: .openURL(URL(string: "https://apple.com")!)))
        }
    }
    .padding()
    .background(.black)
}
