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
○ 0% (0/10)
<!-- idk-plans:progress:end -->

## Tasks

- [ ] Show a forward shield: a shell of light in the colour of the ship's shots, over the front third of the ship
- [ ] Show the shield to the pilot in the cockpit view without covering the view
- [ ] Take the power of bolts in flight from the shield, and give it back as they expire
- [ ] Move the shield to the back of the ship while the afterburner burns
- [ ] Leave a ribbon of light behind the ship while the afterburner burns
- [ ] Fade the ribbon from its tip toward the ship after the afterburner stops
- [ ] Crash ships into ribbons: an opaque ribbon stops a ship and does a lot of damage, and a faded one less
- [ ] Reduce the laser's range and the shield's strength while stamina is not full
- [ ] Answer the open questions below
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
- The shield drains as the stamina does. It is empty when the stamina is empty.
- The ribbon is at most as long as the stamina allows.

When the afterburner stops, or the stamina runs out:

- The ribbon fades away from its tip toward the ship, as fast as it was laid down.
- A ribbon fades out gradually toward its tip. It does not go from full to nothing at once.

While the stamina is not full, the laser's range and the shield's strength are smaller, in the same proportion.

### What happens in play

- Moving forward and tapping the afterburner leaves a dashed wall that wears away from its far end.
- A ship that charges an enemy with all its afterburner arrives with no shield and a short laser.
- A ship that burns while it rolls leaves a helix of light.

### Crashing into a ribbon

- An opaque ribbon cannot be passed. Striking it does a lot of damage.
- A faded ribbon does less damage, and slows the ship less, as bolts do less damage far away.
- Later, the hue of light will change damage and what shields block (see [Later](./later.md)). The faded parts of ribbons will matter more then.

## Open questions

- **What the shield blocks:** does a full shield block all damage from the front? Do hits drain it, or only the laser and the afterburner?
- **The rear shield:** is it the same size and strength as the forward shield?
- **The shortest laser:** with no stamina, is there a smallest laser range, so that a ship can still fire a little?
- **The ribbon and other things:** do ribbons stop bolts? Do drones and the bot crash into them?
- **The ribbon's width:** as wide as the ship's wings?
- **The pilot's view of the shield:** ideas are a faint tint at the edges of the cockpit view, a thin arc at the bottom of the screen, or a shield bar next to the health and stamina bars.
