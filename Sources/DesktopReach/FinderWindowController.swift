import AppKit
import ApplicationServices

@MainActor
final class FinderWindowController {
    struct ControlError: Error {
        enum SettingsPane {
            case accessibility
        }

        let number: Int
        let message: String
        let settingsPane: SettingsPane?
    }

    private var minimizedWindows: [AXUIElement] = []

    func minimizeVisibleWindows() -> Result<Void, ControlError> {
        let promptOptions = [
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true
        ] as CFDictionary

        guard AXIsProcessTrustedWithOptions(promptOptions) else {
            return .failure(
                ControlError(
                    number: Int(AXError.apiDisabled.rawValue),
                    message: "DesktopReach needs Accessibility access to minimize Finder windows.",
                    settingsPane: .accessibility
                )
            )
        }

        guard let finder = NSWorkspace.shared.runningApplications.first(where: {
            $0.bundleIdentifier == "com.apple.finder"
        }) else {
            return .success(())
        }

        let finderElement = AXUIElementCreateApplication(finder.processIdentifier)
        var windowsValue: CFTypeRef?
        let copyResult = AXUIElementCopyAttributeValue(
            finderElement,
            kAXWindowsAttribute as CFString,
            &windowsValue
        )

        guard copyResult == .success else {
            return .failure(controlError(for: copyResult, action: "read Finder windows"))
        }

        guard let windows = windowsValue as? [AXUIElement] else {
            return .success(())
        }

        var firstFailure: AXError?
        for window in windows {
            guard minimizedState(of: window) == false else { continue }

            var isSettable = DarwinBoolean(false)
            let settableResult = AXUIElementIsAttributeSettable(
                window,
                kAXMinimizedAttribute as CFString,
                &isSettable
            )
            guard settableResult == .success, isSettable.boolValue else {
                if settableResult != .success, firstFailure == nil {
                    firstFailure = settableResult
                }
                continue
            }

            let minimizeResult = AXUIElementSetAttributeValue(
                window,
                kAXMinimizedAttribute as CFString,
                kCFBooleanTrue
            )
            if minimizeResult == .success {
                remember(window)
            } else if firstFailure == nil {
                firstFailure = minimizeResult
            }
        }

        if minimizedWindows.isEmpty, let firstFailure {
            return .failure(controlError(for: firstFailure, action: "minimize Finder windows"))
        }
        return .success(())
    }

    func restoreWindows() -> Result<Void, ControlError> {
        guard !minimizedWindows.isEmpty else { return .success(()) }
        guard AXIsProcessTrusted() else {
            minimizedWindows.removeAll()
            return .failure(
                ControlError(
                    number: Int(AXError.apiDisabled.rawValue),
                    message: "Accessibility access is no longer available.",
                    settingsPane: .accessibility
                )
            )
        }

        var firstFailure: AXError?
        for window in minimizedWindows {
            let restoreResult = AXUIElementSetAttributeValue(
                window,
                kAXMinimizedAttribute as CFString,
                kCFBooleanFalse
            )
            if restoreResult != .success,
               restoreResult != .invalidUIElement,
               firstFailure == nil {
                firstFailure = restoreResult
            }
        }
        minimizedWindows.removeAll()

        if let firstFailure {
            return .failure(controlError(for: firstFailure, action: "restore Finder windows"))
        }
        return .success(())
    }

    private func minimizedState(of window: AXUIElement) -> Bool? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(
            window,
            kAXMinimizedAttribute as CFString,
            &value
        ) == .success else {
            return nil
        }
        return (value as? NSNumber)?.boolValue
    }

    private func remember(_ window: AXUIElement) {
        guard !minimizedWindows.contains(where: { CFEqual($0, window) }) else { return }
        minimizedWindows.append(window)
    }

    private func controlError(for error: AXError, action: String) -> ControlError {
        ControlError(
            number: Int(error.rawValue),
            message: "DesktopReach could not \(action) (Accessibility error \(error.rawValue)).",
            settingsPane: error == .apiDisabled ? .accessibility : nil
        )
    }
}
