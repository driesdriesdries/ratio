# Ratio

A small macOS menu bar app for splitting windows at the ratios you actually use: 50/50, 60/40, 66/33, or your own.

## Install

1. Download `Ratio-x.y.z.zip` from [Releases](https://github.com/driesdriesdries/ratio/releases/latest), unzip it and drag Ratio to Applications.
2. Open it. macOS will refuse, because Ratio isn't notarized. Go to System Settings > Privacy & Security and click **Open Anyway**.
3. Allow Accessibility access when asked, so Ratio can move other apps' windows.

Works on macOS 14 or later, Apple Silicon and Intel.

## Use

- **⌃⌥←** puts the front window on the left at 40%. **⌃⌥→** puts it on the right at 60%.
- **⌃⌥Space** splits your two front windows 40/60: the one further left gets 40%, the other 60%.
- **⌃⌥↩** makes the front window fill the screen (menu bar and Dock stay visible).
- **⌃⌥⇧↑** and **⌃⌥⇧↓** move the front window to the next or previous display, keeping its side and size.
- **⌃⌥⇧←** and **⌃⌥⇧→** step through your ratio list on that side.
- The menu bar icon lists every ratio for both sides.
- **Settings** lets you change any shortcut, add new ones, and add, remove or reorder ratios.

## Build

Needs Xcode and [xcodegen](https://github.com/yonaskolb/XcodeGen).

```sh
scripts/install.sh   # builds Release, installs to ~/Applications, launches
scripts/release.sh   # universal build, zipped into dist/ for GitHub Releases
```

The Xcode project is generated from `project.yml`; don't commit `Ratio.xcodeproj`.

Plan and milestones: [docs/PLAN.md](docs/PLAN.md).

## Licence

MIT. Made by [Andries Bester](https://andriesbester.com).
