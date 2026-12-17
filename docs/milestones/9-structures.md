---
id: structures
title: "9: Structures"
summary: Solid structures in the levels, for cover and line of sight. Asteroids, and a first temple or station to fly through.
parent: milestones
kind: plan
order: 9
tags: [system/milestones/structures]
aliases: ["9: Structures"]
---
# Milestone 9: Structures

Solid structures fill the levels: asteroids, mysterious temples, and space stations. Players hide behind them, ambush round them, and fly through them. They give the levels shape, so that level design can lead players somewhere.

## Tasks

- [ ] Make solid shapes: ships slide along them, and bolts stop on them
- [ ] Draw structures in the curved view, with copies in the neighbour noodles, as ships have
- [ ] Place structures safely across a noodle's looping edges, or keep them away from the edges
- [ ] Add asteroids, made by code
- [ ] Build a kit of parts for temples and stations, in Godot's editor
- [ ] Build one temple or station as a test level
- [ ] Measure the frame rate on the Steam Deck with 4 players
- [ ] Play it, and tune it

## How it works

### Cover and line of sight

- Structures are solid. A ship that flies into one slides along its surface. A bolt that hits one stops.
- Structures hide what is behind them, so players can hide, and surprise each other.
- Ships move up to 1.5 m in each step on the afterburner. So a ship's move is checked along its whole path, and a ship cannot pass through a thin wall.

### Drawing

- Structures bend with the noodle's curved view. So their large faces are cut into small pieces, as the hue walls are.
- Each player sees copies of structures in the neighbour noodles, as they see copies of ships.

### Asteroids

- Code makes the asteroids: lumpy rocks of many sizes, so that each level can have its own field of them.

### Temples and stations

- A kit of parts, such as halls, rings, pillars, and gates without doors, builds the temples and stations in Godot's editor.
- The first one is a test level. It shows whether the kit, the collision, and the frame rate work.

### Bots

- Bots do not yet think about line of sight. They fire into walls. Smarter bots are on the Later list.

## Later

- [>] Doors and gates: a moving part, opened by flying near, by shooting a switch, or by the right colour of energy
- [>] Walls of blocks that shots break, to open a way in
- [>] Tunnels that players dig anywhere, as in Red Faction: the wall is cut and rebuilt as shots hit it. It needs limits, as Red Faction had: a cap on holes, fixed hole shapes, and walls that cannot be cut.
- [>] Health pickups that come back after a time, to draw players into structures
- [>] Power-ups
- [>] Turrets
