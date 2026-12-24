import AppKit
import SwiftUI

struct ShortcutRecorder: NSViewRepresentable {
    let shortcut: Shortcut
    let onChange: (Shortcut) -> Void

    func makeNSView(context: Context) -> ShortcutRecorderControl {
        let control = ShortcutRecorderControl()
        control.shortcut = shortcut
        control.onChange = onChange
        return control
    }

    func updateNSView(_ nsView: ShortcutRecorderControl, context: Context) {
        nsView.onChange = onChange
        if !nsView.isRecording {
            nsView.shortcut = shortcut
        }
    }
}

final class ShortcutRecorderControl: NSView {
    var onChange: ((Shortcut) -> Void)?
    var shortcut: Shortcut = .defaultShortcut {
        didSet { needsDisplay = true }
    }
    private(set) var isRecording = false {
        didSet { needsDisplay = true }
    }
    private var validationMessage: String?

    override var acceptsFirstResponder: Bool { true }
    override var intrinsicContentSize: NSSize { NSSize(width: 190, height: 36) }
    override var focusRingMaskBounds: NSRect { bounds.insetBy(dx: 1, dy: 1) }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 7, yRadius: 7)
        NSColor.controlBackgroundColor.setFill()
        path.fill()

        (isRecording ? NSColor.controlAccentColor : NSColor.separatorColor).setStroke()
        path.lineWidth = isRecording ? 2 : 1
        path.stroke()

        let text: String
        if let validationMessage {
            text = validationMessage
        } else if isRecording {
            text = "Type your shortcut…"
        } else {
            text = shortcut.displayName
        }

        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 15, weight: .medium),
            .foregroundColor: validationMessage == nil
                ? NSColor.labelColor
                : NSColor.systemOrange,
            .paragraphStyle: paragraphStyle
        ]
        let attributedText = NSAttributedString(string: text, attributes: attributes)
        let textRect = NSRect(x: 8, y: (bounds.height - 19) / 2, width: bounds.width - 16, height: 19)
        attributedText.draw(in: textRect)
    }

    override func mouseDown(with event: NSEvent) {
        validationMessage = nil
        isRecording = true
        window?.makeFirstResponder(self)
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 {
            validationMessage = nil
            isRecording = false
            window?.makeFirstResponder(nil)
            return
        }

        guard let newShortcut = Shortcut.from(event: event) else {
            validationMessage = "Add a modifier key"
            NSSound.beep()
            needsDisplay = true
            return
        }

        shortcut = newShortcut
        validationMessage = nil
        isRecording = false
        onChange?(newShortcut)
        window?.makeFirstResponder(nil)
    }

    override func resignFirstResponder() -> Bool {
        validationMessage = nil
        isRecording = false
        return super.resignFirstResponder()
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard isRecording, event.type == .keyDown else {
            return super.performKeyEquivalent(with: event)
        }
        keyDown(with: event)
        return true
    }
}
