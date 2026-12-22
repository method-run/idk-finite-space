---
id: noodle
title: The noodle
summary: A noodle is a level with one long looping axis and two short ones. The picture bends the long axis into a hoop, and you see copies of everything in the neighbour noodles.
parent: game
kind: system
code:
  - game/scripts/space.gd
  - game/scripts/images.gd
  - game/scripts/levels.gd
  - game/shaders/noodle_bend.gdshaderinc
aliases: [noodleverse, The noodle]
tags: [system/game/noodle]
---
# The noodle

A noodle is a level with three looping axes. The two short axes go across the noodle, and the long axis goes along it.

- **Along the noodle**, you fly all the way round a hoop and come back to where you started.
- **Across the noodle**, you fly through a wall and come in again through the opposite wall.

A faint grid shows the walls. Because each short axis loops, the space past a wall is the same noodle again. So you see copies of the noodle, side by side and stacked, and copies of every ship and drone in them.

The copies fade with their distance from you, sideways:

| Copy | Visible |
|---|---|
| Your own noodle | 100% |
| One noodle out | about 40%: ghostly |
| Two noodles out | about 12%: barely visible |
| Three noodles out and further | not visible |

## Shots

While you hold fire, your ship fires a stream of short bolts, 10 a second. Each bolt flies at 160 m a second. A bolt goes 200 m, two and a half short lengths of the Noodle level, in every level. It gets weaker as it goes, by the same curve as the fade. So you can hit any copy that you can see, and the damage is in proportion to how visible the copy is. A bolt also gets fainter as it flies.

## What you see

- Look up, toward the middle of the hoop, to see the noodle curve over you. Look down, toward the outside, to see the next hoop out.
- The flat view shows the noodle as a straight tunnel that fades into the distance. The space is the same, so only the ghostly copies beside you show that it loops. See [Flight](./flight.md "flight") for the views.
- The map in the bottom right corner shows your noodle as a hoop, with a dot for each ship. When a ship crosses a wall, its dot jumps to the opposite wall.

## How it works

The game moves everything in flat space. Each looping axis runs from minus half its size to plus half its size. When a body passes an edge, `game/scripts/space.gd` moves it to the opposite side. The same file finds the shortest way between two points and the first body that a shot hits, across the edges.

The picture is bent; the physics is not. A shader (`game/shaders/noodle_bend.gdshaderinc`) takes each point, finds the shortest way to it from the player along the long axis, and bends that axis into a circle around the player. The circle is exactly one long length round, so the end of the noodle meets the start. A straight shot along the noodle therefore looks like a curve that follows the hoop.

The outside of the hoop is the +x direction. A copy of the noodle further out along x is on a bigger circle, and a copy further in is on a smaller one.

The long axis needs no copies, because the hoop closes on itself. For the two short axes, `game/scripts/images.gd` draws each thing again in the neighbour copies, two copies out on each side. It puts the copies around the player every frame. The shaders fade each point by its sideways distance from the player, so the fade is smooth and nothing jumps when a copy changes noodle.

The tri-hump ship and the cubes ship each have a far model: the same shape with far fewer triangles. A copy of the ship shows the far model where the full model's detail is less than 3 pixels tall on the screen. In a quarter of a 1280 by 720 screen, that is past 30 m. A taller view moves the switch further out, and the wider view of the afterburner brings it nearer. The distance is from the camera to the copy as the player sees it, after the bend. A copy changes model only when it is a tenth past the switch distance, so a copy at the switch distance does not flicker between the models.

Every ship's glows switch the same way: the afterburner's flame, the sputter at the gun, and the shield. Each far glow has fewer faces, and past the switch distance it looks the same. A glow that shows nothing is hidden in every copy, so it costs nothing to draw. The flame hides while the afterburner does not burn, the sputter while the gun does not sputter, and the shield while it covers no part of the ship.

Each player's view has its own bend and its own choice of curved or flat view.

<details>
<summary>Why it works this way</summary>

**Flat physics, bent picture.** Looping space is flat: a straight line stays straight, and it comes back to where it started. You can not build a flat looping space in our three-dimensional world without stretching it, so any picture of it is a choice. The hoop is the picture that the project owner asked for. Near the player, the bend changes almost nothing, so aim and distances look right. Far away, the picture stretches: the copies on the outer hoops look longer than they are.

**One curve for sight and damage.** The fade of the copies and the strength of a shot use the same curve, `Space.fade()` in the game code and `noodle_fade()` in the shader. So a target is as hard to hit as it is to see. Change both together.

**Two and a half lengths.** At two and a half short lengths, the curve reaches zero, so a shot ends there. That is long enough to see a stream of bolts curve along the hoop, and to hit ghostly ships one and two noodles out.

**Bolts, not a beam.** A bolt takes time to reach its target, so a shot feels like a thing that flies. Each bolt checks for a hit along the short step that it moves in each frame, so a fast bolt can not jump past a target.

**The flat view fades along the noodle.** Without the bend, the two ends of the long axis do not meet, so the far end of the picture is a cut. The flat view fades things out before the cut, from a quarter of the way round. During the change between views, the fade moves with the bend, so the cut never shows.

**Your own bolts can hit you.** A bolt that goes across the noodle comes back in behind the ship that fired it, one short length later, and hits it at 40% strength. The project owner chose this so that the rule stays simple: anything that you can see, you can hit, and that includes yourself. A bolt ignores its own ship for its first 10 m, so that it does not hit the ship as it leaves. This rule is easy to change if it plays badly: see `SAFE_DISTANCE` in `game/scripts/bolts.gd`.

**The bend follows the player.** The bend is centred on the player, so you are always on the middle hoop. When you fly through a wall, the hoop that was outside you becomes your hoop. This is the warp that you see as you cross a wall.

**Long levels cost drawing work.** The copies use a lot of it: the fat noodle draws 25 copies of everything. A wider level needs fewer copies, or simpler far copies.

**Far models save most of the drawing work of detailed ships.** In four views on an Apple M1, 12 cubes ships took 42 ms of GPU time a frame with the full model in every copy. With far models, they took 17 ms. 12 tri-hump ships took 161 ms, and then 20 ms. `game/tools/frame_timing.gd` times them.

**Glows cost as much as a far model.** Every copy of every ship draws its flame, its sputter, and its shield. With far glows, and with no glow drawn while it shows nothing, the four views draw 2 million fewer triangles. That saves 3 ms of GPU time a frame: 12 cubes ships now take 13 ms, not 16 ms. 12 tri-hump ships take 15 ms, not 18 ms, and 12 wedges take 12 ms, not 15 ms.

**The game chooses each copy's model itself.** Godot can change a mesh's detail by distance, with its visibility ranges and mesh LODs. But they measure from the box around a mesh, and that box does not know the bend. Also, the 24 far copies of a mesh share one box, so they would all change model together. So `images.gd` measures each copy where the player sees it, and the switch is right in the curved view and in the flat view.

</details>
