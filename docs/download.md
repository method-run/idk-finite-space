---
id: download
title: Download
summary: Download the newest build of the game for Linux and Steam Deck, Windows, or macOS. The game is in early development.
parent: finite-space
kind: guide
order: 0
tags: [system/download]
---
# Download

The game is in early development. Each build is a test build, so expect changes and problems.

| System | Download |
|---|---|
| Linux and Steam Deck | [finite-space-linux.zip](https://github.com/method-run/idk-finite-space/releases/latest/download/finite-space-linux.zip) |
| Windows | [finite-space-windows.zip](https://github.com/method-run/idk-finite-space/releases/latest/download/finite-space-windows.zip) |
| macOS | [finite-space-macos.zip](https://github.com/method-run/idk-finite-space/releases/latest/download/finite-space-macos.zip) |

There is no iPad download, but you can [build the game for your own iPad](./ipad.md "ipad") on a Mac.

These links always get the newest release. Older builds and the notes for each release are on the [releases page](https://github.com/method-run/idk-finite-space/releases).

These builds have no Steam in them, so they play online by address: see [Play online](#play-online).

## Start the game

**Linux:** unzip the file, then run `finite-space.x86_64`.

**Steam Deck:**

1. In Desktop Mode, download the Linux file and unzip it, for example to `~/Games/finite-space/`.
2. In Steam, choose **Games**, then **Add a Non-Steam Game to My Library**. Choose **Browse**, and pick `finite-space.x86_64`.
3. Go back to Game Mode. The game is in your library, and it works with the Deck's controls.

**Windows:** unzip the file, then run `finite-space.exe`. Windows can warn that the program is from an unknown publisher, because the build is not signed. Choose **More info**, then **Run anyway**.

**macOS:** unzip the file, and move **Finite Space** to Applications. The app is not notarized by Apple, so the first time, macOS refuses to open it. Open **System Settings**, then **Privacy & Security**, and choose **Open Anyway** next to the message about Finite Space.

## Play online

One player hosts, and the others join the host at its address. Every player needs the same release.

1. On the start screen, the host chooses **Host** on the **Host online** card. The card then shows the host's addresses on its network.
2. Each other player chooses **Type an address** on the **Join online** card, types the host's address, and presses Enter.
3. Every player chooses **Ready**, and then the host chooses **Start**.

For friends on the internet, Host also asks the host's router to open the game's port, UDP 41960. The card then says what the router did:

- **Friends on the internet join at:** the other players type the address under it.
- **The router kept the port shut**, or **Could not check the router:** open the port by hand. In the router's settings, forward UDP port 41960 to the host's computer. The other players then type the router's address on the internet, which the router's settings show.
- **Friends on the internet can not join:** an internet provider or a second router shares the host's address, so no one on the internet can reach it. Another player can host instead.

Players on the same network can join in every case.

<details>
<summary>Make a Steam build, for developers</summary>

A Steam build has Steam in it, so it can host and join over Steam. It is for tests over Steam, and it reaches players only through Steam. See [Steam builds](./steam-builds.md "steam-builds").

</details>

<details>
<summary>Copy test builds to your own Steam Deck</summary>

For developers: one command on your computer makes the Steam build for Linux and copies it to your Deck over Wi-Fi. It is for your own Deck only: see [Steam builds](./steam-builds.md "steam-builds").

Once, on the Deck, in Desktop Mode, in **Konsole**:

1. Run `passwd`, and give the `deck` user a password.
2. Run `sudo systemctl enable --now sshd` to turn on SSH.
3. Run `ip -4 addr show wlan0`. The Deck's address is the number after `inet`.

Once, on your computer:

1. Run `ssh-copy-id deck@<address>`, so that copies need no password.
2. Put the address in a file named `.deck-address` in the repository root. Git ignores it.

Each time: run `npm run deck`. It makes the Steam build for Linux and copies it to `~/Games/finite-space` on the Deck. Add `finite-space.x86_64` there to Steam once, as in the steps above. After that, the same shortcut runs each new copy.

The Deck must be awake and on the same network. To turn SSH off, run `sudo systemctl disable --now sshd` on the Deck.

</details>

<details>
<summary>How a release is made</summary>

A pull request that raises `config/version` in `game/project.godot` makes a release when it lands on `main`. The workflow in `.github/workflows/release.yml` runs the tests, builds the game for the three systems with no Steam, tags the commit, and makes a GitHub release with the three builds. To build the game on your own computer, install Godot's export templates, then run `npm run build`. The builds are in `build/`.

</details>

<details>
<summary>Why the builds are not signed</summary>

Signing a Windows build needs a code signing certificate. Notarizing a macOS build needs an Apple Developer account. Both cost money every year, so the test builds do without them. The macOS build has a free "ad hoc" signature, which Apple Silicon Macs need to run it at all.

</details>
