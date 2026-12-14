# NotchShelf

A local macOS utility for opening menu bar extras from a single glass drawer. Built with Swift, AppKit and SwiftUI. No package dependencies, analytics, network calls, screen captures or background polling.

## Build and run

Use macOS 14 or newer with recent Xcode Command Line Tools (tested compiler 6.1.2). From the repository directory run

```sh
./build.sh test
open build/NotchShelf.app
```

Choose **Allow Accessibility** and enable NotchShelf in System Settings → Privacy & Security → Accessibility. This is a powerful system permission. The app uses it to enumerate menu extras and request actions from their owners. It listens for mouse clicks to toggle or dismiss the panel. Revoke access in the same settings pane.

Click the camera housing region to toggle the drawer. A display without a notch gets a menu bar button. Reopening the app also shows the drawer. To try the button on a notched Mac, quit using the power button and run

```sh
open build/NotchShelf.app --args --icon
```

Every open refreshes the list. A dot marks items estimated to be offscreen. Hover for details. Click for the primary action, right-click or Control-click for the menu action. Escape and clicking elsewhere dismiss the drawer.

## Updating

Quit first, then run `git pull --ff-only`, `./build.sh test` and `open build/NotchShelf.app`. The default signature is ad hoc. macOS may require removing and re-adding the app in Accessibility after a rebuild. To use your own signing identity, set the SIGN_IDENTITY environment variable before building. Build products are ignored by Git.

## Compatibility and testing

The app queries AXExtrasMenuBar and uses app icons or system symbols as proxies. It cannot list items an app removes entirely or omits from Accessibility. Visibility is estimated using screen geometry and status window metadata. The app does not move icons. Some apps may ignore offscreen clicks or expose the same action for both buttons. Native menus control their own placement. A sent event alone cannot confirm that a menu opened.

Run `./build.sh test` for geometry checks and signature verification. For a live pass, check each item below with both buttons, including while the item is hidden. Compare with the actual menu bar icon. Confirm the native UI stays open, can be navigated, and dismisses without moving icons or changing settings.

| Target | Primary click | Secondary click |
| --- | --- | --- |
| CleanShot X | Check capture menu | Compare contextual menu |
| Maccy | Check clipboard picker without pasting | Compare contextual menu |
| Granola | Compare app panel or menu | Compare contextual menu |

Also check repeated notch toggles, Escape, outside click, icon mode, a non-notched display, Reduce Motion, and the permission-denied state. Confirm a fresh checkout builds without dependency downloads.
