---
id: steam-builds
title: Steam builds
summary: For contributors. Make a build of the game with Steam in it, and test hosting and joining over Steam. The builds on GitHub have no Steam. A Steam build reaches players only through Steam.
parent: download
kind: guide
aliases: [Steam builds, Steam build]
tags: [system/download/steam-builds]
---
# Steam builds

The builds on GitHub have no Steam in them. They play online by address. A Steam build has Steam in it, so it can host and join over Steam. Make one to test online play over Steam.

Valve has rules for games that use Steamworks, and for open-source games: see Valve's page [Distributing Open Source Applications on Steam](https://partner.steamgames.com/doc/sdk/uploading/distributing_opensource). So in this project, a build with Steam reaches players only through Steam, and the builds that anyone can download have none.

## Make a Steam build

You need Godot 4.8 and its export templates, as for `npm run build`. Then run `npm run build:steam`. It does this:

1. It downloads [GodotSteam](https://godotsteam.com/) 4.24 from Codeberg into `game/addons/godotsteam/`, and checks the download. Git ignores this folder. GodotSteam brings Steam's own library, `libsteam_api`, from Valve's Steamworks SDK.
2. It exports the game for Linux, Windows, and macOS, with GodotSteam.
3. It puts each build in its own folder: `build/steam/linux/`, `build/steam/windows/`, and `build/steam/macos/`. Each folder has the game, GodotSteam's library, Steam's library, and the licences, GodotSteam's too.

The Steam builds are not zipped, so that no one takes one for a download. `npm run build` still makes the builds for GitHub, with no Steam, even when GodotSteam is in `game/addons/godotsteam/`.

## Before you play

- Steam must run on the computer, with a Steam account signed in.
- The game does not have its own app ID yet. Until it does, it runs as Valve's test app, 480, which Steam calls "Spacewar". So Steam shows you as playing Spacewar.
- The game starts Steam only when a player hosts online or looks for friends' games. Play on one computer never needs Steam.

## Test hosting and joining

You need two computers, each with its own Steam account. The two accounts must be Steam friends, because the host's Steam lobby is for its friends only. Both computers must run Steam builds of the same commit: a host refuses a game of another build.

Each tester makes their own Steam build from the source. Copy a build only between your own computers.

1. On each computer, start Steam, and sign in with that computer's account.
2. On the first computer, start the game, and choose **Host** on the **Host online** card. The card says "Hosting on Steam" when Steam has made the lobby.
3. On the second computer, start the game, and choose **Find friends' games** on the **Join online** card. The card then shows a game that a Steam friend hosts. Pick the host's game with left and right, and choose **Join**. When no friend hosts a game, the card says so, and **Look again** asks Steam again.
4. Both screens show every player's card. Every player chooses **Ready**, and then the host chooses **Start**.

While the game is Spacewar to Steam, the list can also show a friend who plays Valve's own Spacewar. That is not this game, so a join of it fails, and the card says why.

The command line can also host and join over Steam. It skips the start screen. Put the words after `--`, as in `./finite-space.x86_64 -- host steam`:

- `host steam` hosts. The host's screen shows `join=steam:NUMBER`, the number of its lobby.
- `join=steam:NUMBER`, with that number, joins it.

## Share Steam builds only through Steam

- Do not hand out a Steam build outside Steam: not as a download, not in a GitHub release, and not in a chat.
- CI never publishes one, not even as an artifact of a run. On a pull request that changes how the game is built, the release workflow exports the Steam builds to check them, and then deletes them.
- `npm run deck` copies the Steam build for Linux to your own Steam Deck: see [Download](./download.md "download"). That copy is for your own Deck only.

The game will reach players on Steam once it has its own app ID. Uploading to Steam is not set up yet.

<details>
<summary>How it works</summary>

`scripts/export.sh` makes both kinds of build. The presets "Linux", "Windows", and "macOS" in `game/export_presets.cfg` leave out `addons/godotsteam/`. Godot copies an extension's libraries only when an export takes its `.gdextension` file, so these builds get none of GodotSteam's files and none of its libraries. The presets "Linux Steam", "Windows Steam", and "macOS Steam" take GodotSteam. For them, Godot copies GodotSteam's library and Steam's next to the game, or into the app's `Contents/Frameworks/` on macOS.

After the builds for GitHub, the script checks that no file in them is named for Steam, and that the game's program and pack never name GodotSteam or Steam's library. After the Steam builds, it checks that each one has both libraries. Either check stops the script when it fails.

The game finds out as it runs whether it has Steam. Without Steam, Host online hosts on this computer's address, and Join online takes a typed address.

</details>
