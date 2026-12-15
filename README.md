# Notch Drawer

Click your Mac’s notch to open a compact drawer of menu bar apps. Click an icon to use its menu, right-click for its secondary action, or tuck rarely used apps into **Hidden**.

## Install

**Install with Homebrew (recommended)** on macOS 14 or later, with Apple silicon or Intel. You’ll need [Homebrew](https://brew.sh/) and current Xcode Command Line Tools. If you already have Notch Drawer, [check the switching instructions](#switching-to-the-cask) first.

```sh
brew install --cask nguyeehub/tap/notch-drawer
```

The [Homebrew cask](https://github.com/nguyeehub/homebrew-tap/blob/main/Casks/notch-drawer.rb) verifies the release archive’s SHA-256 checksum, compiles the app locally and puts **Notch Drawer** in **Applications**. The first build can take a few minutes.

**Open Notch Drawer from Applications or Spotlight.** You can close Terminal after installation. Click the notch or the smiling menu bar button to open the drawer while the app is running.

**Enable Accessibility** in **System Settings → Privacy & Security → Accessibility** so Notch Drawer can open other apps’ menus. Reopen the drawer and click **Refresh**.

### Updates

Starting with **v0.1.4**, Notch Drawer checks GitHub for stable releases once a day. When an update is available, a blue download arrow appears next to the keyboard button in the drawer. Click it to review the update.

- **Homebrew users** can choose **Update & Relaunch**. Homebrew refreshes its package lists and builds the new version locally. Leave the app running until it reopens. macOS may ask you to grant Accessibility again.
- **Manual installs** show **View Release**. Download the new DMG, quit Notch Drawer and replace the app in Applications.
- Right-click **Refresh** or the smiling menu bar button to **Check for Updates…** or turn off **Automatically Check for Updates**. Background checks never install anything on their own.

**Coming from v0.1.3 or earlier?** Quit the app, run `brew update && brew upgrade --cask notch-drawer` once and reopen it from Applications. For the original Terminal formula, use `--formula` instead of `--cask` and relaunch with `notch-drawer`. If you installed manually, use the [disk image](#download-the-disk-image).

To remove a cask installation, quit and run `brew uninstall --cask notch-drawer`.

### Open at Login

Open Notch Drawer once from **Applications** after installing or updating. It turns on **Open at Login** by default and starts quietly the next time you sign in. Click the notch or the smiling menu bar button when you need the drawer.

Right-click **Refresh** or the smiling menu bar button and choose **Open at Login** to turn it off or back on. If you turn it off, Notch Drawer remembers your choice. Quitting alone stops the app for the current session. You can also manage it in **System Settings → General → Login Items**.

### Switching to the cask

Quit Notch Drawer before switching. Your saved drawer order and hidden items use the same preferences.

- **Original Homebrew install** (without `--cask`). Run `brew uninstall --formula notch-drawer`, then run the cask install command above.
- **DMG or manual install.** Move the old app out of Applications for safekeeping, then run the cask install command. Homebrew won’t replace an existing manual copy.

[Other installation options](#other-installation-options) · [Release notes](https://github.com/nguyeehub/notch-drawer/releases/latest)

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

After you connect or disconnect a monitor or wake your Mac, Notch Drawer rechecks the launcher position. If the smiling button lands on the hidden side, the app tries to move it back automatically. If you’re arranging icons yourself, click **Done** when you’re finished.

**Can’t find the button?** Open Notch Drawer from Applications, right-click **Refresh** and choose **Arrange Menu Bar…**. Hold **⌘ Command**, drag the smiling button to the right of the divider and click **Done**.

## Other installation options

### Download the disk image

1. [Download the universal DMG](https://github.com/nguyeehub/notch-drawer/releases/download/v0.1.5/Notch-Drawer-0.1.5-universal.dmg) and double-click it.
2. Drag **Notch Drawer** onto **Applications**, then eject the disk image.
3. Open **Notch Drawer** from Applications.
4. Choose **Allow Accessibility**, enable **Notch Drawer** in **System Settings → Privacy & Security → Accessibility**, then reopen the drawer and click **Refresh**.

**First launch.** The v0.1.5 download is ad hoc signed and hasn’t been notarized by Apple. If macOS says it can’t verify the developer and you trust the download, go to **System Settings → Privacy & Security → Open Anyway** after trying to launch it. See [Apple’s guidance](https://support.apple.com/en-us/102445).

**Managed Macs.** Your organisation can [restrict which apps can run](https://support.apple.com/guide/deployment/dep61dc030/web). If **Open Anyway** is unavailable or the app still won’t open, ask IT whether they can approve Notch Drawer or require a notarized build. Accessibility access only applies after the app launches.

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
| **Right-click Refresh** | Check for updates, manage automatic checks, toggle **Open at Login** or choose **Arrange Menu Bar…** to change the divider position. |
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

**Privacy.** Menu discovery and interaction run locally. Update checks request the latest public release from GitHub over HTTPS. Your app list and settings stay on your Mac. You can disable automatic checks at any time. It monitors mouse clicks to open and dismiss the drawer and checks window IDs and bounds to detect menu dismissal. It doesn’t capture the screen, send analytics or need Screen Recording permission.

## Troubleshooting

- **Homebrew says the Command Line Tools are too outdated.** Check **System Settings → General → Software Update** for a Command Line Tools update, then retry the install. For a first installation, run `xcode-select --install`.
- **A work Mac blocks the app.** Building locally doesn’t override your organisation’s policies. Ask IT whether they can approve Notch Drawer.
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
