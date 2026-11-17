import AppKit
import PocketDockKit

/// Lista las apps instaladas con su ícono (PNG pequeño) para mandarlas al iPhone.
@MainActor
final class AppCatalog {
    private static let searchDirectories = [
        "/Applications",
        "/Applications/Utilities",
        "/System/Applications",
        "/System/Applications/Utilities",
        NSHomeDirectory() + "/Applications"
    ]
    private static let iconSize: CGFloat = 96

    private var cache: [AppInfo]?

    func installedApps() async -> [AppInfo] {
        if let cache { return cache }

        var seen = Set<String>()
        var apps: [AppInfo] = []
        let fileManager = FileManager.default

        for directory in Self.searchDirectories {
            let names = (try? fileManager.contentsOfDirectory(atPath: directory)) ?? []
            for name in names where name.hasSuffix(".app") {
                let path = (directory as NSString).appendingPathComponent(name)
                guard let bundle = Bundle(path: path),
                      let bundleID = bundle.bundleIdentifier,
                      seen.insert(bundleID).inserted else { continue }

                apps.append(AppInfo(
                    bundleID: bundleID,
                    name: fileManager.displayName(atPath: path).replacingOccurrences(of: ".app", with: ""),
                    iconPNG: Self.iconPNG(forFile: path)
                ))
            }
        }

        apps.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        cache = apps
        return apps
    }

    private static func iconPNG(forFile path: String) -> Data? {
        let icon = NSWorkspace.shared.icon(forFile: path)
        let size = NSSize(width: iconSize, height: iconSize)
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(size.width),
            pixelsHigh: Int(size.height),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else { return nil }

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        icon.draw(in: NSRect(origin: .zero, size: size))
        NSGraphicsContext.restoreGraphicsState()

        return rep.representation(using: .png, properties: [:])
    }
}
