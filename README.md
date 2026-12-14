# NotchShelf

A lightweight local menu bar drawer for macOS 14 and later. Built in Swift with AppKit and SwiftUI, tested on macOS 26. No package dependencies, analytics, network access or screen capture.

## Build and use

Install Xcode Command Line Tools. From a checkout run

```sh
./build.sh test
open build/NotchShelf.app
```

Enable NotchShelf under **System Settings → Privacy & Security → Accessibility**. This powerful permission allows the app to find menu bar extras and request actions from their owners. The app monitors mouse clicks for notch activation and dismissal. You can revoke access in the same settings pane.

## One-time setup

1. Locate the thin divider beside NotchShelf in your menu bar.
2. Hold Command and drag any icons or the divider itself. Everything left of the divider hides, including macOS controls. Keep NotchShelf to the right so its menu stays available.
3. Open the notch or click NotchShelf, then choose **Done**. The divider works independently of Accessibility. Hidden macOS controls stay out of the drawer. To use them again, reopen Arrange Menu Bar and move them right.
4. Right-click the NotchShelf menu bar icon and choose **Arrange Menu Bar** to change the split later.

NotchShelf expands an empty status item to push the icons on its left offscreen. Quitting removes it, restoring the available menu bar space. Command-drag changes you make during setup remain part of your normal macOS order. Original overflow and other menu bar managers can still hide items. Avoid running two collapsing dividers at the same time.

## Compact shelf

The panel fits up to ten icons per row and expands only for additional rows and the open Hidden section. After four rows in a section, scroll for more. The panel clips its glass surface to a rounded outline and disables the rectangular window shadow.

NotchShelf reads static menu bar templates from installed app resources when available. When a template is unavailable, the shelf and drag preview use the app’s own full-colour icon. App names appear on hover and are available to VoiceOver. Live menu text, badges and status changes are not mirrored. No Screen Recording permission is required.

## Everyday controls

- Click the notch or NotchShelf icon to open the drawer. Escape or an outside click closes it.
- Click the **keyboard** button in the drawer or right-click the NotchShelf icon and choose **Keyboard Input** to switch between enabled keyboard languages. This works even when the original Input menu is hidden and does not require Accessibility.
- Click, right-click or Control-click an app for its own action. Apps that omit Accessibility support may be missing or ignore offscreen clicks. The drawer shows app icons, excluding Apple system items.
- On a notched display, normal clicks move the hidden section into notch overflow while the menu opens. NotchShelf asks movable popups to centre under the notch. Apps that control their own placement may open to either side. Available space, menu bar layout and display scaling can affect overflow.
- Option-click a tile to temporarily reveal the icons if an app requires a visible menu bar anchor. This fallback is also used on displays without a notch. NotchShelf compares window IDs and bounds to detect dismissal. If no new panel appears it resets after 2.5 seconds. A two-minute limit applies to persistent windows. Opening the drawer also resets the divider.
- Hold an icon for 0.3 seconds and drag to either side of another icon to reorder. Drag onto **Hidden** to hide it. Click **Hidden** and drag it back into the main section to restore it. Hidden closes when you reopen the drawer.
- Order and hidden membership are stored locally by bundle identifier and item index. Multiple items from one app depend on that app exposing them in a consistent order.
- Right-click the menu bar icon and choose **Quit NotchShelf** to restore menu bar space. Quit is only in that menu.

## Update and verify

Quit before rebuilding. Then run `git pull --ff-only`, `./build.sh test` and `open build/NotchShelf.app`. The default signature is ad hoc. If macOS loses Accessibility access, remove the previous entry and add the rebuilt app. You can set SIGN_IDENTITY to an installed signing identity for consistent local signing.

The test command checks signing, layout, ordering, storage, native filtering, menu timing and compact sizing. Run `./build.sh interaction` in a desktop session for a sample drawer test using isolated preferences. Confirm on a real menu bar that setup collapses everything left of the divider, both clicks open the expected menus, the order survives relaunch, and quitting releases all occupied space.
