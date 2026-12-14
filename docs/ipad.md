---
id: ipad
title: Play on your own iPad
summary: Build the game for your own iPad, and play it with a controller. This needs a Mac with Xcode and an Apple ID. It is not a way to share the game.
parent: download
kind: guide
aliases: [Play on your own iPad]
tags: [system/download/ipad]
---
# Play on your own iPad

You can put the game on your own iPad from a Mac, and play it with a Bluetooth controller such as a DualSense. The game has no touch controls yet.

This is only for your own devices. An iPad can not install an app from a download link, so other people need TestFlight or the App Store.

## Once, on the Mac

1. Open **Xcode**, and accept the licence.
2. In **Xcode › Settings › Components**, install the **iOS** platform.
3. In **Xcode › Settings › Accounts**, sign in with your Apple ID. Xcode makes a free "personal team" for it.

## Once, on the iPad

1. Connect the iPad to the Mac with a cable, and choose **Trust** on the iPad.
2. Turn on **Developer Mode**: **Settings › Privacy & Security › Developer Mode**. The iPad restarts.
3. Pair the controller: **Settings › Bluetooth**.

## Each time

1. On the Mac, run `npm run ipad`. It makes an Xcode project in `build/ios/` and opens it in Xcode.
2. In Xcode, pick your iPad at the top of the window, and press **Run**.
3. The first time, the iPad refuses to open the app. Go to **Settings › General › VPN & Device Management**, and trust your Apple ID.

With a free Apple ID, the app stops opening after 7 days. Run it from Xcode again to renew it. A paid Apple Developer account makes it last a year.

<details>
<summary>How it works</summary>

`scripts/export-ipad.sh` exports the Godot project as an Xcode project, with the "iPad" preset in `game/export_presets.cfg`. Apple needs your Team ID to sign the app. The script reads it from Xcode's settings, or from `APPLE_TEAM_ID`. It puts the ID in the export settings only while it exports, then takes it out, so that the ID stays out of the repository.

On iPad, Godot uses its Mobile renderer, which is lighter than the desktop renderer. The bend and fade shaders use only features that both renderers have.

</details>
