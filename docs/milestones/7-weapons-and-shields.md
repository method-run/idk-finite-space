---
id: weapons-and-shields
title: "7: Weapons and shields"
summary: One pool of power for the shield, the laser, and the afterburner. The shield is in front of the ship when it does not fire. The afterburner moves the shield to the back and leaves a ribbon of light that ships crash into.
parent: milestones
kind: plan
order: 7
tags: [system/milestones/weapons-and-shields]
aliases: ["7: Weapons and shields"]
---
# Milestone 7: Weapons and shields

<!-- idk-plans:progress:start (generated) -->
◐ 93% (15/16)
<!-- idk-plans:progress:end -->

## Tasks

- [x] Show a forward shield: a shell of light in the colour of the ship's shots, over the front third of the ship
- [x] Show the power to the pilot as one ring around the crosshair, and remove the stamina bar
- [x] Take the power of bolts in flight from the shield, and give it back as they expire
- [x] Move the shield to the back of the ship while the afterburner burns
- [x] Leave a ribbon of light behind the ship while the afterburner burns
- [x] Fade the ribbon from its tip toward the ship after the afterburner stops
- [x] Crash ships into ribbons: an opaque ribbon stops a ship and does a lot of damage, and a faded one less
- [x] Reduce the laser's range and the shield's strength while power is not full
- [x] Answer the open questions
- [x] Show the shield, the laser, and the ribbon as one field: the shield flows between the front and the back, and bands of light flow from it into the laser and the ribbon
- [x] Give energy colours: each ship's bolts, shield, flame, and ribbon have one hue, which the pilot sweeps with the D-pad, and shields and ribbons block light by how close its colour is
- [x] Give drones colours that sweep slowly, a Geiger counter's ticks as ships come near, a burst of shards, few hit points, and bumps that bounce ships
- [x] Add two hue walls across the noodle, with holes, to test ribbons of a colour
- [x] Replace the outside view with a tracking view, above and behind the ship, and let D-pad up go through the curved and flat, cockpit and tracking views
- [x] Show where shots go: a dot where a full-range shot ends; in the flat view the power ring around it; in the curved view the power ring 15 m out and a thinner ring 60 m out
- [ ] Play it, and tune it

## How it works

The shield, the laser, and the afterburner share the ship's power.

### The forward shield and the laser

- When the ship does not fire and does not burn the afterburner, its shield is in front of it.
- To other players, the shield is a shell of light in the colour of the ship's shots. It covers about the front third of the ship, not a full half sphere.
- Firing takes power from the shield and gives it to the bolts. The shield loses the share of the laser's full power that is in flight at the moment.
- So, while the pilot holds fire, there is no shield. When the pilot lets go, the shield comes back as the bolts expire. When the last bolt is gone, the shield is full again.
- The shield drains as fast as the ship fires, and comes back as fast as its line of bolts expires.

### The afterburner, the rear shield, and the ribbon

While the afterburner burns:

- The shield moves from the front of the ship to the back.
- The ship leaves a ribbon of light behind it, flat in the plane of its wings, as a light cycle leaves a wall. Other ships, and the ship itself, crash into the ribbon.
- The shield drains as the power does. It is empty when the power is empty.
- The ribbon is at most as long as the power allows.

When the afterburner stops, or the power runs out:

- The ribbon fades away from its tip toward the ship, as fast as it was laid down.
- A ribbon fades out gradually toward its tip. It does not go from full to nothing at once.

While the afterburner has spent power, the laser's range and the shield's strength are smaller, in the same proportion. Power that bolts borrow takes from the shield only.

### What happens in play

- Moving forward and tapping the afterburner leaves a dashed wall that wears away from its far end.
- A ship that charges an enemy with all its afterburner arrives with no shield and a short laser.
- A ship that burns while it rolls leaves a helix of light.

### The colour of energy

- Each ship's energy has one colour: a hue on the colour wheel. Its bolts, shield, flame, and ribbon all have it. The hull keeps the player's colour, so that players can still tell who is who.
- D-pad left and right, or Z and X, sweep the hue around the wheel: once around in 2 seconds, so half a second takes it a quarter of the way.
- The crosshair and the power ring show the hue.
- A shield blocks a bolt by how close their colours are. Within the same-colour arc, an eighth of the wheel (45 degrees, so 22.5 degrees either way), it blocks all of it. From there the share falls in a straight line to nothing for the opposite colour.
- So there is more than one way to hurt a ship: from outside its shield, while it fires and its shield is down, or with a colour far from its shield's.

### Crashing into a ribbon

- A ship's hull goes through a ribbon, and takes damage. A ribbon does not deflect a hull.
- A ship's shield is held back by a ribbon, by the share that the ribbon's colour blocks. A ribbon of the shield's colour is a wall: the shield keeps the hull off it. A ribbon of the opposite colour lets the ship straight through. Between, the ribbon bogs the ship down, and the hull takes the share of damage that the shield does not block.
- A ribbon blocks the share of a bolt that its colour blocks. The rest of the bolt goes on.
- Each part of a ribbon keeps the colour that it was laid with, so sweeping the colour while burning lays a rainbow.
- A faded ribbon does all of this less.

### Drones

