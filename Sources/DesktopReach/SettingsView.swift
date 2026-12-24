import SwiftUI

struct SettingsView: View {
    @ObservedObject var model: SettingsModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 14) {
                Image(systemName: "display")
                    .font(.system(size: 34, weight: .medium))
                    .foregroundStyle(.tint)
                    .frame(width: 48, height: 48)

                VStack(alignment: .leading, spacing: 3) {
                    Text("DesktopReach")
                        .font(.title2.weight(.semibold))
                    Text("Your desktop, one click away.")
                        .foregroundStyle(.secondary)
                }
            }

            Divider()

            VStack(alignment: .leading, spacing: 9) {
                Text("Menu-bar icon and shortcut")
                    .fontWeight(.medium)

                Picker(
                    "Trigger behavior",
                    selection: Binding(
                        get: { model.triggerBehavior },
                        set: { model.setTriggerBehavior($0) }
                    )
                ) {
                    Text("Always Hide").tag(TriggerBehavior.alwaysHide)
                    Text("Hide / Restore").tag(TriggerBehavior.toggle)
                }
                .labelsHidden()
                .pickerStyle(.segmented)

                Text(model.triggerBehavior == .alwaysHide
                     ? "Every click hides all currently visible windows. Restore them from the right-click menu."
                     : "The first click hides windows; the next click restores them.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider()

            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    Text("Keyboard shortcut")
                        .fontWeight(.medium)
                    Spacer()
                    ShortcutRecorder(shortcut: model.shortcut, onChange: model.apply)
                        .frame(width: 190, height: 36)
                }

                HStack(alignment: .top) {
                    Text(model.message ?? "Click the shortcut, then type a new key combination.")
                        .font(.callout)
                        .foregroundStyle(model.message == nil ? Color.secondary : Color.orange)
                    Spacer()
                    Button("Reset") {
                        model.resetToDefault()
                    }
                    .controlSize(.small)
                }
            }

            Divider()

            VStack(alignment: .leading, spacing: 9) {
                Toggle(
                    "Launch DesktopReach at Login",
                    isOn: Binding(
                        get: { model.launchAtLoginEnabled },
                        set: { model.setLaunchAtLoginEnabled($0) }
                    )
                )
                .toggleStyle(.switch)

                if let launchAtLoginMessage = model.launchAtLoginMessage {
                    HStack(alignment: .firstTextBaseline) {
                        Text(launchAtLoginMessage)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer()
                        if model.launchAtLoginNeedsApproval {
                            Button("Open Login Items") {
                                model.openLoginItemsSettings()
                            }
                            .controlSize(.small)
                        }
                    }
                } else {
                    Text("Keeps the menu-bar shortcut ready after every Mac restart.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }

            Divider()

            Label {
                Text("Right-click the menu-bar icon to restore windows, open Settings, or Quit. On first use, macOS asks for Accessibility permission so Finder windows can be minimized and restored reliably.")
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "info.circle")
            }
            .font(.callout)
            .foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(width: 480)
    }
}
