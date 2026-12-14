---
id: looping-sandbox
title: "2: The noodleverse"
summary: You fly inside a noodle, a level with one long looping axis and two short ones. The picture bends the long axis into a hoop, and you see copies of everything in the neighbour noodles.
parent: milestones
kind: plan
order: 2
aliases: [noodleverse, noodle, "2: The noodleverse"]
tags: [system/milestones/looping-sandbox]
---
# Milestone 2: The noodleverse

<!-- idk-plans:progress:start (generated) -->
◐ 94% (16/17)
<!-- idk-plans:progress:end -->

A noodle is a level with three looping axes. The two short axes go across the noodle, and the long axis goes along it.

- **Along the noodle**, you fly all the way round a hoop and come back to where you started.
- **Across the noodle**, you fly through a wall and come in again through the opposite wall.

A faint green grid shows the walls. Because each short axis loops, the space past a wall is the same noodle again. So you see copies of the noodle, side by side and stacked, and copies of every ship and drone in them.

The copies fade with their distance from you, sideways:

| Copy | Visible |
|---|---|
| Your own noodle | 100% |
| One noodle out | about 40%: ghostly |
| Two noodles out | about 12%: barely visible |
| Three noodles out and further | not visible |

While you hold fire, your ship fires a stream of short bolts, 10 a second. Each bolt flies at 160 m a second. A bolt goes two and a half short lengths, and it gets weaker as it goes, by the same curve as the fade. Since [split screen](./4-split-screen.md "split-screen"), the range is 200 m in every noodle: two and a half short lengths of the Noodle level. So you can hit any copy that you can see, and the damage is in proportion to how visible the copy is. A bolt also gets fainter as it flies.

## Try it

Run `npm run game`. The game starts in the Noodle level.

- **F2** or **Menu** changes the level: Noodle, Thin noodle, Fat noodle, and Open space.
- **Tab** or **Y** changes to the outside view. It shows your whole noodle as a hoop, with your ship as a cyan light. You can still fly.
- **C** or **D-pad up** changes between the curved view and the flat view. In the flat view, the noodle is a straight tunnel that fades into the distance. The space is the same, so only the ghostly copies beside you show that it loops.
- The **map** in the bottom right corner shows your noodle as a hoop, with a dot for each ship. When a ship crosses a wall, its dot jumps to the opposite wall.
- Look up, toward the middle of the hoop, to see the noodle curve over you. Look down, toward the outside, to see the next hoop out.

## Tasks

- [x] Give a level a size for each axis, and say for each axis if it loops
- [x] Move a ship to the opposite side when it crosses the edge of a looping axis
- [x] Draw copies of every ship and drone in the neighbour copies of the level
- [x] Let the beam cross the edge, and let it hit a target on the other side
- [x] Let the bot pilot take the shortest way to you, across an edge if that is shorter
- [x] Fade the far copies of the grid and the dust, so that the picture stays readable
- [x] Build the hula hoop level: two short axes and one long axis
- [x] Bend the long axis into a hoop, so that the noodle and the beam curve into the distance
- [x] Show the whole noodle from outside, as a hoop
- [ ] Fly across a wall and along the hoop, and say if the picture feels right
- [x] Fade the copies of ships and drones: ghostly one noodle out, barely visible two out, and gone from three out
- [x] Make the beam go two and a half short lengths, and make it weaker with distance by the same curve as the fade
- [x] Fade copies of shots near the cockpit, so that a copy of your own shot does not fill the screen
- [x] Fire a stream of bolts that fly at a fixed speed, in place of a beam that reaches its target at once
- [x] Show a map of the whole noodle, with a dot for each ship, and no copies
- [x] Change between the curved view and a flat view, with a smooth change from one to the other
- [x] Let a bolt hit your own ship from behind, after it goes round a short axis

<details>
<summary>How it works</summary>

The game moves everything in flat space. Each looping axis runs from minus half its size to plus half its size. When a body passes an edge, `game/scripts/space.gd` moves it to the opposite side. The same file finds the shortest way between two points and the first body that a beam hits, across the edges.

The picture is bent; the physics is not. A shader (`game/shaders/noodle_bend.gdshaderinc`) takes each point, finds the shortest way to it from the player along the long axis, and bends that axis into a circle around the player. The circle is exactly one long length round, so the end of the noodle meets the start. A straight shot along the noodle therefore looks like a curve that follows the hoop.

The outside of the hoop is the +x direction. A copy of the noodle further out along x is on a bigger circle, and a copy further in is on a smaller one.

The long axis needs no copies, because the hoop closes on itself. For the two short axes, `game/scripts/images.gd` draws each thing again in the neighbour copies, two copies out on each side. It puts the copies around the player every frame. The shaders fade each point by its sideways distance from the player, so the fade is smooth and nothing jumps when a copy changes noodle.

</details>

<details>
<summary>Why it works this way</summary>

**Flat physics, bent picture.** Looping space is flat: a straight line stays straight, and it comes back to where it started. You can not build a flat looping space in our three-dimensional world without stretching it, so any picture of it is a choice. The hoop is the picture that the project owner asked for. Near the player, the bend changes almost nothing, so aim and distances look right. Far away, the picture stretches: the copies on the outer hoops look longer than they are.

**One curve for sight and damage.** The fade of the copies and the strength of a shot use the same curve, `Space.fade()` in the game code and `noodle_fade()` in the shader. So a target is as hard to hit as it is to see. Change both together.

**Two and a half lengths.** At two and a half short lengths, the curve reaches zero, so a shot ends there. That is long enough to see a stream of bolts curve along the hoop, and to hit ghostly ships one and two noodles out.

**Bolts, not a beam.** A bolt takes time to reach its target, so a shot feels like a thing that flies. Each bolt checks for a hit along the short step that it moves in each frame, so a fast bolt can not jump past a target.

**The flat view fades along the noodle.** Without the bend, the two ends of the long axis do not meet, so the far end of the picture is a cut. The flat view fades things out before the cut, from a quarter of the way round. During the change between views, the fade moves with the bend, so the cut never shows.

**Your own bolts can hit you.** A bolt that goes across the noodle comes back in behind the ship that fired it, one short length later, and hits it at 40% strength. The project owner chose this so that the rule stays simple: anything that you can see, you can hit, and that includes yourself. A bolt ignores its own ship for its first 10 m, so that it does not hit the ship as it leaves. This rule is easy to change if it plays badly: see `SAFE_DISTANCE` in `game/scripts/bolts.gd`.

**The bend follows the player.** The bend is centred on the player, so you are always on the middle hoop. When you fly through a wall, the hoop that was outside you becomes your hoop. This is the warp that you see as you cross a wall.

</details>

<details>
<summary>Problems to solve later</summary>

- **Split screen.** The bend and the curved-or-flat choice use one value for the whole picture. Couch play needs them for each player's view. See [split screen](./4-split-screen.md "split-screen").
- **Long levels.** The copies use a lot of drawing work. The fat noodle draws 25 copies of everything. A wider level needs fewer copies, or simpler far copies.

</details>
