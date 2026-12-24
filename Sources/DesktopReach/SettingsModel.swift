import AppKit
import Combine

enum TriggerBehavior: String, CaseIterable, Identifiable {
    case alwaysHide
    case toggle

    var id: String { rawValue }
}

@MainActor
final class SettingsModel: ObservableObject {
    @Published private(set) var shortcut: Shortcut
    @Published private(set) var message: String?
    @Published private(set) var triggerBehavior: TriggerBehavior
    @Published private(set) var launchAtLoginEnabled: Bool
    @Published private(set) var launchAtLoginMessage: String?
    @Published private(set) var launchAtLoginNeedsApproval: Bool

    private let hotKeyManager: HotKeyManager
    private static let triggerBehaviorKey = "triggerBehavior"
    private static let launchAtLoginPreferenceKey = "launchAtLoginPreference"

    init(hotKeyManager: HotKeyManager) {
        self.hotKeyManager = hotKeyManager
        shortcut = ShortcutStorage.load()
        triggerBehavior = TriggerBehavior(
            rawValue: UserDefaults.standard.string(forKey: Self.triggerBehaviorKey) ?? ""
        ) ?? .alwaysHide

        let defaults = UserDefaults.standard
        let hasLaunchPreference = defaults.object(forKey: Self.launchAtLoginPreferenceKey) != nil
        let wantsLaunchAtLogin = hasLaunchPreference
            ? defaults.bool(forKey: Self.launchAtLoginPreferenceKey)
            : true
        if !hasLaunchPreference {
            defaults.set(true, forKey: Self.launchAtLoginPreferenceKey)
        }
        let launchState = wantsLaunchAtLogin
            ? LaunchAtLoginManager.enable()
            : LaunchAtLoginManager.disable()
        launchAtLoginEnabled = launchState.isEnabled
        launchAtLoginMessage = launchState.message
        launchAtLoginNeedsApproval = launchState.needsApproval

        switch hotKeyManager.register(shortcut) {
        case .success:
            message = nil
        case .alreadyInUse:
            message = "That shortcut is already used by another app. Choose a new one."
        case .failure(let status):
            message = "The shortcut could not be registered (error " + String(status) + ")."
        }
    }

    func apply(_ newShortcut: Shortcut) {
        let previousShortcut = shortcut

        switch hotKeyManager.register(newShortcut) {
        case .success:
            shortcut = newShortcut
            ShortcutStorage.save(newShortcut)
            message = nil
        case .alreadyInUse:
            _ = hotKeyManager.register(previousShortcut)
            message = "That shortcut is already used by another app. Choose a new one."
        case .failure(let status):
            _ = hotKeyManager.register(previousShortcut)
            message = "The shortcut could not be registered (error " + String(status) + ")."
        }
    }

    func resetToDefault() {
        apply(.defaultShortcut)
    }

    func setTriggerBehavior(_ behavior: TriggerBehavior) {
        triggerBehavior = behavior
        UserDefaults.standard.set(behavior.rawValue, forKey: Self.triggerBehaviorKey)
    }

    func setLaunchAtLoginEnabled(_ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: Self.launchAtLoginPreferenceKey)
        applyLaunchAtLoginState(
            enabled ? LaunchAtLoginManager.enable() : LaunchAtLoginManager.disable()
        )
    }

    func refreshLaunchAtLoginState() {
        let wantsLaunchAtLogin = UserDefaults.standard.bool(
            forKey: Self.launchAtLoginPreferenceKey
        )
        applyLaunchAtLoginState(
            wantsLaunchAtLogin
                ? LaunchAtLoginManager.enable()
                : LaunchAtLoginManager.currentState()
        )
    }

    func openLoginItemsSettings() {
        LaunchAtLoginManager.openLoginItemsSettings()
    }

    private func applyLaunchAtLoginState(_ state: LaunchAtLoginManager.State) {
        launchAtLoginEnabled = state.isEnabled
        launchAtLoginMessage = state.message
        launchAtLoginNeedsApproval = state.needsApproval
    }
}
