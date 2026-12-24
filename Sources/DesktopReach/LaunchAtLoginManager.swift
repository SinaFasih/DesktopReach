import AppKit
import ServiceManagement

@MainActor
enum LaunchAtLoginManager {
    struct State {
        let isEnabled: Bool
        let message: String?
        let needsApproval: Bool
    }

    static func enable() -> State {
        guard isInstalledInApplicationsFolder else {
            return State(
                isEnabled: false,
                message: "Move DesktopReach to the Applications folder and reopen it to enable automatic launch.",
                needsApproval: false
            )
        }

        let service = SMAppService.mainApp
        switch service.status {
        case .enabled:
            return State(isEnabled: true, message: nil, needsApproval: false)
        case .requiresApproval:
            return approvalRequiredState
        case .notRegistered, .notFound:
            do {
                try service.register()
                return state(for: service.status)
            } catch {
                return State(
                    isEnabled: false,
                    message: "Launch at Login could not be enabled: " + error.localizedDescription,
                    needsApproval: service.status == .requiresApproval
                )
            }
        @unknown default:
            return State(isEnabled: false, message: "The Login Item status is unknown.", needsApproval: false)
        }
    }

    static func disable() -> State {
        let service = SMAppService.mainApp
        guard service.status != .notRegistered else {
            return State(isEnabled: false, message: nil, needsApproval: false)
        }

        do {
            try service.unregister()
            return State(isEnabled: false, message: nil, needsApproval: false)
        } catch {
            let currentState = state(for: service.status)
            return State(
                isEnabled: currentState.isEnabled,
                message: "Launch at Login could not be disabled: " + error.localizedDescription,
                needsApproval: currentState.needsApproval
            )
        }
    }

    static func currentState() -> State {
        state(for: SMAppService.mainApp.status)
    }

    static func openLoginItemsSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }

    private static func state(for status: SMAppService.Status) -> State {
        switch status {
        case .enabled:
            return State(isEnabled: true, message: nil, needsApproval: false)
        case .requiresApproval:
            return approvalRequiredState
        case .notRegistered, .notFound:
            return State(isEnabled: false, message: nil, needsApproval: false)
        @unknown default:
            return State(isEnabled: false, message: "The Login Item status is unknown.", needsApproval: false)
        }
    }

    private static var approvalRequiredState: State {
        State(
            isEnabled: false,
            message: "Approval is required in System Settings → General → Login Items.",
            needsApproval: true
        )
    }

    private static var isInstalledInApplicationsFolder: Bool {
        let appPath = Bundle.main.bundleURL.standardizedFileURL.path
        let localApplicationsPath = "/Applications/"
        let userApplicationsPath = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Applications", isDirectory: true)
            .path + "/"
        return appPath.hasPrefix(localApplicationsPath) || appPath.hasPrefix(userApplicationsPath)
    }
}
