# Licences of the software in the game

The game is built with [Godot Engine](https://godotengine.org/). Godot's licence asks every game made with it to include Godot's licence notice. Godot also includes libraries that have their own licences.

- `godot-license.txt` is Godot's licence, from Godot 4.8.
- `godot-third-party.txt` lists the libraries inside Godot and their licences, from Godot 4.8.
- `godotsteam-license.txt` is the licence of [GodotSteam](https://godotsteam.com/) 4.24, which the Steam builds use to play over Steam. GodotSteam brings the Steamworks SDK's own library, `libsteam_api`, which is under Valve's Steamworks SDK licence. The game's licence allows that: see LICENSING.md. Only a Steam build has GodotSteam, so only a Steam build has this file. The builds on GitHub have no Steam.

Every build has this folder. The game also shows the same notices under **Credits and licences** on its first screen.

When the game moves to a new Godot version, get both files again from that version's `LICENSE.txt` and `COPYRIGHT.txt` in the [Godot repository](https://github.com/godotengine/godot).
