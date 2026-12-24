import AppKit
import Combine
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let windowHider = WindowHider()
    private var statusItem: NSStatusItem!
    private var contextMenu: NSMenu!
    private var toggleMenuItem: NSMenuItem!
    private var settingsWindowController: NSWindowController?
    private var lastToggleTime: TimeInterval = 0
    private var hasShownFinderControlAlert = false
    private var triggerBehaviorObserver: AnyCancellable?

    private lazy var hotKeyManager = HotKeyManager { [weak self] in
        self?.handlePrimaryTrigger()
    }
    private lazy var settingsModel = SettingsModel(hotKeyManager: hotKeyManager)

    func applicationDidFinishLaunching(_ notification: Notification) {
        windowHider.onFinderControlFailure = { [weak self] error in
            self?.handleFinderControlFailure(error)
        }
        _ = settingsModel
        configureStatusItem()
        configureContextMenu()
        triggerBehaviorObserver = settingsModel.$triggerBehavior.sink { [weak self] _ in
            guard let self else { return }
            self.updateStatusIcon(desktopIsVisible: self.windowHider.isDesktopVisible)
        }

        if !UserDefaults.standard.bool(forKey: "hasShownWelcome") {
            UserDefaults.standard.set(true, forKey: "hasShownWelcome")
            showSettings()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        windowHider.restoreWindows()
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        settingsModel.refreshLaunchAtLoginState()
    }

    private func configureStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        guard let button = statusItem.button else { return }

        button.image = NSImage(systemSymbolName: "display", accessibilityDescription: "Show Desktop")
        button.image?.isTemplate = true
        button.toolTip = "DesktopReach — left-click to show the desktop; right-click for options"
        button.target = self
        button.action = #selector(statusItemClicked(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    private func configureContextMenu() {
        contextMenu = NSMenu()
        contextMenu.autoenablesItems = false

        toggleMenuItem = NSMenuItem(
            title: "Show Desktop",
            action: #selector(toggleFromMenu(_:)),
            keyEquivalent: ""
        )
        toggleMenuItem.target = self
        contextMenu.addItem(toggleMenuItem)

        contextMenu.addItem(.separator())

        let settingsItem = NSMenuItem(
            title: "Settings…",
            action: #selector(openSettings(_:)),
            keyEquivalent: ","
        )
        settingsItem.keyEquivalentModifierMask = .command
        settingsItem.target = self
        contextMenu.addItem(settingsItem)

        contextMenu.addItem(.separator())

        let quitItem = NSMenuItem(
            title: "Quit DesktopReach",
            action: #selector(quit(_:)),
            keyEquivalent: "q"
        )
        quitItem.keyEquivalentModifierMask = .command
        quitItem.target = self
        contextMenu.addItem(quitItem)
    }

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        if NSApp.currentEvent?.type == .rightMouseUp {
            updateMenuState()
            let location = NSPoint(x: 0, y: sender.bounds.height + 4)
            contextMenu.popUp(positioning: nil, at: location, in: sender)
        } else {
            handlePrimaryTrigger()
        }
    }

    @objc private func toggleFromMenu(_ sender: Any?) {
        let desktopIsVisible = windowHider.toggle()
        updateStatusIcon(desktopIsVisible: desktopIsVisible)
        updateMenuState()
    }

    private func handlePrimaryTrigger() {
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastToggleTime > 0.25 else { return }
        lastToggleTime = now

        let behavior = settingsModel.triggerBehavior
        if behavior == .alwaysHide || !windowHider.isDesktopVisible {
            settingsWindowController?.window?.orderOut(nil)
        }

        let desktopIsVisible: Bool
        switch behavior {
        case .alwaysHide:
            windowHider.hideWindows()
            desktopIsVisible = true
        case .toggle:
            desktopIsVisible = windowHider.toggle()
        }

        updateStatusIcon(desktopIsVisible: desktopIsVisible)
        updateMenuState()
    }

    private func handleFinderControlFailure(_ error: FinderWindowController.ControlError) {
        guard !hasShownFinderControlAlert else { return }
        hasShownFinderControlAlert = true

        DispatchQueue.main.async { [weak self] in
            guard self != nil else { return }

            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = error.settingsPane == .accessibility
                ? "Accessibility permission is needed"
                : "Finder windows could not be hidden"
            alert.informativeText = error.settingsPane == .accessibility
                ? "DesktopReach hid the other apps, but it needs Accessibility access to minimize Finder windows. Enable DesktopReach under System Settings → Privacy & Security → Accessibility, then click the menu-bar icon again."
                : "DesktopReach hid the other apps, but Finder did not accept the window command.\n\nFinder error " + String(error.number) + ": " + error.message
            alert.addButton(withTitle: "Open Privacy Settings")
            alert.addButton(withTitle: "Not Now")

            NSApp.activate(ignoringOtherApps: true)
            let pane = error.settingsPane == .accessibility
                ? "Privacy_Accessibility"
                : "Privacy_Automation"
            if alert.runModal() == .alertFirstButtonReturn,
               let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?" + pane) {
                NSWorkspace.shared.open(url)
            }
        }
    }

    private func updateStatusIcon(desktopIsVisible: Bool) {
        let showsToggleState = settingsModel.triggerBehavior == .toggle
        let symbolName = showsToggleState && desktopIsVisible
            ? "display.and.arrow.down"
            : "display"
        let accessibilityDescription = showsToggleState && desktopIsVisible
            ? "Restore Windows"
            : "Hide Windows"
        statusItem.button?.image = NSImage(
            systemSymbolName: symbolName,
            accessibilityDescription: accessibilityDescription
        ) ?? NSImage(systemSymbolName: "display", accessibilityDescription: "DesktopReach")
        statusItem.button?.image?.isTemplate = true
    }

    private func updateMenuState() {
        toggleMenuItem.title = windowHider.isDesktopVisible ? "Restore Windows" : "Show Desktop"
    }

    @objc private func openSettings(_ sender: Any?) {
        showSettings()
    }

    private func showSettings() {
        if settingsWindowController == nil {
            let hostingController = NSHostingController(rootView: SettingsView(model: settingsModel))
            let window = NSWindow(contentViewController: hostingController)
            window.title = "DesktopReach Settings"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.setContentSize(hostingController.view.fittingSize)
            window.center()
            settingsWindowController = NSWindowController(window: window)
        }

        NSApp.activate(ignoringOtherApps: true)
        settingsWindowController?.showWindow(nil)
        settingsWindowController?.window?.makeKeyAndOrderFront(nil)
    }

    @objc private func quit(_ sender: Any?) {
        windowHider.restoreWindows()
        NSApp.terminate(nil)
    }
}
