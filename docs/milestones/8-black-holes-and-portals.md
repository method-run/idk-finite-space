---
id: black-holes-and-portals
title: "8: Black holes and portals"
summary: A sphere level with a black hole at its centre. You fall in, pass through a wormhole, and come out at the edge, in a mirror image of the level. Other holes and portals come later.
parent: milestones
kind: plan
order: 8
tags: [system/milestones/black-holes-and-portals]
aliases: ["8: Black holes and portals"]
---
# Milestone 8: Black holes and portals

<!-- idk-plans:progress:start (generated) -->
◐ 77% (7/9) · 3 deferred
<!-- idk-plans:progress:end -->

A new level replaces open space: a ball with a black hole at its centre. The ball has no way out. Its edge is a wall, but the black hole joins the centre to the edge: you fall in at the centre and come out at the edge, facing the hole again. Each pass turns the level into its mirror image.

## Tasks

- [ ] Finish the design
- [x] Draw the black hole, and time it on the Steam Deck with 4 players
- [x] Build the sphere level and its wall
- [x] Add the black hole's gravity on ships and bolts
- [x] Burn ships in the accretion disk
- [x] Stretch ships as they fall in
- [x] Take a ship through the wormhole to the edge, and mirror the player's picture and controls
- [x] Show the wormhole: a mirrored view from the place where you come out
- [ ] Play it, and tune it

## How it works

### The level

- The level is a ball, 340 m across: a little more than a full-power shot reaches. It holds about twice the Noodle's volume, and gravity pulls ships toward the centre, so they meet there. Nothing outside it is drawn, and nothing can leave it.
- The black hole sits at the centre. Its black sphere is 6 m in radius.

### The wall

The wall is black, with lines in the grid's shimmer: a pale rainbow that drifts, and a slow wave of brightness. The lines fade with distance.

The lines follow a tetrahedron, as on the Trionda ball. The tetrahedron's 6 edges are seams. Each seam bends into an S, so the 4 panels twist one way and the wall has no hard corners. The wall looks the same after 12 turns, but not in a mirror. So a player can see the mirror flip after a pass through the hole.

Each seam is a band of lines that meet at the corners:

| Setting | Value |
|---|---|
| Twist | 0.24 |
| Lines in a seam | 9 |
| Space between lines | 0.22 radians at the widest |

The prototype in [sphere-wall.html](../prototypes/sphere-wall.html) shows the wall. Open it from disk in a browser and fly around inside.

### Falling in

- The black hole pulls on ships and bolts everywhere in the ball. The pull falls off with the square of the distance, as real gravity does. Inside 12 m, even the afterburner cannot pull a ship out.

  | Distance from the centre | Pull |
  |---|---|
  | 6 m, the black sphere | 360 m/s² |
  | 12 m | 90 m/s², as strong as the afterburner |
  | 30 m | 14 m/s²: a ship at 21 m/s circles here |
  | 75 m | 2.3 m/s² |
  | 170 m, the wall | 0.45 m/s² |

- A ship's own brakes do not take away the speed that gravity gives it. The ship brakes its own speed toward what the stick asks for, as now. The speed from gravity stays until the pilot thrusts against it. So a ship drifts slowly toward the hole, speeds up as it falls, and slows as it climbs away. A ship can slingshot around the hole.
- The black hole has a black sphere, its event horizon. Past it, you cannot turn back: you fall to the centre in a short time.
- Bolts bend like light: the hole bends their path, but does not change their speed. As with light, the edge of the hole's shadow is where bolts circle it. A bolt aimed inside the shadow, within about 15.5 m of the centre, falls in. One that passes 15.5 to 19 m out swings round by 170 to 360 degrees, so a pilot can aim a shot round the hole. Past 30 m, a bolt bends only a little. A bolt that reaches the black sphere is gone: bolts do not pass through the hole.

  <details>
  <summary>Why bolts have a ring of extra bend</summary>

  Bolts bent by the pull alone, or like real light, swing round only in a band half a metre wide, which no pilot can aim at. A ring of extra bend 11 m out widens that band to about 3.5 m. A wider band needs a ring further out, which swallows shots outside the shadow and swings them round further out than the shadow's edge. The project owner tried a 9 m band, 20 to 29 m out, and found the swing too far out.

  </details>
