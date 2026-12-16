# Ratio: plan

Ratio (working name) is a menu bar window manager for macOS, focused on uneven splits.
It is for Dries's daily use first, and a portfolio piece second (public repo + case study on andriesbester.com).

Decisions (2026-12-16):
- Trigger: keyboard shortcuts plus a menu bar menu. Drag-to-edge snapping is later, if ever.
- Scope: splits only (50/50, 33/66, 60/40, both sides) plus custom ratios. Update 2026-12-16: Dries is replacing Rectangle with Ratio, so ⌃⌥ + arrows now belong to Ratio. Candidates if he misses them: maximize, center, next display.
- Portfolio: public GitHub repo, signed and notarized build, case study on andriesbester.com.

Stack: Swift 5 mode, SwiftUI MenuBarExtra, Accessibility API (AXUIElement) to move windows, Carbon RegisterEventHotKey for global shortcuts. xcodegen generates the Xcode project from project.yml. `scripts/install.sh` builds and installs to ~/Applications.

## Milestones

### M1: daily driver (in progress)
- [x] Menu bar app with Left/Right items for every ratio
- [x] ⌃⌥⇧← / ⌃⌥⇧→ cycle through the ratio list on that side
- [x] Editable shortcuts in Settings (recorder); defaults ⌃⌥← left 40%, ⌃⌥→ right 60% (pulled forward from M2, 2026-12-16, as Dries drops Rectangle)
- [x] Settings window: add, remove, reorder ratios; open at login
- [ ] Dries uses it daily for a few days (Rectangle uninstalled); note friction
- [ ] Long-lead, start now: enrol in the Apple Developer Program (USD 99/yr, can take days). Needed for a signed, notarized public build (local self-signed cert covers dev for now).
- [ ] Long-lead, start now: final name + app icon (check the name is free on GitHub and the App Store)
- [ ] Long-lead, start now: keep a build diary (docs/DIARY.md) and screenshots for the case study

### M2: make it yours
- Multi-display: cycling off the edge moves to the next display
- Small on-screen HUD showing the ratio just applied

### M3: public release
- Developer ID signing + notarization, DMG, GitHub Releases
- Updates (Sparkle)
- README with demo GIF, MIT licence, make repo public

### M4: case study
- Living Lab entry on andriesbester.com (Project #8): problem, design decisions, demo video
