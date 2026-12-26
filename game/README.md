---
id: game
title: The game
summary: The Godot project. It holds the ship, the weapons, the pilots, and the levels.
parent: finite-space
kind: system
code:
  - game/
order: 1
aliases: [The game]
tags: [system/game]
---
# The game

The game is a Godot 4 project in this folder.

- **To play:** run `npm run game` in the repository root.
- **To edit:** open Godot, choose Import, and pick `game/project.godot`. Press F5 in the editor to play.
- **To test:** run `npm test` in the repository root. The tests check the flight and beam math without a window.
- **Options for play tests:** add them after `--`, as in `npm run game -- -- bots=0 drones=20`.
  - `bots=N`: this many bots, from 0 to 4. The menu changes it too.
  - `difficulty=N`: how hard the bots are, from 0, the easiest, to 4, the hardest. The menu changes it too.
  - `bots-fight`: bots attack the nearest ship, other bots too, not only players. The menu changes it too.
  - `drones=N`: this many drones, from 0 to 30, whatever the level and the number of players. The menu changes it too.
  - `divers`: in the black hole level, the bots dive into the hole again and again.
  - `flat-hole`: in the black hole level, draw the hole as a plain black sphere, without bent light.
  - `benchmark`: time the game, and print the result.

The npm commands find Godot in this order: the `GODOT` environment variable, `/Applications/Godot.app`, then `godot` on the `PATH`. CI uses the variable.

The game is now a test range: your ship, a bot, and target drones, in a noodle or in the black hole level. See [Flight](../docs/flight.md "flight"), [The noodle](../docs/noodle.md "noodle"), [The black hole](../docs/black-hole.md "black-hole"), [Power, shields, and colour](../docs/power.md "power"), [Sound](../docs/sound.md "sound"), and [Controls](../docs/controls.md "controls").

## The scripts

| File in `scripts/` | What it holds |
|---|---|
| `world.gd` | The test range. Each step, every pilot gives a command, every body moves, and every beam fires. |
| `intro.gd` | The start screen: a card for each player, each player's own focus, joining, Ready, and Start. |
| `lobby.gd`, `lobby_player.gd` | What the start screen keeps: the players, their choices, and the settings for everyone, as plain data for online play. |
| `start_layout.gd`, `start_focus.gd` | Where each part of the start screen goes, for 1 to 4 players, and the order of each player's places on it. |
| `start_card.gd`, `start_board.gd` | A player's card on the start screen, and everything around the cards: the top, the side cards, and Quit, Credits, and Start. |
| `start_draw.gd`, `focus_motes.gd` | How the start screen draws its outlines, words, and choices, and the motes of light of players who are on the same place. |
| `ship_preview.gd`, `credits_page.gd` | The turning picture of a player's ship on their card, and the Credits & licences page. |
| `ship.gd` | How a ship moves and turns. |
| `ship_kinds.gd` | The kinds of ship a player can fly, each with its name, model, and ribbon shape. To add a ship, add a kind here. |
| `ship_model.gd` | The tri-hump ship's shape: three humps on a round core, a hollow cut out of the back that leaves a horn on each hump, cockpits, and engines in the hollow. Its hull is in `models/tri_hump_hull.res`, made by `tools/ship_model_bake.gd`. The same tool makes the hull of its far model, `models/tri_hump_far_hull.res`. |
| `cubes_model.gd` | The cubes ship's shape: a big block with a slot and a step, a small block with a hole, clusters of masts, and an engine bay. Its far model has the same blocks, a few slabs for each row of masts, and a flat glow for the engines. |
| `pilot.gd`, `player_pilot.gd`, `bot_pilot.gd` | A pilot tells one ship what to do. A player is a pilot, and a bot is a pilot. |
| `controls.gd` | The keys and controller buttons that are the same for every player, such as the menu, and the button names of each kind of controller. |
| `controls_page.gd` | A player's controls page, with the Controller tab and, for a keyboard player, the Keyboard tab. |
| `pad_diagram.gd` | The picture of a player's controller layout: an idealised controller, with a label and lines for each group of actions. |
| `pad_egress.gd` | Lays out the lines of the controller picture from ways out of the controller worked out once, with short joins to the labels. |
| `pad_routes.gd` | The older way to lay out the lines of the controller picture as circuit-board traces, on a grid, with a search that keeps them off buttons and each other, kept for comparison: see `PadDiagram.EGRESS`. |
| `key_editor.gd` | The Keyboard tab: the list of actions and their keys, and what the mouse and wheel drive. |
| `key_layout.gd` | One player's keyboard and mouse layout: keys and mouse buttons for each action, the pairs that the mouse and wheel drive, swaps, and saving. |
| `pad_editor.gd` | The page where a player sees and changes their controller layout, in the menu and on the start screen. |
| `pad_layout.gd` | One player's controller layout: the starter layouts, the groups of actions and the pairs that fit them, changing buttons with swaps, and saving. |
| `body.gd`, `drone.gd` | Anything that a beam can hit, and the target drone. |
| `space.gd` | The shape of space: the edges of looping axes, distances, and beam hits. |
| `levels.gd` | The levels, and the size of each looping axis. |
| `pretzel.gd`, `surface_nets.gd` | The Pretzel, a level inside rock: a ring of tunnel round a core, its rooms, and its wall colours, shaped as a field. Surface nets find the walls of a field, for the Pretzel and the big rocks. The Pretzel's walls are in `levels/pretzel_rock.res`, made by `tools/pretzel_bake.gd`. Run it after a change to the Pretzel's shape or colours. |
| `match.gd` | How a game is won: first to a number of kills, or lives with the last ship standing. |
| `images.gd` | Draws copies of each thing in the neighbour copies of the noodle. A copy of a ship far from the camera shows the ship's far model, which costs less to draw. A part that shows nothing, such as a flame that does not burn, is hidden in every copy. |
| `looks.gd` | The materials. Every visible thing uses one, so that it bends with the noodle. |
| `../shaders/` | The bend: it draws the long axis of a noodle as a hoop. |
| `bolts.gd` | The shots in flight: each bolt flies, crosses edges, gets weaker, and hits. |
| `ribbons.gd`, `cube_tail.gd` | The ribbon of light that the afterburner leaves, and the cube tail: the trail of glowing cubes that the cubes ship leaves in its place. Its cubes follow the ribbon's rules. |
| `hud.gd`, `minimap.gd` | The text on screen, and the map of the whole noodle. |

<details>
<summary>Why the game is in its own folder</summary>

Godot scans every file in its project folder. The plan site needs `node_modules/` in the repository root, and Godot must not scan that folder. So the Godot project starts one level down.

</details>
