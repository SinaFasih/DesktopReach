# DesktopReach

**[Download DesktopReach 1.5.0 for macOS (.zip)](https://github.com/SinaFasih/DesktopReach/releases/download/v1.5.0/DesktopReach-1.5.0.zip)**

DesktopReach is a free, open-source macOS menu-bar app for getting to your
desktop with one click or a customizable keyboard shortcut.

## Download and install

Download `DesktopReach-1.5.0.zip` from the repository's **Releases** section.
Extract the ZIP and move `DesktopReach.app` to Applications. DesktopReach
supports macOS 13 or later on Intel and Apple silicon.

**This build is ad-hoc signed and has not been notarized by Apple.** macOS may
block it on first launch. You can review the source and build it locally using
the instructions below. See [Apple's guidance on opening downloaded apps](https://support.apple.com/en-us/102445).

## Use

- Left-click the display icon to hide all currently visible windows.
- Use the default **Control–Option–D** shortcut from anywhere.
- Right-click the icon to restore windows, open Settings, or quit.
- Settings includes both **Always Hide** (the default) and **Hide / Restore**
  trigger behavior.
- **Launch DesktopReach at Login** is enabled by default after the app is moved
  to the Applications folder, and can be turned off in Settings.
- Quit restores any apps DesktopReach previously hid.

The global shortcut does not need input monitoring. On first use, macOS asks
for Accessibility access so DesktopReach can minimize Finder windows directly
and restore only the windows that it minimized.

## Build

Install Apple's Xcode Command Line Tools on your Mac, then run this from the
repository root:

```sh
./scripts/build-app.sh
```

The finished app is placed at `outputs/DesktopReach.app`. It supports macOS 13
and later.

## Support

DesktopReach is free to download and use. If it helps you, consider a one-time
contribution of **CA$3** [on Ko-fi](https://ko-fi.com/L1G72D0EG1). Contributions are optional.

## License

[MIT](LICENSE)
