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

- [x] Make solid shapes: ships slide along them, and bolts stop on them
- [x] Draw structures in the curved view, with copies in the neighbour noodles, as ships have
- [x] Place structures safely across a noodle's looping edges, or keep them away from the edges
- [x] Add two big asteroids to each noodle level
- [x] Add asteroids, made by code
- [ ] Build a kit of parts for temples and stations, in Godot's editor
- [ ] Build one temple or station as a test level
- [x] Add two big rocks with tunnels that orbit the black hole
- [x] Choose how ships coast in the black hole level, so that a ship can keep pace with a big rock
- [x] Measure the frame rate on the Steam Deck with 4 players
- [ ] Play it, and tune it

## How it works

### Cover and line of sight

- Structures are solid. A ship that flies into one slides along its surface. A bolt that hits one stops.
- Structures hide what is behind them, so players can hide, and surprise each other.
- Ships move up to 1.5 m in each step on the afterburner. So a ship's move is checked along its whole path, and a ship cannot pass through a thin wall.
- A ship that meets a structure stops at its surface, slides along it for the rest of its move, and loses the speed that took it into the structure. Drones do the same.
- A ship that hits a structure hard takes damage. Only the speed straight into the surface counts. Under 25 m/s does nothing. Head-on at top speed takes 8% of health, and on the afterburner 26%. Crashes are soft on purpose, so that players fly close to structures and use them as cover. Nobody gets the kill.
- A bolt that meets a structure stops there, with a few sparks.
- In the black hole level, two big rocks orbit the hole, on opposite sides, 150 m out. They go as fast as the hole's pull asks: about 12 m/s, one lap in about 75 s. Each keeps one face to the hole. The level's ball grew from 170 to 250 m, to make room.
- Each big rock has two tunnels 14 m wide. Code shapes it as a field, with the tunnels taken away, and finds its surface with surface nets. A hull cannot have holes, so its solid shape is made of its own faces.
- A sleeve of rock at least 4 m thick wraps the middle of each tunnel. Where a tunnel bends near the surface, the rock swells into a ridge over it. A thinner wall broke into shards, because it was thinner than the field's 2 m cells.
- The side of each triangle that faces out comes from the field's grid, not from its normals. The normals point the wrong way at a tunnel's sharp rim.
- The first rock is about 56 m across, and flatter up and down. Its tunnels bend gently, so a player sees light through them.
- The second rock is about 62 m across, and rounder. Its tunnels bend hard inside it, so no straight line goes through them. They pass 8 m apart and never meet.
- Near a big rock, in the black hole level, a ship that coasts rides along with the rock: it slows to the rock's speed, the hole does not pull it, and it turns as the rock turns. So a player can hold still beside a rock, and the rock does not turn in front of them. The carrying is full within 50 m of the rock's centre, and fades out by 110 m. Thrust adds to the rock's speed. Without the carrying, a ship beside a rock fell behind, because coasting slows a ship to a stop while the rock goes on. Players tried four ways to coast, and chose this one.
- Real inertia stays as a test option, on the command line only: `real-inertia`. A ship keeps its speed when it coasts, and the hole's pull adds to it. Thrust adds speed only up to top speed in its own direction. It is fun but hard to fly, and bots do not fly well with it.
- A structure that moves pushes ships out of its way and gives them its speed. Crash damage counts the speed between ship and structure.
- Each big rock takes most of a second to make. Other threads make them while the level opens, and the game adds them when they are ready, a moment after the level starts. The game keeps them, so they are ready at once the next time the level opens.
- On a Mac, with Metal, making these meshes before the first frame turns the hole's bent light black. So the game adds them after the first frame. Vulkan, as on the Steam Deck, works either way.
- Ships come back, and drones start, only at places clear of structures.
- The structures' shapes live in a physics space of their own. Godot's physics only answers where a move or a bolt meets a structure. The game still moves everything itself.

### Drawing

- Structures bend with the noodle's curved view. So their large faces are cut into small pieces, as the hue walls are.
- Each player sees copies of structures in the neighbour noodles, as they see copies of ships.

### Asteroids

- Code makes the asteroids: lumpy rocks from 4 to 14 m in radius, so that each level can have its own field of them.
- The test level "Asteroids" is the Noodle with 60 rocks and no hue walls. The rocks keep 40 m from where the players start.
- Each noodle level has two big rocks, sized to the noodle: 12 to 16 m in radius in the Noodle, 6 to 8 m in the Thin noodle, and 22 to 30 m in the Fat noodle. They keep 15 m from the hue walls, and 40 m from where the players start.
- Rocks keep at least 6 m from the noodle's looping edges, because collision does not reach across an edge. Lumps and stretching can take a rock to about 1.6 times its radius, so each rock is placed by how far it really reaches.
- All the rocks share one mesh, and they show only in the nearest neighbour noodles. Each rock is one mesh in many copies, in every view, so separate rocks drew too slowly.
- On the Steam Deck with 4 players, the Asteroids level runs at about 60 frames a second: 16.7 ms a frame. The plain Noodle runs at 19.1 ms, so the rocks cost little. Time a level with `benchmark level=N`.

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
