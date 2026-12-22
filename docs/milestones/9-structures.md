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
- [x] Add asteroids, made by code
- [x] Take out the Asteroids level, once no test uses it
- [ ] Build a kit of parts for temples and stations, in Godot's editor
- [x] Build one temple or station as a test level: the Mine, rooms and tunnels inside rock, with wormholes
- [ ] Play the Mine with 2 to 4 players, and change its layout until the fights are good
- [x] Teach bots to find their way through tunnels and wormholes
- [x] Add two big rocks with tunnels that orbit the black hole
- [x] Choose how ships coast in the black hole level, so that a ship can keep pace with a big rock
- [x] Measure the frame rate on the Steam Deck with 4 players
- [x] Play it, and tune it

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
- The levels are now the Noodleverse, the Mine, and the Black hole. The Thin noodle and the Fat noodle are gone.
- The Noodleverse has two rocks of about 10 m radius on its centre line. Each is halfway between the hue walls, on opposite sides of the ring. The players start 45 m along the noodle, clear of the first rock.
- The Asteroids level is gone. It was the Noodleverse with 60 rocks and no hue walls, and no test uses it now.
- A rock can sit anywhere in a noodle, also across a looping edge. Its solid then has a copy on the far side of each edge it comes within 12 m of, and at the corners where such edges meet. So a ship near the far side stops at it, and a place there is not clear. 12 m covers the largest body and the longest move in one step.
- A shot, an aim, or a line of sight that reaches a looping edge goes on from the far side, across up to 16 edges. So it meets a rock beyond the edge, or the copy of one that sits across it.
- The pictures need no copies: each view already draws its neighbour noodles.
- The Noodleverse's two rocks still sit on its centre line. That is a choice for the level's layout now, not a limit.
- All the rocks share one mesh, and they show only in the nearest neighbour noodles. Each rock is one mesh in many copies, in every view, so separate rocks drew too slowly.
- On the Steam Deck with 4 players, the old Asteroids level ran at about 60 frames a second: 16.7 ms a frame. The plain Noodle runs at 19.1 ms, so the rocks cost little. Time a level with `benchmark level=N`.

### Temples and stations

- A kit of parts, such as halls, rings, pillars, and gates without doors, builds the temples and stations in Godot's editor.
- The first one is a test level. It shows whether the kit, the collision, and the frame rate work.

### The Mine

The Mine is the first level inside rock: rooms and tunnels carved out of solid rock, with no noodle and no curved view. It is a rough cut, to try the idea in play.

Layout, about 400 m across:

- **The hall**, in the middle: a flat hall with a dome, lit gold. Four pillars and an altar give cover. The altar blocks the straight line between opposite tunnels, so nobody can shoot across the hall from a tunnel.
- **The shaft**, north: tall and narrow, 220 m high, lit cyan.
- **The gallery**, east: long, lit amber. Baffles stand across it, so a ship must weave through, and players can wait behind them. A beam high up crosses its middle, clear of the tunnel from the hall.
- **The cistern**, south: a round cave with rocks floating in it, lit green.
- **The vault**, west: small and low, lit red.
- A tunnel goes from the hall to each room. A ring of tunnels joins each room to the next, round the outside. So every room has at least three ways out, and there are no dead ends.

Wormholes:

- Two pairs of mouths link rooms on opposite sides. The amber pair links the vault and the gallery. The cyan pair links the top of the shaft and the bottom of the cistern.
- A ship that flies into one mouth comes out of the other, on the far side, still going away from it. It keeps its speed, turned by the turn between the two mouths.
- A mouth is a black ball with a rim that glows in its pair's colour, so a player learns which mouths go together.
- From 60 m, a mouth starts to show what is past the other end: the way a ship that goes through would look when it comes out, bent like a lens. The picture fades in, and shows fully from 14 m. Each player sees their own picture. Only the nearest mouth draws it, and only when a player is near, so it costs one extra camera at most for each player.
- Each mouth is placed so that its way out faces into the open, but players in the room can see it. A wormhole is a fast way to flank, and the players at the other end can see it coming.
- Bolts do not go through yet. Drones do not either: they hover round a home of their own.

How it is built:

- The level is a Godot scene of CSG shapes, `game/levels/mine.tscn`, so its rooms and tunnels can be moved in Godot's editor. Its first shape is the solid rock. Shapes that subtract carve rooms and tunnels. Shapes that add put rock back, as pillars, baffles, and floating rocks.
- Markers in the scene give the starts (group "spawn"), the open places for drones and dust (group "open", with a "reach"), and the wormhole mouths (group "wormhole", with a "pair").
- Each room has its own coloured light, so players know where they are. Faint lines, 8 m apart, cover the rock, so players can see how fast they move and which way is which.
- The game bakes the shapes into one mesh, which is both the picture and the solid. Godot can bake only after the shapes are in the tree, so the rock comes on the second frame. The bake takes one frame of about 0.25 s on a Mac. It could be done ahead of time and saved, if it is too slow on the Steam Deck.
- The rock is a skin of faces, not a solid hull. In a hollow, such as the top of the dome, every face leans in, and a ship that slides into it was pushed a little into the rock each step. So the game pushes ships back out of the faces each step.
- Players start, and come back, at the four starts: one in each room but the hall.
- Ships take no damage when they hit the rock. Inside rock, ships touch walls all the time, and crash damage made that a chore.
- The minimap shows the rooms and tunnels, faint, from above and to one side, with a dot for each ship and each wormhole mouth. Rooms show brighter than tunnels, because more faces lie on top of each other there.
- A test flies a ship's width along every tunnel, so that rock put back can not block a tunnel unseen. The first cut had a low baffle across the gallery's tunnel from the hall.

Questions for play tests:

- Is 400 m the right size for 2 to 4 players? Fights may be too far apart, or too crowded.
- Do the wormholes get used? Are their exits too dangerous, or too safe?
- Can players find their way with the colours and the minimap? Should the minimap turn slowly, or turn with the player, so that its depth is easier to see?

### Bots

- Inside rock, a bot that sees its target fights as in open space. A bot that does not see it follows the level's paths: points in the rooms and tunnels, linked where a ship fits straight between them. The game picks the points from the level's shapes when it bakes the rock, in about 40 ms.
- A bot looks for its way 4 times a second. It flies to the nearest point it sees that is on the shortest way. At a point, it flies on to the next point of the way, even round a corner it can not see past.
- Each wormhole mouth is two points: one to fly into, and one to come out of. Going through costs as much as 60 m of flight, so a bot uses a wormhole only when it saves a good way. Without that cost, bots went through and straight back.
- A bot fires only when it sees its target, so it does not fire into walls.
- In tests, a bot found its way between every two rooms, and from 60 random places. The longest trip took 28 s, from the gallery to the bottom of the shaft.

## Later

- [>] Let bolts go through the Mine's wormholes. Not needed for now.
- [>] Doors and gates: a moving part, opened by flying near, by shooting a switch, or by the right colour of energy
- [>] Walls of blocks that shots break, to open a way in
- [>] Tunnels that players dig anywhere, as in Red Faction: the wall is cut and rebuilt as shots hit it. It needs limits, as Red Faction had: a cap on holes, fixed hole shapes, and walls that cannot be cut.
- [>] Health pickups that come back after a time, to draw players into structures
- [>] Power-ups
- [>] Turrets
