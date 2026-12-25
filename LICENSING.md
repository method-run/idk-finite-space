---
id: licensing
title: Licensing
summary: The code is free under the GNU AGPL 3.0 or later. The art, sound, levels, and docs are free under CC BY-SA 4.0. Both require credit, and both require that changed versions are shared on the same terms.
parent: finite-space
kind: reference
status: done
order: 4
tags: [system/licensing]
---
# Licensing

Finite Space is free and open source. You can play it, study it, change it, and share it, on two conditions:

- **Give credit.** Keep the copyright notices, and say that your work is based on Finite Space.
- **Share alike.** If you share a changed version, share it on the same terms, with its source.

Copyright (C) 2026 Pixelbandito and the Finite Space contributors.

## Which licence covers what

| Part | Licence | Full text |
|---|---|---|
| Code: scripts, shaders, tests, and project settings | GNU Affero General Public License 3.0 or any later version (AGPL-3.0-or-later), with the extra permission below | [LICENSE](./LICENSE) |
| Art, sound, music, levels, and docs, including these pages | Creative Commons Attribution-ShareAlike 4.0 International (CC BY-SA 4.0) | [LICENSE-ASSETS.txt](./LICENSE-ASSETS.txt) |

A file that says otherwise in its own header follows its header.

## Extra permission for platform libraries

This is an additional permission under section 7 of the GNU AGPL version 3.

> If you modify this Program, or any covered work, by linking or combining it with a platform library (or a modified version of that library), containing parts covered by the terms of that library's own license, the licensors of this Program grant you additional permission to convey the resulting work.
>
> A "platform library" is a library or software development kit that a game store or a game console provides, so that games can run on that platform or use its services. Examples are the Steamworks SDK and the SDKs of console makers.
>
> This permission does not change the license of the platform library, and it does not remove any duty to provide the Corresponding Source of the covered work itself.

<details>
<summary>Why these licences</summary>

**AGPL, not GPL.** The GPL asks for the source only when someone shares the game itself. A person who runs a changed multiplayer server online does not share the game, so under the GPL they could keep their changes. The AGPL treats play over a network as sharing, so they must offer the source too.

**CC BY-SA for everything that is not code.** Creative Commons licences suit art, sound, and text, but Creative Commons says not to use them for code. CC BY-SA 4.0 is one-way compatible with GPL 3.0, so its assets can go into a build of the game.

**The extra permission.** Steam features such as achievements and friends need the Steamworks SDK, which is closed. Without this permission, a build that links the game with that SDK is a grey area under the AGPL. The permission makes such a build allowed. It does not make the game's own code closed.

**What the owner keeps.** These licences bind other people. The copyright holder can still sell the game, and can offer it on other terms, for example for a console port, where the console maker forbids sharing the source. This works only for code that the copyright holder owns. Before the project accepts outside contributions, it needs a decision about a contributor agreement.

</details>

## Others' work in Finite Space

- **Godot Engine** is under the MIT licence. A build of the game includes the engine, so it must include Godot's copyright and licence notice. See [Godot's licence page](https://godotengine.org/license/). Every build has `licenses/godot-license.txt` and `licenses/godot-third-party.txt`, for Godot and the libraries inside it. The game also shows them under **Credits and licences** on its first screen.
- **GodotSteam** is under the MIT licence. The Steam builds use it to play over Steam, so each one has `licenses/godotsteam-license.txt`. It brings the Steamworks SDK's library, which is closed, under Valve's own licence: the extra permission above allows it. The source has neither: `scripts/godotsteam.sh` downloads them. The builds on GitHub have no Steam, so they have neither, and no GodotSteam licence.
- **idk-plans**, which builds the plan site, is under the MIT licence. It is a tool for the docs, and it is not part of the game.
