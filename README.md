<p align="center">
  <img src="docs/assets/app-icon.png" width="128" alt="NotchDock icon" />
</p>

<h1 align="center">NotchDock</h1>

<p align="center"><b>Your menu bar icons, rescued from the notch.</b></p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-13%2B-blue?logo=apple" alt="macOS 13+" />
  <img src="https://img.shields.io/badge/Swift-5.9-orange?logo=swift" alt="Swift 5.9" />
  <img src="https://img.shields.io/badge/UI-SwiftUI%20%2B%20AppKit-purple" alt="SwiftUI + AppKit" />
  <img src="https://img.shields.io/badge/license-MIT-green" alt="MIT license" />
</p>

<p align="center">
  <img src="docs/assets/hero.png" width="820" alt="NotchDock hero" />
</p>

On notch MacBooks, macOS silently hides menu bar icons that don't fit next to the notch — they're still running, you just can't reach them. NotchDock puts them back within reach: hover over the notch and a panel opens right below it with everything that got swallowed.

<p align="center">
  <img src="docs/assets/before-after.png" width="820" alt="Before and after NotchDock" />
</p>

## Features

- **🖱️ Hover to open** — move the cursor over the notch and the panel appears; move away and it's gone. On screens without a notch, hover the status icon instead.
- **🧲 One-click access** — every detected menu bar item shows in an icon grid with its real app icon; click to activate the original item.
- **📌 Pin & hide** — pin the items you always want, hide the ones you never use. Right-click any icon or use Customize mode.
- **↔️ Choosable bar position** — keep the NotchDock icon last in the menu bar (next to the clock) or first (left of other status items).
- **🎨 Choosable icon** — notch symbol, chevron, grid, or the app icon.
- **📐 Notch-aware** — reads the exact notch geometry per display and can filter to only the items actually hidden behind it.
- **🚀 Launch at login**, hover toggle, panel position, and more in the built-in preferences.

<p align="center">
  <img src="docs/assets/panel-demo.png" width="700" alt="NotchDock panel below the notch" />
</p>

## Install

### Download (recommended)

1. Grab the latest `NotchDock@vX.Y.Z.dmg` from [Releases](https://github.com/CHashtager/notch-dock/releases).
2. Open the DMG and **drag NotchDock.app into the Applications folder**. Don't launch it from inside the DMG or from Downloads — macOS would run it from a temporary sandbox path and Accessibility access can't be granted there.
3. Launch it from Applications. The build isn't notarized, so the first launch needs one extra step: right-click → **Open**, or if macOS blocks it, go to System Settings → Privacy & Security and click **Open Anyway**.
4. Grant **Accessibility** access when prompted (System Settings → Privacy & Security → Accessibility). NotchDock needs it to read the menu bar item list and forward your clicks — nothing else.

**Accessibility prompt not appearing?**

- Make sure the app is actually in `/Applications` and was moved there with Finder (see step 2) — the app itself will warn you inside the panel if it's running translocated.
- Add it manually: System Settings → Privacy & Security → Accessibility → **+** → select `/Applications/NotchDock.app`.
- As a last resort, clear the quarantine flag and relaunch: `xattr -cr /Applications/NotchDock.app`
- After updating to a new release, macOS treats the ad-hoc-signed binary as a new app — toggle NotchDock off and on again (or remove and re-add it) in the Accessibility list.
- If the prompt never appears and NotchDock is missing from the Accessibility list even though it's in `/Applications`, macOS is holding a stale permission record from a previous build. Clear it, then relaunch and request again:

  ```bash
  tccutil reset Accessibility dev.deviant.notchdock
  ```

### Build from source

Requires Xcode command line tools with Swift 5.9+:

```bash
git clone https://github.com/CHashtager/notch-dock.git
cd notch-dock
bash Scripts/package_app.sh release
open .build/NotchDock.app
```

## How it works

NotchDock never touches the real menu bar. It:

1. Adds a normal `NSStatusItem` like any other menu bar app.
2. Reads each screen's safe-area insets to compute the exact notch rectangle.
3. Scans the Accessibility tree (`AXExtrasMenuBar`) that every app already exposes, and flags items whose frames fall behind the notch.
4. Shows them in a floating panel on the screen — below the notch, not inside the bar — and activates the original item via `AXPress` when you click.

Public AppKit, ServiceManagement, and ApplicationServices APIs only. No private APIs, no injection, no reordering of other apps' items.

## Development

```bash
swift build                          # build
swift test                           # unit tests (requires full Xcode for XCTest)
bash Scripts/package_app.sh debug    # dev bundle with launcher window
```

## Support the project ❤️

If NotchDock saves your menu bar sanity, you can support development with crypto:

| Coin | Address |
|------|---------|
| **Bitcoin (BTC)** | `bc1q0cuxa8gfu08hxk7lj7asymfz9krjrr3gyvcnru` |
| **Ethereum (ETH)** | `0x2e5a773e14a5b8aef44a5d27a79c32c0901ee8ab` |
| **USDT (TRC-20)** | `TX58pJMbyo84nhiJpPcf9ds9Num8fqm4YM` |

## License

[MIT](LICENSE) © CHashtager - Deviant Dev