- A ribbon follows its ship in and comes out at the edge with it, because the ship keeps laying it down.
- Other players see a falling ship stretch into a cone that points at the hole. The cone narrows and the ship shrinks as it falls, so it reaches the black sphere small. As the ship comes out at the edge, the cone collapses into the hole.
- The stretch starts 40 m out and grows slowly at first. A ship that climbs back out unstretches the same way. Its ball for hits shrinks with it, to a quarter at the black sphere. The cone's tip is only a picture, and cannot be hit.
- After a ship goes through, others see its image linger at the black sphere for 1 second. It shrinks into the hole, reddens and fades, as light from a falling ship does.
- A ship comes out of the wormhole with all its speed, the speed from gravity too, up to the afterburner's 60 m/s. Its brakes then slow it.
- To watch ships fall in, start the game with `divers`. The bot then dives into the hole again and again, at different angles and speeds.
- This level has no curved view. The view button changes only between the cockpit and the tracking view.
- Light bends around the hole: the shader bends what is already on screen. Things off screen cannot bend into view. The closer you are, the more of your screen it fills.
- Colours shift with gravity and speed. Light gains energy as it falls into the well, which shifts it blue. Moving away from something shifts it red, as the game's speed shift already does. So a ship that falls freely sees the level behind it turn red, a ship that thrusts to hold still near the hole sees everything turn blue, and a ship that climbs out sees colours in between.
- Past the black sphere, the view of the level closes into a bright circle behind you, while the wormhole ahead fills your view.
- An accretion disk circles the hole, bent as in the film Interstellar. Light from the back of the disk bends over and under the black sphere, which makes a halo. The disk is streaky and messy, turns faster near the inside, and is brighter on the side that turns toward you. The prototype in [black-hole.html](../prototypes/black-hole.html) traces the bent light. Open it from disk in a browser. Its first settings are the chosen ones.
- The disk burns ships. A ship within the disk's thickness, between its inside and outside edges, takes damage each second it stays there. The burn is hotter near the inside edge. With the chosen settings, the disk runs from about 16 m to 42 m from the centre, and is about 1 m thick. It overlaps the slingshot zone, so a slingshot in the disk's plane burns, and one that crosses the plane at an angle only touches it. Bolts pass through the disk. A ship burns while its ball touches the disk. At the inside edge, a ship burns up in 1 second. Further out, the burn follows the disk's brightness: about a third as hot in the middle, and fading to nothing at the outside edge. A ship that the disk destroys counts as no kill.
- To keep the black hole fast with 4 players, the game traces light only in the part of the screen around the hole, at half resolution, and looks up how much a ray bends in a table made before play. The black hole is built first, and timed on the Steam Deck with 4 players before the rest of the milestone.

### Coming out

- At the centre is a wormhole. Through it, you see the level from the place where you will come out, in miniature and mirrored.
  - Each player has a small camera at the place where they would come out if they flew straight in, facing as they would then. Its picture fills the hole's shadow, mirrored. So the view in the hole is a small preview of what you see after you come out.
  - The view shows only once you are near enough that your thrust cannot pull you out without the afterburner: 18 m from the centre. It fades in from there, and shows fully at the black sphere. Further out, the shadow is black, and the camera does not draw, which saves its cost.
  - Dust, drones, and ships fade out by their distance from your ship, not from that camera. So the view through the hole shows fewer of them near where you come out.
- Say you fall in heading east. You come out at the east edge, facing west, toward the hole.
- The level is now the mirror image of what it was. Text would read backwards after one pass, and the right way after two.
- The game keeps one world. Your ship moves and turns as normal. Only your picture is mirrored, left to right, and your left and right controls swap, so flying still feels natural.
- The glows at the screen edges and the stereo flip with your picture. The HUD does not flip.
- Each player has their own flip. Two players in different flips see each other's ships as mirror images.
- For now, the pass is instant: a ship that touches the black sphere is at once 15 m inside the wall. It keeps its own speed, mirrored, so it heads back toward the hole. It leaves the speed from gravity behind.
- A ship's ribbon ends at the hole, and a new one starts at the edge, so no ribbon crosses the ball.
- A ship that is destroyed comes back with its picture the right way round.

## Open questions

- A full-power shot reaches 300 m, a little less than the ball is wide. Try it, and see whether that feels right.

## Later

- [>] White holes, black holes and white holes as wormhole pairs that shots cannot pass through
- [>] Mirror-ball portals, without gravity, that shots can pass through
- [>] Black holes that only pull you in and destroy you
