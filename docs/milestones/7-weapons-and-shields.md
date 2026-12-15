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
◐ 90% (10/11)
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

### Crashing into a ribbon

- An opaque ribbon cannot be passed. Striking it does a lot of damage.
- A faded ribbon does less damage, and slows the ship less, as bolts do less damage far away.
- Later, the hue of light will change damage and what shields block (see [Later](./later.md)). The faded parts of ribbons will matter more then.

## Decisions

- **What the shield blocks:** all damage that strikes it. A shield shrinks as it drains: its diameter is as big as its charge. Damage outside it strikes the ship in full. If the shield is too strong in play, we make it smaller.
- **The rear shield:** the forward and the rear shield start at the same diameter, before the laser or the afterburner drains them.
- **The shortest laser:** none. With no power, the laser does not fire.
- **Ribbons and other things:** ribbons stop bolts, damage the bot and players who crash into them, and deflect drones.
- **The ribbon's width:** as wide as the ship's wings where it leaves the ship, and it fans out to twice that, as space is big.
- **The pilot's view:** one power ring around the crosshair, in place of the old stamina bar in the corner. The full ring is always there, in faint grey. Over it, the power that the bolts in flight borrow shows in the colour of the ship's shots, dim, and the shield in full colour. Power drains clockwise from the top.

## How it is built

- **One pool of power,** which was called stamina before. The afterburner spends it: a full burn takes 2.5 seconds, and it refills in 4 seconds after a pause of 0.75 seconds. The bolts in flight borrow it: holding fire borrows all of it in about 1.9 seconds, as long as a bolt flies, and gives it back as fast after the pilot lets go. The shield is the power that is neither spent nor borrowed. The laser's range follows the power not spent, so holding fire never shortens it. The laser's full power in flight is its fire rate times how long a bolt flies.
- **Blocking:** a bolt that strikes a ship from inside the shield's cone does no damage. The cone points forward, or back while the afterburner burns. Its half angle is 60 degrees for a full shield, and shrinks with the charge.
- **One field of energy:** the shield is a band on a shell around the ship, measured from the nose. When the afterburner lights, its back edge races to the tail and its front edge follows, so it stretches along the sides and gathers at the back, in about a third of a second. It flows forward the same way when the burn stops. It blocks shots wherever it is, the sides too while it flows. Bands of light flow across it: toward the nose while the ship fires, into the laser, and toward the tail while it burns. The ribbon starts at the rim of the shield at the back, which is about as wide as the wings, and carries the bands on, away from the ship.
- **Spooling up:** pressing the afterburner first sends the shield to the back, in about a third of a second, a little slower than it flows forward. The ship rumbles meanwhile, and so does the pilot's view and the engine. The burn itself, with its speed, flame, ribbon, and use of power, starts only once the shield is all the way back. So a tap shorter than that lays no ribbon.
- **The ribbon's look:** it is flat, but a strip stands across each long edge, so that a ribbon seen edge on still shows as a band.
- **The ribbon** is a strip of light, laid down each step from the ship's wing tips. It keeps how bright each part of it is. Ships, drones, and bolts check it each step.
