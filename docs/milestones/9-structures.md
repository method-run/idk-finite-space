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
- [x] Build the Pretzel's tunnels and wall colours: one ring of six petals round a core, with an entrance room and a spoke between each two petals
- [ ] Put a small black hole in the Pretzel's core, which warps a ship that falls in out to a petal's tip
- [ ] Add power-ups at the tips of the Pretzel's petals
- [ ] Play the Pretzel with 2 to 4 players, and tune it
- [ ] Take out the Mine, once the Pretzel plays well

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

### The Pretzel

The Pretzel is the next level inside rock. It is to take the Mine's place once it plays well. Until then, both levels are in the game. This first cut has the tunnels, the rooms, and the wall colours. It has no black hole and no power-ups yet, only markers for them.

Layout, about 400 m across:

- **The core**, in the middle: a round chamber, 60 m across. For now it is empty. A marker at its centre (group "black_hole") shows where the black hole goes.
- **The ring**: one closed tunnel that winds round the core as six petals, one toward each face of a cube. It goes to the faces in this order: +x, +y, +z, −x, −y, −z, and back to +x. Each two faces in a row touch, so the ring weaves round the core and never crosses itself.
- **The petals**: each petal leaves an entrance room, runs out to its tip at the middle of its face, and comes back in to the next entrance room. A petal is a straight leg out, a round end, and a straight leg back. The tip is the place of the ring that is furthest from the core.
- **The entrance rooms**: six round rooms, 40 m across, near the core. Each is between two petals in a row: the room between the +x and +y petals is toward +x and +y together. One petal's last leg comes in, and the next petal's first leg goes out, at the middle of the room. So the room hides the corner.
- **The spokes**: a short tunnel from each entrance room into the core.
- So each room has three ways out: two petals and a spoke. The core has six. There are no dead ends. The spokes and the core are the short way across: from any room to any other is 160 m at most.
- Each tip has a marker for a power-up (group "powerup"). Nothing uses it yet.

The sizes, and why:

- The tips are 190 m from the core's centre. With the tunnel, the level is 398 m across each way, as big as the Mine.
- The ring's tunnel is 18 m across, 9 m in radius. A ship is about 3 m across, so two ships have room to pass, weave, and fight. The big rocks' tunnels are 14 m across, and the Pretzel's must be wider, as all the fights are in them. A ship at a third of top speed can turn round in the tunnel.
- Each petal's round end has a radius of 50 m, along the tunnel's middle. A ship at top speed turns round a circle of 18 m in radius, and on the afterburner 36 m, so it takes the bend at full speed.
- The ring is 2,021 m long: 337 m for each petal. At top speed, a petal takes about 7 s.
- The rooms are 40 m across, so a ship at top speed can turn round in one. Their centres are 80 m from the core's centre.
- The spokes are 14 m across, as the big rocks' tunnels are, and 30 m long, from the room's wall to the core's wall.
- The core is 60 m across. That leaves room for the black hole and its disk.
- Rooms, spokes, and the core blend into the tunnels with round joins, 6 m wide.
- At least 10 m of rock lies between each two tunnels, outside the rooms and the core. A test checks it: the least distance between their middle lines, less their radii. The least is 16 m, where one petal comes into a room and the next leaves it. Between petals that share no room, it is 80 m or more.

Wall colours, to find the way:

- The walls are dark grey. Each entrance room has its own colour: red, yellow, green, cyan, blue, and magenta, in order round the colour wheel. Its spoke has the same colour.
- A strip of colour, about 9 m wide, runs along the side of the tunnel that is furthest from the core. It leaves each room in that room's colour. Round the tip, over 40 m, it blends into the colour of the next room, and keeps it to that room. So the strip has the colour of the nearest room along the ring: the room behind on the way out, and the room ahead on the way in.
- The strip is on the side away from the core, so it also shows which way the core is.
- There are no lamps. The walls light themselves, so that each colour shows.
- Faint lines, 8 m apart, cover the rock, as in the Mine, so that players see how fast they move and which way is which.

How it is built:

- Code shapes the Pretzel, in `game/scripts/pretzel.gd`. The Mine's CSG shapes can not make round tunnels with round joins.
- The rock is a field, as each big rock is, and surface nets find its walls, in cubes of 2 m. The big rocks and the Pretzel share the surface nets code.
- The rock is everywhere but the tunnels, the rooms, and the core. A full field over 400 m would have 8 million cubes. So the field is worked out only in blocks of 16 m that the walls pass through: 1,502 blocks of 17,576.
- The walls have 108,000 triangles. Their colours are on their points. The game draws the strip itself, for each pixel, from a value on each point that says how far the wall faces away from the core. So the strip's edges are sharp, though the walls' faces are 2 m across.
- Making the walls takes about 6 s on a Mac with an M1, and 100 MB of memory at most. That is too slow for the level to do as it opens. So `game/tools/pretzel_bake.gd` makes them ahead of time, and saves them in `game/levels/pretzel_rock.res`, 1.5 MB. Run it after a change to the Pretzel's shape or colours. A test fails when the saved walls are older than the code's numbers.
- As the level opens, the game loads the walls, makes them solid, puts them on the minimap, and finds the bots' paths, in about 0.3 s on a Mac. The level takes about 20 MB more memory than the Mine.
- The walls are only the skin of the tunnels, rooms, and core. So a box of faces far outside them closes the rock. It has no picture. With it, the game can tell a place in the rock from a place in a tunnel, as in the Mine.
- The level's scene, `game/levels/pretzel.tscn`, is a Pretzel node, which adds its own markers.
- Players start in the middle of each petal's first leg, facing the tip, with the strip overhead. The starts go to every other petal first. So 2 or 3 players start 180 m apart, and 4 players at least 120 m apart, with rock between every two starts.
- The open places for drones and dust are in the rooms and the core only. A drone is 4 m in radius and sways up to 8.5 m from its home, so it needs 13 m of room round its home. A first try had open places in the tunnels too. Drones there ground along the walls, and each step of the game took about 5 ms in place of 0.3 ms.
- Bots find their way along points every 20 m on the middle of the ring and the spokes, and at the middles of the rooms and the core. In a test, a bot in one room found a player at the tip of the petal on the far side of the core in 18 s.
- Ships take no damage when they hit the rock, as in the Mine.
- The minimap shows the tunnels as it shows the Mine's.
- The screenshot tool shows places inside the Pretzel with option 72, and the whole ring from outside with option 73.

Planned:

- The core is to hold a small black hole, with an accretion disk. The disk destroys ships that touch it.
- A ship that falls into the hole warps out at the petal tip that is most opposite the way it went in. It faces along the tunnel, whichever way is nearer its heading.
- The level is not mirrored after a warp. Everyone shares one level, so a mirror for one player would break the minimap and the other ships.
- Power-ups, at the petals' tips: a health boost or overshield, an extra gun for a time, an armour piercer, a heat seeker, and a ram. A power-up that a player takes may come back after a time.
- The extra gun is a moon: an orb in the ship's colour that circles the ship, round the way that the ship points. It fires when the ship fires, in the same direction. Nothing can hit it.
- The Pretzel takes the Mine's place once it plays well.

Questions for play tests:

- Is the ring too long for 2 to 4 players? The spokes and the core are short cuts.
- Are the tunnels wide enough to fight in?
- Do the strip's colours help players find their way?
- The minimap looks from one fixed side, so it shows two petals end-on, as bars. Would a view along the axis that the ring winds round be easier to read?
- A drone in a room bursts as ships pass through. Should the Pretzel have drones?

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
