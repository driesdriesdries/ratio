# Ratio

A small macOS menu bar app for splitting windows at the ratios you actually use: 50/50, 60/40, 66/33, or your own.

## Use

- **⌃⌥⇧←** puts the front window on the left. Press again to step through your ratios.
- **⌃⌥⇧→** does the same on the right.
- The menu bar icon lists every ratio for both sides.
- **Settings** lets you add, remove and reorder ratios.

Ratio needs Accessibility access (System Settings > Privacy & Security > Accessibility) to move other apps' windows.

## Build

Needs Xcode and [xcodegen](https://github.com/yonaskolb/XcodeGen).

```sh
scripts/install.sh   # builds Release, installs to ~/Applications, launches
```

The Xcode project is generated from `project.yml`; don't commit `Ratio.xcodeproj`.

Plan and milestones: [docs/PLAN.md](docs/PLAN.md).
