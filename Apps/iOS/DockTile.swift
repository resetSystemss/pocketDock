import PocketDockKit
import SwiftUI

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

    func makeBody(configuration: Configuration) -> some View {
        DockTile(button: button, isPressed: configuration.isPressed)
            .contentShape(.rect)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(button.title)
    }
}

/// La tecla dibujada. También se usa sin botón para las vistas previas del editor.
struct DockTile: View {
    let button: DockButton
    var isPressed = false

    var body: some View {
        switch button.look ?? .flat {
        case .flat: FlatTile(button: button, isPressed: isPressed)
        case .keycap3D: KeycapTile(button: button, isPressed: isPressed)
        case .sketch: SketchTile(button: button, isPressed: isPressed)
        case .vintage: VintageTile(button: button, isPressed: isPressed)
        }
    }
}

/// La imagen del botón: la propia del usuario o, si no hay, el ícono de la app.
struct TileImage: View {
    let button: DockButton

    var body: some View {
        if let data = button.customImage, let image = UIImage(data: data) {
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
    let isPressed: Bool

    var body: some View {
        VStack(spacing: 6) {
            TileImage(button: button)
                .frame(width: 64, height: 64)
            Text(button.title)
                .font(.caption)
                .lineLimit(1)
        }
        .opacity(isPressed ? 0.6 : 1)
    }
}

// MARK: - 3D

private struct KeycapTile: View {
    let button: DockButton
    let isPressed: Bool

    private let depth: CGFloat = 7
    private let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)

    var body: some View {
        ZStack(alignment: .top) {
            // Base de la tecla: lo que se ve como "grosor".
            shape
                .fill(LinearGradient(colors: [Color(white: 0.55), Color(white: 0.42)], startPoint: .top, endPoint: .bottom))
                .frame(width: 84, height: 84)
                .offset(y: depth)
                .shadow(color: .black.opacity(isPressed ? 0.15 : 0.35), radius: isPressed ? 2 : 6, y: isPressed ? 1 : 5)

            // Cara superior, que baja al presionar.
            shape
                .fill(LinearGradient(colors: [Color(white: 0.99), Color(white: 0.84)], startPoint: .top, endPoint: .bottom))
                .overlay(shape.strokeBorder(.white.opacity(0.9), lineWidth: 1.5).blendMode(.screen))
                .overlay {
                    VStack(spacing: 4) {
                        TileImage(button: button)
                            .frame(width: 42, height: 42)
                        Text(button.title)
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color(white: 0.25))
                            .lineLimit(1)
                            .padding(.horizontal, 6)
                    }
                }
                .frame(width: 84, height: 84)
                .offset(y: isPressed ? depth - 1 : 0)
        }
        .frame(width: 84, height: 84 + depth, alignment: .top)
        .animation(.spring(duration: 0.12), value: isPressed)
    }
}

// MARK: - Dibujado

private struct SketchTile: View {
    let button: DockButton
    let isPressed: Bool

    private var seed: UInt64 {
        withUnsafeBytes(of: button.id.uuid) { $0.load(as: UInt64.self) }
    }

    /// Una leve inclinación distinta por botón, para que no se vean idénticos.
    private var tilt: Double {
        Double(seed % 5) - 2
    }

    var body: some View {
        let paper = Color(red: 1, green: 0.98, blue: 0.92)
        let ink = Color(red: 0.12, green: 0.12, blue: 0.16)

        VStack(spacing: 4) {
            TileImage(button: button)
                .frame(width: 44, height: 44)
            Text(button.title)
                .font(.custom("Noteworthy-Bold", size: 12))
                .foregroundStyle(ink)
                .lineLimit(1)
                .padding(.horizontal, 6)
        }
        .frame(width: 84, height: 84)
        .background(WobblyRect(seed: seed).fill(isPressed ? Color(red: 1, green: 0.93, blue: 0.6) : paper))
        // Dos trazos ligeramente distintos imitan una línea hecha a mano.
        .overlay(WobblyRect(seed: seed).stroke(ink, style: .init(lineWidth: 2.2, lineCap: .round, lineJoin: .round)))
        .overlay(WobblyRect(seed: seed &+ 1).stroke(ink.opacity(0.45), style: .init(lineWidth: 1, lineCap: .round, lineJoin: .round)))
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
    let isPressed: Bool

    var body: some View {
        let ivory = Color(red: 0.96, green: 0.92, blue: 0.82)
        let ink = Color(red: 0.2, green: 0.15, blue: 0.1)

        ZStack {
            // Aro metálico.
            Circle()
                .fill(AngularGradient(
                    colors: [Color(white: 0.85), Color(white: 0.45), Color(white: 0.95), Color(white: 0.5), Color(white: 0.85)],
                    center: .center
                ))
                .frame(width: 82, height: 82)
                .shadow(color: .black.opacity(isPressed ? 0.2 : 0.45), radius: isPressed ? 1 : 4, y: isPressed ? 1 : 4)

            // Cara de marfil, un poco cóncava.
            Circle()
                .fill(RadialGradient(colors: [ivory, ivory.opacity(0.85), Color(red: 0.82, green: 0.76, blue: 0.62)], center: .init(x: 0.45, y: 0.4), startRadius: 4, endRadius: 40))
                .frame(width: 70, height: 70)
                .overlay {
                    VStack(spacing: 2) {
                        TileImage(button: button)
                            .frame(width: 30, height: 30)
                            .saturation(0.55)
                            .colorMultiply(Color(red: 1, green: 0.95, blue: 0.85))
                        Text(button.title.uppercased())
                            .font(.custom("AmericanTypewriter-Bold", size: 9))
                            .foregroundStyle(ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .padding(.horizontal, 8)
                    }
                }
        }
        .frame(width: 84, height: 88)
        .offset(y: isPressed ? 3 : 0)
        .scaleEffect(isPressed ? 0.97 : 1)
        .animation(.spring(duration: 0.12), value: isPressed)
    }
}

#Preview {
    let looks = DockButtonLook.allCases
    return HStack(spacing: 16) {
        ForEach(looks) { look in
            DockTile(button: DockButton(title: "Safari", look: look, action: .openURL(URL(string: "https://apple.com")!)))
        }
    }
    .padding()
}
