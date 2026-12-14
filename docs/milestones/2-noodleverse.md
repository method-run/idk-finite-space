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
◐ 69% (9/13)
<!-- idk-plans:progress:end -->

A noodle is a level with three looping axes. The two short axes go across the noodle, and the long axis goes along it.

- **Along the noodle**, you fly all the way round a hoop and come back to where you started.
- **Across the noodle**, you fly through a wall and come in again through the opposite wall.

A faint green grid shows the walls. Because each short axis loops, the space past a wall is the same noodle again. So you see copies of the noodle, side by side and stacked, and copies of every ship and drone in them. The far copies are fainter.

Your beam goes one short length. That is far enough to shoot through a wall and hit a target on the opposite side, and no further.

## Try it

Run `npm run game`. The game starts in the Noodle level.

- **F2** or **Menu** changes the level: Noodle, Thin noodle, Fat noodle, and Open space.
- **Tab** or **Y** changes to the outside view. It shows your whole noodle as a hoop, with your ship as a cyan light. You can still fly.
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
- [ ] Choose the range of the beam along the noodle: one short length, or longer
- [ ] Choose if a beam can hit your own ship from behind, after it goes round a short axis
- [ ] Make the copies of drones easier to tell apart from the real drones, or decide that they should look the same

<details>
<summary>How it works</summary>

The game moves everything in flat space. Each looping axis runs from minus half its size to plus half its size. When a body passes an edge, `game/scripts/space.gd` moves it to the opposite side. The same file finds the shortest way between two points and the first body that a beam hits, across the edges.

The picture is bent; the physics is not. A shader (`game/shaders/noodle_bend.gdshaderinc`) takes each point, finds the shortest way to it from the player along the long axis, and bends that axis into a circle around the player. The circle is exactly one long length round, so the end of the noodle meets the start. A straight shot along the noodle therefore looks like a curve that follows the hoop.

The outside of the hoop is the +x direction. A copy of the noodle further out along x is on a bigger circle, and a copy further in is on a smaller one.

The long axis needs no copies, because the hoop closes on itself. For the two short axes, `game/scripts/images.gd` draws each thing again in the neighbour copies, two copies out on each side. It puts the copies around the player every frame.

</details>

<details>
<summary>Why it works this way</summary>

**Flat physics, bent picture.** Looping space is flat: a straight line stays straight, and it comes back to where it started. You can not build a flat looping space in our three-dimensional world without stretching it, so any picture of it is a choice. The hoop is the picture that the project owner asked for. Near the player, the bend changes almost nothing, so aim and distances look right. Far away, the picture stretches: the copies on the outer hoops look longer than they are.

**One beam length.** A beam that goes one short length can reach any point on the opposite side of the noodle, but it can not go round and come back. A longer beam would hit its own copies and the shooter's own ship.

**The bend follows the player.** The bend is centred on the player, so you are always on the middle hoop. When you fly through a wall, the hoop that was outside you becomes your hoop. This is the warp that you see as you cross a wall.

</details>

<details>
<summary>Problems to solve later</summary>

- **Split screen.** The bend uses one player position for the whole picture. Couch play needs one bend for each player's view.
- **Long levels.** The copies use a lot of drawing work. The fat noodle draws 25 copies of everything. A wider level needs fewer copies, or simpler far copies.

</details>
