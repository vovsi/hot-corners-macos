<p align="center">
  <img src="Resources/AppIcon.png" width="160" alt="Xangle icon">
</p>

<h1 align="center">Xangle</h1>

<p align="center">
  Push the cursor into a screen corner — launch any app.
</p>

---

Xangle is a tiny macOS menu bar utility. Each of the four screen corners can
hold an app of your choice: push the cursor into the corner, a small card with
the app's icon slides out, click it and the app launches or comes to the front.
Think of macOS hot corners, but for any app you pick, not just Mission Control
or the Desktop.

- Lives in the menu bar, no Dock icon.
- Card themes: Light, Dark and Glass (a Liquid Glass bubble, macOS 26+).
- Adjustable card size and bubble position.
- Optional rounded bottom screen corners, to match the top ones.
- Launch at login.
- Built-in updates from GitHub Releases.
- No special permissions — it only reads the mouse position.

## Requirements

macOS 13 or newer. The Glass theme needs macOS 26 (Tahoe).

## Install

1. Download `Xangle.zip` from the
   [latest release](https://github.com/vovsi/hot-corners-macos/releases/latest)
   and unzip it.
2. Move **Xangle.app** to `/Applications` and open it.
3. The app isn't signed with an Apple Developer ID, so macOS may block the
   first launch. **Right-click (Control-click)** the app → **Open** → **Open**.
   You only need to do this once.
4. A small square icon appears in the menu bar — Xangle is running.

## Usage

1. Menu bar icon → **Settings…**
2. For each corner (Top Left, Top Right, Bottom Left, Bottom Right) click
   **Choose…** and pick an app. **Clear** removes it.
3. Push the cursor into that corner and click the card that slides out.
4. Optional: pick a card theme, size and bubble position, round the bottom
   screen corners, or turn on **Launch Xangle at login**.

After a launch the corner stays quiet until the cursor leaves it, so the card
doesn't pop up again right away.

## Updates

Menu bar icon → **Check for Updates…** compares your build with the latest
GitHub release and, if there's a newer one, downloads it, swaps the app in
place and relaunches it.

## Uninstall

1. Turn off **Launch Xangle at login** in Settings (or skip this — macOS
   drops the login item once the app is deleted).
2. Menu bar icon → **Quit Xangle**.
3. Delete `/Applications/Xangle.app`.

## Building from source

Requires Xcode Command Line Tools (`xcode-select --install`); building the
Glass theme needs the macOS 26 SDK.

```bash
swift run      # build and run in place
./build.sh     # release build -> dist/Xangle.app (ad-hoc signed) and dist/Xangle.zip
```

The icon is drawn by `Resources/make_icon.py`
(`python3 Resources/make_icon.py`, needs Pillow), which writes
`Resources/AppIcon.png` and `Resources/AppIcon.icns`.
