import AppKit
import Darwin

@main
enum DesktopReachMain {
    @MainActor
    static func main() {
        if CommandLine.arguments.count == 3,
           CommandLine.arguments[1] == "--render-app-icon" {
            do {
                try AppIconRenderer.render(
                    to: URL(fileURLWithPath: CommandLine.arguments[2])
                )
            } catch {
                FileHandle.standardError.write(
                    Data(("Unable to render app icon: " + String(describing: error) + "\n").utf8)
                )
                exit(EXIT_FAILURE)
            }
            return
        }

        if CommandLine.arguments.count == 4,
           CommandLine.arguments[1] == "--assemble-app-icon" {
            do {
                try AppIconRenderer.assembleICNS(
                    from: URL(fileURLWithPath: CommandLine.arguments[2]),
                    to: URL(fileURLWithPath: CommandLine.arguments[3])
                )
            } catch {
                FileHandle.standardError.write(
                    Data(("Unable to assemble app icon: " + String(describing: error) + "\n").utf8)
                )
                exit(EXIT_FAILURE)
            }
            return
        }

        let application = NSApplication.shared
        let delegate = AppDelegate()

        application.setActivationPolicy(.accessory)
        application.delegate = delegate
        application.run()

        withExtendedLifetime(delegate) {}
    }
}
