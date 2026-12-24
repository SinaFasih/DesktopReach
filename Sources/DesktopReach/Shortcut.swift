import AppKit

struct Shortcut: Codable, Equatable {
    let keyCode: UInt32
    let modifiersRawValue: UInt
    let keyLabel: String

    static let defaultShortcut = Shortcut(
        keyCode: 2, // D on the standard macOS keyboard layout.
        modifiersRawValue: NSEvent.ModifierFlags([.control, .option]).rawValue,
        keyLabel: "D"
    )

    var modifierFlags: NSEvent.ModifierFlags {
        NSEvent.ModifierFlags(rawValue: modifiersRawValue)
            .intersection(.deviceIndependentFlagsMask)
    }

    var displayName: String {
        var result = ""
        let flags = modifierFlags

        if flags.contains(.control) { result += "⌃" }
        if flags.contains(.option) { result += "⌥" }
        if flags.contains(.shift) { result += "⇧" }
        if flags.contains(.command) { result += "⌘" }

        return result + keyLabel
    }

    static func from(event: NSEvent) -> Shortcut? {
        let flags = event.modifierFlags
            .intersection(.deviceIndependentFlagsMask)
            .intersection([.command, .option, .control, .shift])
        let keyCode = UInt32(event.keyCode)

        // Plain function keys are safe global shortcuts. Other keys need a modifier
        // so normal typing can never be intercepted.
        guard !flags.isEmpty || functionKeyCodes.contains(keyCode) else {
            return nil
        }

        return Shortcut(
            keyCode: keyCode,
            modifiersRawValue: flags.rawValue,
            keyLabel: label(for: event)
        )
    }

    private static let functionKeyCodes: Set<UInt32> = [
        122, 120, 99, 118, 96, 97, 98, 100, 101, 109,
        103, 111, 105, 107, 113, 106, 64, 79, 80, 90
    ]

    private static func label(for event: NSEvent) -> String {
        let specialKeys: [UInt16: String] = [
            36: "↩", 48: "⇥", 49: "Space", 51: "⌫", 53: "Esc",
            71: "Clear", 76: "⌤", 114: "Help", 115: "Home",
            116: "Page Up", 117: "⌦", 119: "End", 121: "Page Down",
            123: "←", 124: "→", 125: "↓", 126: "↑",
            122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5",
            97: "F6", 98: "F7", 100: "F8", 101: "F9", 109: "F10",
            103: "F11", 111: "F12", 105: "F13", 107: "F14",
            113: "F15", 106: "F16", 64: "F17", 79: "F18",
            80: "F19", 90: "F20"
        ]

        if let special = specialKeys[event.keyCode] {
            return special
        }

        let characters = event.charactersIgnoringModifiers?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
        return characters?.isEmpty == false ? characters! : "Key " + String(event.keyCode)
    }
}

enum ShortcutStorage {
    private static let defaultsKey = "desktopReachShortcut"

    static func load(from defaults: UserDefaults = .standard) -> Shortcut {
        guard
            let data = defaults.data(forKey: defaultsKey),
            let shortcut = try? JSONDecoder().decode(Shortcut.self, from: data)
        else {
            return .defaultShortcut
        }
        return shortcut
    }

    static func save(_ shortcut: Shortcut, to defaults: UserDefaults = .standard) {
        guard let data = try? JSONEncoder().encode(shortcut) else { return }
        defaults.set(data, forKey: defaultsKey)
    }
}
