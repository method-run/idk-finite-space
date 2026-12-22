---
id: power
title: Power, shields, and colour
summary: One pool of power for the shield, the laser, and the afterburner. The shield is in front of the ship when it does not fire. The afterburner moves the shield to the back and leaves a ribbon of light that ships crash into. Energy has a colour, and shields block by colour.
parent: game
kind: system
code:
  - game/scripts/ship.gd
  - game/scripts/energy.gd
  - game/scripts/bolts.gd
  - game/scripts/ribbons.gd
  - game/scripts/cube_tail.gd
  - game/scripts/drone.gd
  - game/scripts/hue_walls.gd
aliases: [Power, shields, and colour, "Power, shields, and colour"]
tags: [system/game/power]
---
# Power, shields, and colour

The shield, the laser, and the afterburner share the ship's power.

## Power

- The afterburner spends power. A full burn takes 3.75 seconds. The power refills in 4 seconds, after a pause of 0.75 seconds.
- The bolts in flight borrow power. Holding fire borrows all of it in about 1.9 seconds, as long as a bolt flies, and gives it back as fast after the pilot lets go. The laser's full power in flight is its fire rate times how long a bolt flies.
- The shield is the power that is neither spent nor borrowed.
- The laser's range and the shield's strength follow the power that the afterburner has not spent, in the same proportion. So holding fire never shortens the laser.
- With no power, the laser does not fire. While its range is under 30 m, firing sputters: the muzzle glows softly and throws a few sparks of the ship's colour, which go nowhere and do no harm.
- The pilot sees the power as one ring around the crosshair. The full ring is always there, in faint grey. Over it, the power that the bolts in flight borrow shows in the colour of the ship's shots, dim, and the shield in full colour. Power drains clockwise from the top.

## The shield

- When the ship does not fire and does not burn the afterburner, its shield is in front of it. To other players, it is a shell of light in the colour of the ship's shots, over about the front third of the ship.
- Firing takes power from the shield and gives it to the bolts. So, while the pilot holds fire, there is no shield. When the pilot lets go, the shield comes back as the bolts expire.
- A bolt that strikes a ship from inside the shield's cone does no damage, by the share that its colour blocks. The cone points forward, or back while the afterburner burns. Its half angle is 60 degrees for a full shield, and shrinks with the charge. The shield's diameter is as big as its charge. Damage outside it strikes the ship in full.
- The shield, the laser, and the ribbon are one field of energy. The shield is a band on a shell around the ship, measured from the nose. When the afterburner lights, its back edge races to the tail and its front edge follows, so it gathers at the back in about a third of a second. It flows forward the same way when the burn stops. It blocks shots wherever it is, the sides too while it flows. Bands of light flow across it: toward the nose while the ship fires, into the laser, and toward the tail while it burns.

## The afterburner and the ribbon

- Pressing the afterburner first sends the shield to the back. The ship, the pilot's view, and the engine rumble meanwhile. The burn itself starts only once the shield is all the way back. So a tap shorter than that lays no ribbon.
- While it burns, the ship leaves a ribbon of light behind it, as a light cycle leaves a wall. It starts at the rim of the shield at the back.
- Each kind of ship has its own ribbon shape: blades that run out from the ribbon's spine, each at an angle around the ship's long axis. Each blade leaves the ship at the ship's ribbon reach, and fans out to twice that. A strip stands across each blade's outer edge, so that a blade seen edge on still shows as a band.
  - The bots' four-sided shape has three blades, one to each corner of its flat back face.
  - The wedge's ribbon is flat, in the plane of its wings: two blades, out to the left and right, each half the wingspan long. Players and bots no longer fly the wedge; it stays in the code as a placeholder.
  - The tri-hump ship's ribbon has three blades, one along each hump: up, and down to each side. Each is as long as a hump reaches.
  - The cubes ship lays no ribbon. It leaves a cube tail in its place: see below.
- The blades all crash ships and block bolts in the same way. A ribbon with three or four blades is a wall from more sides, but has gaps between its blades.
- The ribbon is at most as long as the power allows. When the afterburner stops, or the power runs out, the ribbon fades away from its tip toward the ship, as fast as it was laid down. It fades out gradually toward its tip.
- Moving forward and tapping the afterburner leaves a dashed wall that wears away from its far end. A ship that burns while it rolls leaves a helix of light. A ship that charges with all its afterburner arrives with no shield and a short laser.

## Colour

- Each ship's energy has one colour: a hue on the colour wheel. Its bolts, shield, flame, and ribbon all have it. The hull keeps the player's colour, so that players can still tell who is who.
- D-pad left and right, or Z and X, sweep the hue around the wheel: once around in 2 seconds. The crosshair and the power ring show the hue.
- A shield blocks a bolt by how close their colours are. Within the same-colour arc, an eighth of the wheel (22.5 degrees either way), it blocks all of it. From there the share falls in a straight line to nothing for the opposite colour.
- So there is more than one way to hurt a ship: from outside its shield, while it fires and its shield is down, or with a colour far from its shield's.

