import AppKit

enum AppIconRenderer {
    enum RenderError: Error {
        case bitmapCreationFailed
        case pngCreationFailed
        case invalidIconType
    }

    @MainActor
    static func render(to destination: URL) throws {
        let pixelSize = 1024
        guard let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: pixelSize,
            pixelsHigh: pixelSize,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else {
            throw RenderError.bitmapCreationFailed
        }
        bitmap.size = NSSize(width: pixelSize, height: pixelSize)

        guard let graphicsContext = NSGraphicsContext(bitmapImageRep: bitmap) else {
            throw RenderError.bitmapCreationFailed
        }

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = graphicsContext
        defer { NSGraphicsContext.restoreGraphicsState() }

        NSColor.clear.setFill()
        NSRect(x: 0, y: 0, width: pixelSize, height: pixelSize).fill()

        let background = NSBezierPath(
            roundedRect: NSRect(x: 72, y: 72, width: 880, height: 880),
            xRadius: 196,
            yRadius: 196
        )
        let backgroundGradient = NSGradient(
            starting: NSColor(red: 0.42, green: 0.48, blue: 1.0, alpha: 1),
            ending: NSColor(red: 0.32, green: 0.27, blue: 0.85, alpha: 1)
        )
        backgroundGradient?.draw(in: background, angle: -48)

        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor(red: 0.14, green: 0.1, blue: 0.47, alpha: 0.34)
        shadow.shadowBlurRadius = 42
        shadow.shadowOffset = NSSize(width: 0, height: -26)
        shadow.set()

        let monitor = NSBezierPath(
            roundedRect: NSRect(x: 196, y: 352, width: 632, height: 442),
            xRadius: 62,
            yRadius: 62
        )
        NSColor(red: 0.97, green: 0.98, blue: 1, alpha: 1).setFill()
        monitor.fill()
        NSGraphicsContext.restoreGraphicsState()

        let screen = NSBezierPath(
            roundedRect: NSRect(x: 226, y: 412, width: 572, height: 352),
            xRadius: 36,
            yRadius: 36
        )
        NSColor(red: 0.40, green: 0.46, blue: 0.91, alpha: 0.18).setFill()
        screen.fill()

        let stand = NSBezierPath()
        stand.move(to: NSPoint(x: 458, y: 352))
        stand.line(to: NSPoint(x: 566, y: 352))
        stand.line(to: NSPoint(x: 584, y: 278))
        stand.line(to: NSPoint(x: 440, y: 278))
        stand.close()
        NSColor(red: 0.97, green: 0.98, blue: 1, alpha: 1).setFill()
        stand.fill()

        let base = NSBezierPath(
            roundedRect: NSRect(x: 344, y: 226, width: 336, height: 52),
            xRadius: 26,
            yRadius: 26
        )
        base.fill()

        let arrowColor = NSColor(red: 0.33, green: 0.29, blue: 0.85, alpha: 1)
        arrowColor.setStroke()

        let arrowStem = NSBezierPath()
        arrowStem.move(to: NSPoint(x: 512, y: 678))
        arrowStem.line(to: NSPoint(x: 512, y: 524))
        arrowStem.lineWidth = 46
        arrowStem.lineCapStyle = .round
        arrowStem.stroke()

        let arrowHead = NSBezierPath()
        arrowHead.move(to: NSPoint(x: 438, y: 564))
        arrowHead.line(to: NSPoint(x: 512, y: 490))
        arrowHead.line(to: NSPoint(x: 586, y: 564))
        arrowHead.lineWidth = 46
        arrowHead.lineCapStyle = .round
        arrowHead.lineJoinStyle = .round
        arrowHead.stroke()

        let desktopLine = NSBezierPath(
            roundedRect: NSRect(x: 324, y: 434, width: 376, height: 24),
            xRadius: 12,
            yRadius: 12
        )
        arrowColor.withAlphaComponent(0.32).setFill()
        desktopLine.fill()

        guard let pngData = bitmap.representation(using: .png, properties: [:]) else {
            throw RenderError.pngCreationFailed
        }
        try pngData.write(to: destination, options: .atomic)
    }

    static func assembleICNS(from iconsetDirectory: URL, to destination: URL) throws {
        let entries = [
            ("icp4", "icon_16x16.png"),
            ("ic11", "icon_16x16@2x.png"),
            ("icp5", "icon_32x32.png"),
            ("ic12", "icon_32x32@2x.png"),
            ("icp6", "icon_32x32@2x.png"),
            ("ic07", "icon_128x128.png"),
            ("ic13", "icon_128x128@2x.png"),
            ("ic08", "icon_256x256.png"),
            ("ic14", "icon_256x256@2x.png"),
            ("ic09", "icon_512x512.png"),
            ("ic10", "icon_512x512@2x.png")
        ]

        var body = Data()
        for (type, filename) in entries {
            guard type.utf8.count == 4 else { throw RenderError.invalidIconType }
            let pngData = try Data(contentsOf: iconsetDirectory.appendingPathComponent(filename))
            body.append(contentsOf: type.utf8)
            body.appendBigEndian(UInt32(pngData.count + 8))
            body.append(pngData)
        }

        var icnsData = Data("icns".utf8)
        icnsData.appendBigEndian(UInt32(body.count + 8))
        icnsData.append(body)
        try icnsData.write(to: destination, options: .atomic)
    }
}

private extension Data {
    mutating func appendBigEndian(_ value: UInt32) {
        var bigEndianValue = value.bigEndian
        Swift.withUnsafeBytes(of: &bigEndianValue) { bytes in
            append(contentsOf: bytes)
        }
    }
}
