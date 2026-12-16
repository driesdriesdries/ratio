# Ratio

macOS menu bar window manager for uneven splits (Swift, SwiftUI MenuBarExtra, Accessibility API, Carbon hotkeys). Plan and milestones: docs/PLAN.md.

- Build + install: `scripts/install.sh` (xcodegen, then xcodebuild Release into build/, copies to ~/Applications/Ratio.app).
- Signing: install.sh re-signs with the self-signed "Ratio Local Signing" cert in the login keychain (made 2026-12-16), so the Accessibility grant survives rebuilds. Ad-hoc signing ties the grant to one build's cdhash and breaks it every rebuild. Replace with Developer ID at M3. If windows stop moving: `tccutil reset Accessibility com.andriesbester.ratio`, relaunch, grant again.
- Ratio replaced Rectangle (2026-12-16) and owns ⌃⌥←/→ (left 40%, right 60%), ⌃⌥Space (split), ⌃⌥↩ (fill screen) and ⌃⌥⇧↑/↓ (next/previous display, displays ordered left to right). Shortcuts are user-editable and stored in UserDefaults "shortcuts".
- Coordinates: AX is top-left origin on the primary screen; NSScreen is bottom-left. Convert in WindowMover.visibleArea.
- Portfolio project: will become a public repo. Keep commits and comments presentable.