## Crashing into a ribbon

- A ship's hull goes through a ribbon, and takes damage. A ribbon does not deflect a hull.
- A ship's shield is held back by a ribbon, by the share that the ribbon's colour blocks. A ribbon of the shield's colour is a wall: the shield keeps the hull off it. A ribbon of the opposite colour lets the ship straight through. Between, the ribbon bogs the ship down, and the hull takes the share of damage that the shield does not block.
- A ribbon blocks the share of a bolt that its colour blocks. The rest of the bolt goes on. Ribbons also deflect drones.
- Each part of a ribbon keeps the colour that it was laid with, so sweeping the colour while burning lays a rainbow.
- A faded ribbon does all of this less.

## The cubes ship's cube tail

- The cubes ship does not lay a ribbon. While it burns, it leaves a cube tail: a trail of small cubes of light.
- The cubes fill a box around the ship's way. The box has the shape of the ship's big block, but it is bigger: 5.7 m wide and 4.4 m tall. So it is as wide across its diagonal as the first ship's ribbon when it has fanned out. Each cube lines up with the ship as it was when the cube was laid. So a ship that turns or rolls leaves cubes at many angles.
- The cubes do not touch each other. The biggest is half the size of the ship, and the smallest is a sixth. Most are small.
- There are about 0.4 cubes for each metre that the ship flies: few for so much space. So the tail has gaps. A ship that crosses a tail gets through it about one time in seven. A bolt gets through about nineteen times in twenty.
- Each cube keeps the colour that it was laid with. Bands of light flow along the tail, as on a ribbon. The tail fades from its tip, as a ribbon does.
- The cubes follow the ribbon's rules. A hull goes through them, and takes damage once. They hold a shield back by the share that their colour blocks, so the shield keeps the hull off cubes of its colour. A cube that meets a ship's side, where the shield is not, hurts the hull. A bolt that meets a cube loses that share, once for each tail. They push drones aside. Faded cubes do all of this less.
- Online, a joiner makes the same cubes from the points of the tail that the host sends. The host sends nothing more.

## Drones

- A drone is a d20, an icosahedron, that tumbles slowly. Its colour sweeps around the wheel once in 40 seconds.
- When a ship comes within 60 m of a drone's surface, the drone ticks like a Geiger counter, faster as the ship comes nearer. Within 8 m it sounds an alarm, goes silent for half a second, and bursts.
- The ticks and the alarm show in the audio aura: the ticks as a yellow glow that pulses and grows steady as they speed up, and the alarm as an orange glow that lasts until the burst.
- Two bolts at full strength destroy a drone. It pops like a balloon, and bursts too.
- A burst breaks the drone into its 20 faces, which fly out and spin in its last colour, and fade out within 25 m. They hurt ships, and shields block them by colour.
- Ships bounce off drones. A drone is as heavy as it is big, so a ship pushes it only a little.

## The bot's colour

- The bot sweeps its colour at half a player's speed.
- To attack, it moves toward the colour opposite its target's, so that its bolts go through the target's shield.
- To defend, it moves toward the colour of the last bolt, shard, ribbon, or wall that struck it, for 3 seconds after.
- Firing borrows the shield's power, so a bot that fires has little shield to defend with. So it attacks while it fires, and while nothing has struck it lately. Otherwise it defends. Below 40% health, it defends even while it fires.

## Hue walls, for testing

- Walls of light cross the noodle. Each covers the middle half of the noodle's width, and leaves the other half open, so its copies across the noodle never overlap. A quarter of the way around the hoop there is a vertical wall, and 100 m further on a horizontal one: red one way around, and the opposite colour the other way.
- A hue wall is opaque paint, not light: it hides what is behind it. A bright rim marks each open edge. It works as an opaque ribbon of its colour.
- The minimap shows each wall as a panel of its colour.

<details>
<summary>Why it works this way</summary>

**One pool.** Sharing the power makes each choice cost something. A ship that fires has no shield, and a ship that runs has a short laser.

**The shield can be made smaller.** If the shield is too strong in play, we make it smaller.

**The forward and the rear shield start at the same size,** before the laser or the afterburner drains them.

**A cube tail lets ships through sometimes, and bolts most of the time.** A ship is 4 m across, so it needs a big gap: about 4 m of the tail with no cube in its way. With 0.4 cubes a metre, about one crossing in seven finds one, mostly near the edges of the tail. A bolt is a line, so it needs only a small gap where it crosses, and nearly every bolt finds one. So a tail is a risk to fly through, and almost no cover from bolts.

**A cube tail is as wide as a ribbon, in the block's shape.** Its box is as wide across its diagonal as the first ship's ribbon when it has fanned out. So the two are about as hard to fly around. The box keeps the big block's shape, a little wider than tall, so the tail reads as the block's trail. A flat box would be a thin wall that ships fly over or under, and the first ship's ribbon is that already.

**The cubes do not tumble.** Each cube keeps the turn of the block that laid it. So the crashes are exact and cheap to find, and the tail shows how the ship turned. The flowing bands of light give the tail its motion.

</details>
