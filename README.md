# Notch Drawer

Click your Mac’s notch to open a compact drawer of menu bar apps. Click an icon to use its menu, right-click for its secondary action, or tuck rarely used apps into **Hidden**.

**[Download Notch Drawer for Mac](https://github.com/nguyeehub/notch-drawer/releases/download/v0.1.2/Notch-Drawer-0.1.2-universal.dmg)** · macOS 14+ · Apple silicon and Intel · [Release notes](https://github.com/nguyeehub/notch-drawer/releases/latest)

## The problem

My menu bar filled up so quickly that some app icons disappeared behind the notch. Here’s what it looked like before Notch Drawer.

![Before Notch Drawer, app icons crowd the menu bar alongside the input language, battery, Wi-Fi and clock](docs/menu-bar-before.png)

## With Notch Drawer

Choose which icons stay in the menu bar and open the rest from the notch.

![Launching Notch Drawer clears app icons from the menu bar and opens the drawer below the notch, then Hidden expands](docs/open-drawer.gif)

## External monitors and clamshell mode

**With your MacBook lid closed, click the smiling drawer in the external monitor’s menu bar.** The drawer opens under the button. Click again to close it. Right-click the button to arrange the menu bar, switch keyboard input or quit.

![The smiling Notch Drawer button enlarged and at menu bar size on light and dark backgrounds](docs/menu-bar-button.png)

The button appears automatically when your main display has no notch. If you open the lid and keep the external monitor as your main display, both the button and the MacBook notch work. Make the notched display primary again and the button disappears.

**Can’t find the button?** Open Notch Drawer from Applications, right-click **Refresh** and choose **Arrange Menu Bar…**. Hold **⌘ Command**, drag the smiling button to the right of the divider and click **Done**.

## Install

1. Download the **.dmg** above and double-click it.
2. Drag **Notch Drawer** onto **Applications**, then eject the disk image.
3. Open **Notch Drawer** from Applications.
4. Choose **Allow Accessibility**, enable **Notch Drawer** in **System Settings → Privacy & Security → Accessibility**, then reopen the drawer and click **Refresh**.

**First launch.** This build is ad hoc signed and hasn’t been notarized by Apple. If macOS says it can’t verify the developer and you trust the download, go to **System Settings → Privacy & Security → Open Anyway** after trying to launch it. See [Apple’s guidance](https://support.apple.com/en-us/102445).

To update, quit with the power button, download the new disk image and replace the app in Applications.

<details>
<summary>Build from source instead</summary>

You’ll need recent Xcode Command Line Tools. If you don’t have them yet, run `xcode-select --install` and finish the installer first.

```sh
git clone https://github.com/nguyeehub/notch-drawer.git
cd notch-drawer
./build.sh test
open "build/Notch Drawer.app"
```

The build uses Swift, AppKit and SwiftUI with no third-party packages. You can run the app from the build folder. If you prefer Applications, move it there before granting access.

Run `./build.sh universal` to build both architectures. Grant Accessibility access as described above.

</details>

## Choose what stays in the menu bar

1. On first launch, find the vertical divider **│** in the macOS menu bar. To bring it back later, **right-click Refresh** in the drawer and choose **Arrange Menu Bar…**.
2. Hold **⌘ Command** and drag icons in the macOS menu bar. Everything **left** of the divider hides. Everything **right** stays visible, space permitting. You can move the divider itself, too.
3. Click the notch or the smiling menu bar button to reopen the drawer if it closed, then click **Done**.

![Right-clicking Refresh, choosing Arrange Menu Bar, moving an icon to the right of the divider and clicking Done](docs/arrange-menu-bar-with-notch.gif)

**Keep system controls you use on the right.** The divider hides Apple controls too, and they don’t appear in the app grid. The keyboard button lets you switch input languages even if the original Input menu is hidden. Keep the smiling button on the right whenever it appears.

## Clicks and shortcuts

| Action | What happens |
| --- | --- |
| Click the notch or smiling menu bar button | Open or close the drawer. |
| Click an app | Ask the app to open its usual menu or perform its primary action. |
| Right-click or Control-click an app | Request its secondary menu. Some apps give both buttons the same action. |
| Option-click an app | Temporarily reveal the menu bar icons for apps that need a visible icon to open correctly. |
| Hover over an icon | See the app name and any extra description it provides. |
| Click the keyboard | Choose one of your enabled keyboard inputs. |
| Click Refresh | Scan again for running apps and menu bar items. |
| **Right-click Refresh** | Choose **Arrange Menu Bar…** to change the divider position. |
| Press Escape or click outside | Close the drawer. |
| Click the power button after Refresh | Quit Notch Drawer and release the menu bar space it occupied. |

## Organise the drawer

The **divider** controls what appears in the macOS menu bar. **Hidden** controls what appears in the drawer. You can keep an app in the menu bar and tuck its duplicate into Hidden.

- **Reorder** by holding an icon for about a third of a second, then dragging it to either side of another icon.
- **Hide** by dragging an icon down onto **Hidden**.
- **Restore** by clicking **Hidden** and dragging the icon back into the main row.

Your order and hidden choices are saved locally. Hidden closes when you reopen the drawer.

## How it works

Notch Drawer expands an empty menu bar item to push icons on its left out of view. Quitting removes that spacer. Your own Command-drag changes stay in place, and normal macOS overflow still applies.

Accessibility lets the drawer find menu bar items and ask their apps to perform actions. The app looks for menu bar artwork inside each installed app and falls back to its regular icon. It doesn’t mirror live badges or menu text.

On notched screens, the drawer uses the space behind the notch to give hidden menus an onscreen position. It asks movable popups to centre under the notch. Each app controls its own menu, so placement and right-click support vary. On other screens, the icons can briefly reappear while you use a menu.

**Privacy.** Notch Drawer runs locally. It monitors mouse clicks to open and dismiss the drawer and checks window IDs and bounds to detect menu dismissal. It doesn’t capture the screen, send analytics or need Screen Recording permission.

## Troubleshooting

- **An app is missing.** Check Hidden, confirm the app’s menu bar option is enabled and click Refresh. Apps that don’t expose a menu bar item through Accessibility may be unavailable.
- **A menu doesn’t open.** Try Option-click. If necessary, use Arrange Menu Bar and move that icon to the right. Avoid running two menu bar managers that hide icons at the same time.
- **A system icon disappeared.** Right-click Refresh, choose Arrange Menu Bar and Command-drag the control to the right of the divider.
- **Access stopped working after an update.** The default build uses an ad hoc signature. Remove the previous Accessibility entry and add the rebuilt app. If you have a signing identity, you can set `SIGN_IDENTITY` before building.

## Update and test a source checkout

Quit with the power button, then run these commands in the checkout.

```sh
git pull --ff-only
./build.sh test
open "build/Notch Drawer.app"
```

If you moved the app into Applications, replace that copy with the new build before opening it.

The test command verifies signing, layout, menu placement, timing, icon fallback and saved ordering. Run `./build.sh interaction` in a desktop session to exercise dragging, hiding, restoring and resizing with sample icons and isolated preferences.