- A drone's colour sweeps slowly around the wheel, once in 40 seconds.
- When a ship comes within 60 m of a drone's surface, the drone ticks like a Geiger counter, faster as the ship comes nearer. Within 8 m it dings, goes silent for half a second, and bursts. At full speed, a ship crosses 60 m in 2 s, so the ticks have time to build.
- The ticks and the ding show in the audio aura: the ticks as a yellow glow that pulses and grows steady as they speed up, and the ding as an orange glow that lasts until the burst.
- Shots destroy a drone in two bolts at full strength. It pops like a balloon, and bursts too.
- A drone is a d20, an icosahedron, that tumbles slowly. A burst breaks it into its 20 faces, which fly out and spin in its last colour, and fade out within 25 m. They hurt ships, and shields block them by colour.
- Ships bounce off drones. A drone is as heavy as it is big, so a ship pushes it only a little.

### A laser with no range

- While the laser's range is under 30 m, because the afterburner has spent the power, firing sputters: the muzzle glows softly and throws a few sparks of the ship's colour, which go nowhere and do no harm.

### The bot's colour

- The bot sweeps its colour at half a player's speed: once around the wheel in 4 seconds.
- To attack, it moves toward the colour opposite its target's, so that its bolts go through the target's shield.
- To defend, it moves toward the colour of the last bolt, shard, ribbon, or wall that struck it, for 3 seconds after.
- Firing borrows the shield's power, so a bot that fires has little shield to defend with. So it attacks while it fires, and while nothing has struck it lately. Otherwise it defends. Below 40% health, it defends even while it fires.

### Hue walls, for testing

- Walls of light cross the noodle. Each covers the middle half of the noodle's width, and leaves the other half open, so its copies across the noodle never overlap. A quarter of the way around the hoop there is a vertical wall, and 100 m further on a horizontal one: red one way around, and the opposite colour the other way.
- The wall is opaque paint, not light: it hides what is behind it. A bright rim marks each open edge.
- The minimap shows each wall as a panel of its colour.
- A hue wall works as an opaque ribbon of its colour.

### Views

- D-pad up, or C, goes through four views in turn: curved from the cockpit, curved tracking, flat tracking, and flat from the cockpit. In open space, it changes between the cockpit and tracking views.
- The tracking view's camera is 4.5 m behind the ship and 1.6 m above it, and looks the way the ship faces. So the ship shows low in the picture, close up.
- The outside view that showed the whole hoop is gone from the controls. The Y button and Tab no longer do anything. The screenshot tool still uses it.
- A dot in the ship's colour marks where a shot at full range ends. It replaces the old "+" crosshair.
- In the flat view, shots fly straight, so the power ring sits around the dot.
- In the curved view, the power ring sits 15 m out on the line that shots fly, and a thinner ring 60 m out. The line bends like everything else, so the two rings and the dot show how shots curve, and the dot is off centre.
- In the tracking view, the rings are smaller, so that they do not overlap.

## Decisions

- **What the shield blocks:** all damage that strikes it. A shield shrinks as it drains: its diameter is as big as its charge. Damage outside it strikes the ship in full. If the shield is too strong in play, we make it smaller.
- **The rear shield:** the forward and the rear shield start at the same diameter, before the laser or the afterburner drains them.
- **The shortest laser:** none. With no power, the laser does not fire.
- **Ribbons and other things:** ribbons block bolts by colour, damage the bot and players who crash into them, and deflect drones.
- **Colour:** the same-colour arc is 45 degrees, an eighth of the wheel. Holding the D-pad sweeps the colour once around in 2 seconds. Ribbons block bolts by the shield's colour rule.
- **The ribbon's width:** as wide as the ship's wings where it leaves the ship, and it fans out to twice that, as space is big.
- **The pilot's view:** one power ring around the crosshair, in place of the old stamina bar in the corner. The full ring is always there, in faint grey. Over it, the power that the bolts in flight borrow shows in the colour of the ship's shots, dim, and the shield in full colour. Power drains clockwise from the top.

## How it is built

- **One pool of power,** which was called stamina before. The afterburner spends it: a full burn takes 3.75 seconds, and it refills in 4 seconds after a pause of 0.75 seconds. The bolts in flight borrow it: holding fire borrows all of it in about 1.9 seconds, as long as a bolt flies, and gives it back as fast after the pilot lets go. The shield is the power that is neither spent nor borrowed. The laser's range follows the power not spent, so holding fire never shortens it. The laser's full power in flight is its fire rate times how long a bolt flies.
- **Blocking:** a bolt that strikes a ship from inside the shield's cone does no damage. The cone points forward, or back while the afterburner burns. Its half angle is 60 degrees for a full shield, and shrinks with the charge.
- **One field of energy:** the shield is a band on a shell around the ship, measured from the nose. When the afterburner lights, its back edge races to the tail and its front edge follows, so it stretches along the sides and gathers at the back, in about a third of a second. It flows forward the same way when the burn stops. It blocks shots wherever it is, the sides too while it flows. Bands of light flow across it: toward the nose while the ship fires, into the laser, and toward the tail while it burns. The ribbon starts at the rim of the shield at the back, which is about as wide as the wings, and carries the bands on, away from the ship.
- **Spooling up:** pressing the afterburner first sends the shield to the back, in about a third of a second, a little slower than it flows forward. The ship rumbles meanwhile, and so does the pilot's view and the engine. The burn itself, with its speed, flame, ribbon, and use of power, starts only once the shield is all the way back. So a tap shorter than that lays no ribbon.
- **The ribbon's look:** it is flat, but a strip stands across each long edge, so that a ribbon seen edge on still shows as a band.
- **The ribbon** is a strip of light, laid down each step from the ship's wing tips. It keeps how bright each part of it is. Ships, drones, and bolts check it each step.
