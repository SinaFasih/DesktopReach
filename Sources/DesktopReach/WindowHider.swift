import AppKit

@MainActor
final class WindowHider {
    private struct HiddenApplication {
        let processIdentifier: pid_t
    }

    var onFinderControlFailure: ((FinderWindowController.ControlError) -> Void)?

    private(set) var isDesktopVisible = false
    private var hiddenApplications: [HiddenApplication] = []
    private var previouslyFrontmostProcessIdentifier: pid_t?
    private var finderWasHidden = false
    private var operationGeneration = 0
    private var pendingHidePasses: [DispatchWorkItem] = []
    private let finderWindowController = FinderWindowController()

    @discardableResult
    func toggle() -> Bool {
        if isDesktopVisible {
            restoreWindows()
        } else {
            hideWindows()
        }
        return isDesktopVisible
    }

    func hideWindows() {
        cancelPendingHidePasses()
        operationGeneration += 1
        let currentGeneration = operationGeneration

        let workspace = NSWorkspace.shared
        if !isDesktopVisible {
            finderWasHidden = finderApplication(in: workspace.runningApplications)?.isHidden ?? false
            previouslyFrontmostProcessIdentifier = workspace.frontmostApplication?.processIdentifier
            hiddenApplications.removeAll()
            isDesktopVisible = true
        }

        collectVisibleApplications(from: workspace.runningApplications)

        performHidePass()

        // Hiding another process is asynchronous. These short verification
        // passes catch slow apps while keeping the first click immediate.
        for delay in [0.06, 0.16, 0.36, 0.75] {
            let workItem = DispatchWorkItem { [weak self] in
                guard let self,
                      self.isDesktopVisible,
                      self.operationGeneration == currentGeneration else { return }
                self.performHidePass()
            }
            pendingHidePasses.append(workItem)
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: workItem)
        }
    }

    func restoreWindows() {
        guard isDesktopVisible else { return }

        cancelPendingHidePasses()
        operationGeneration += 1

        let runningApplications = NSWorkspace.shared.runningApplications
        for hiddenApplication in hiddenApplications {
            runningApplications
                .first(where: { $0.processIdentifier == hiddenApplication.processIdentifier })?
                .unhide()
        }

        if case .failure(let error) = finderWindowController.restoreWindows() {
            onFinderControlFailure?(error)
        }

        if let previouslyFrontmostProcessIdentifier,
           let previousApplication = runningApplications.first(where: {
               $0.processIdentifier == previouslyFrontmostProcessIdentifier
           }) {
            previousApplication.unhide()
            previousApplication.activate(options: [])
        }

        if finderWasHidden,
           previouslyFrontmostProcessIdentifier != finderApplication(in: runningApplications)?.processIdentifier {
            finderApplication(in: runningApplications)?.hide()
        }

        hiddenApplications.removeAll()
        previouslyFrontmostProcessIdentifier = nil
        finderWasHidden = false
        isDesktopVisible = false
    }

    private func performHidePass() {
        let runningApplications = NSWorkspace.shared.runningApplications
        for hiddenApplication in hiddenApplications {
            guard let application = runningApplications.first(where: {
                $0.processIdentifier == hiddenApplication.processIdentifier
            }), !application.isHidden, !application.isTerminated else { continue }
            application.hide()
        }

        // Finder must remain active. If Finder is hidden too, macOS revives a
        // different app automatically, which makes its windows reappear.
        if let finder = finderApplication(in: runningApplications) {
            finder.unhide()
            finder.activate(options: [.activateIgnoringOtherApps])
        }

        // Finder activation can bring its windows forward again. Minimize them
        // after activation on every verification pass so a single click is
        // enough even when Finder responds asynchronously.
        if case .failure(let error) = finderWindowController.minimizeVisibleWindows() {
            onFinderControlFailure?(error)
        }
    }

    private func collectVisibleApplications(from applications: [NSRunningApplication]) {
        let ownProcessIdentifier = ProcessInfo.processInfo.processIdentifier
        var knownProcessIdentifiers = Set(hiddenApplications.map(\.processIdentifier))

        for application in applications {
            guard application.processIdentifier != ownProcessIdentifier,
                  application.bundleIdentifier != "com.apple.finder",
                  application.activationPolicy == .regular,
                  !application.isHidden,
                  !application.isTerminated,
                  !knownProcessIdentifiers.contains(application.processIdentifier) else { continue }

            hiddenApplications.append(
                HiddenApplication(processIdentifier: application.processIdentifier)
            )
            knownProcessIdentifiers.insert(application.processIdentifier)
        }
    }

    private func finderApplication(in applications: [NSRunningApplication]) -> NSRunningApplication? {
        applications.first(where: { $0.bundleIdentifier == "com.apple.finder" })
    }

    private func cancelPendingHidePasses() {
        pendingHidePasses.forEach { $0.cancel() }
        pendingHidePasses.removeAll()
    }
}
