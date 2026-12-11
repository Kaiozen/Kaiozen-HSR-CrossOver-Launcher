# Kaiozen HSR CrossOver Launcher

A small macOS helper for running **Honkai: Star Rail** in **CrossOver Preview** with **DirectX 11 through D3DMetal**.

I made this because getting the working setup together by hand is annoying. The app installs the Jadeite files it needs, creates the Star Rail shortcut, prepares the short launch fix, and can optionally set the game to 120 FPS.

It does **not** install CrossOver, HoYoPlay, or Star Rail for you.

## Download

For normal use, grab the latest macOS ZIP from the repository's **Releases** page. The source is also included here if you would rather build it yourself.

## What you need

- Apple Silicon Mac
- macOS 14 or newer
- CrossOver Preview
- A dedicated **Windows 11** bottle
- HoYoPlay + Honkai: Star Rail installed in that bottle

Recommended CrossOver settings for this launcher:

- **Graphics:** D3DMetal
- **High Resolution Mode:** On
- **DLSS:** Optional
- **DXMT:** Off
- **DXVK:** Off

CrossOver's own documentation says D3DMetal supports DirectX 11 and DirectX 12. This launcher specifically starts Star Rail with `-force-d3d11`.

## How to use it

1. Install HoYoPlay and Star Rail in a dedicated CrossOver Preview Windows 11 bottle.
2. Open **Kaiozen HSR CrossOver Launcher**.
3. Select the Star Rail bottle if more than one is found.
4. Press **Set Up Game**.
5. When you want to play, press **Prepare Launch**.
6. Wait for the green **Ready** message.
7. Click the normal **StarRail** tile inside CrossOver right away.

That's it.

### What Set Up Game handles

- Downloads the pinned **Jadeite v4.1.0** package automatically.
- Verifies the five Jadeite runtime files before using them.
- Keeps Jadeite in Kaiozen's Application Support folder.
- Creates the tested Star Rail shortcut using Jadeite.
- Starts Star Rail with:

```text
-- -disable-gpu-skinning -force-d3d11
```

- Sets this bottle to D3DMetal for the tested setup.
- Applies the small WebView-related launch cleanup used by this setup.
- Installs the helper used by **Prepare Launch**.
- Does **not** install a background Star Rail watcher and does not pause, resume, or kill the game process.
- Preserves anti cheat as long as its done correctly, hoyo approves this in the beta channels

## Prepare Launch

Star Rail needs a short launch-time network workaround with this setup.

Press **Prepare Launch** first. The helper turns on the HSR-only workaround for about 15 seconds and brings CrossOver to the front. When the app says **Ready**, click StarRail in CrossOver immediately.

The workaround cleans itself up after the launch window.

## Optional 120 FPS

The 120 FPS option is separate from the main launcher setup.

For the first time:

1. Open Star Rail normally.
2. Set the in-game frame rate to **30 FPS**.
3. Save the setting.
4. Fully close Star Rail and HoYoPlay.
5. Press **Refresh** in Kaiozen.
6. Press **Patch 120 FPS**.

If an update or settings change later knocks it back down, use **Reapply 120 FPS**.

The launcher changes only the FPS field and leaves the rest of your current graphics settings alone.

## Repairing after an update

If CrossOver, HoYoPlay, or Star Rail replaces the shortcut, press **Repair Launcher**. It checks Jadeite again and rebuilds the Star Rail shortcut.

If the game itself updates, the app may tell you to **Run Setup Again**.

## ⚠️ Account risk / ban warning

This is an **unofficial community tool**. It is not supported or approved by HoYoverse.

Using Jadeite, compatibility workarounds, or the optional 120 FPS change may carry account risk. **Just because something does not seem to be a priority for HoYoverse right now does not mean it is allowed, safe, or impossible to ban for later.** Enforcement and policies can change.

HoYoverse has publicly stated that certain unauthorized third-party tools are prohibited and that violations can result in penalties including account suspension or permanent bans. I cannot promise that this launcher is zero-risk.

Use it only if you understand and accept that risk.

Official reference: [Honkai: Star Rail Fair Gaming Declaration](https://www.hoyolab.com/article/17972156)

## Tested setup

This project is aimed at **CrossOver Preview on macOS**, using **DirectX 11 + D3DMetal**. It was runtime-tested with the CrossOver Preview build available during development in August 2026.

CrossOver Preview changes often. A future Preview build, Star Rail update, Jadeite update, or macOS update can break the setup. "Latest Preview" support always means the version that has actually been tested, not a promise that every future build will work automatically.

## Credits

This project would not exist without work already done by other people:

- **mkrsym1 / Jadeite** for Jadeite and the Star Rail compatibility work: https://codeberg.org/mkrsym1/jadeite
- **YAAGL and its contributors** for their open HSR-on-macOS work and launch-flow research: https://github.com/yaagl/yet-another-anime-game-launcher
- **kernel-dev / HonkaiStarRailFPSUnlock** and the wider HSR community for documenting the `GraphicsSettings_Model` FPS method used by 120 FPS tools: https://github.com/kernel-dev/HonkaiStarRailFPSUnlock
- **CodeWeavers** for CrossOver: https://www.codeweavers.com/preview

Honkai: Star Rail and HoYoPlay belong to **HoYoverse**. No game files are included in this repository.

See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for more detail.

## Build from source

Requires macOS 14+, Xcode Command Line Tools, and Swift 6.

```zsh
chmod +x Scripts/BUILD-MAC-APP.command
./Scripts/BUILD-MAC-APP.command
```

A successful build creates:

```text
dist/Kaiozen HSR CrossOver Launcher.app
dist/Kaiozen-HSR-CrossOver-Launcher-v0.1.9-macOS.zip
```

## License

The Kaiozen launcher code is MIT licensed. Third-party projects keep their own licenses.

## Disclaimer

Independent community project. Not affiliated with or endorsed by HoYoverse, miHoYo, CodeWeavers, YAAGL, Jadeite, or their authors/contributors.
