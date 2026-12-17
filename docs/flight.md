---
id: flight
title: Flight
summary: How a ship moves and turns, the afterburner, the pilots, and the views. Ships fly as in Descent, with our own physics.
parent: game
kind: system
code:
  - game/scripts/ship.gd
  - game/scripts/pilot.gd
  - game/scripts/player_pilot.gd
  - game/scripts/bot_pilot.gd
aliases: [Flight]
tags: [system/game/flight]
---
# Flight

A ship moves along three axes and turns around three axes. You fly it with a controller, or with a keyboard and mouse. See [Controls](./controls.md "controls").

The ship flies as the ships in Descent do. It reaches its top speed, 45 m a second, quickly. It stops soon after the pilot lets go, and it does not drift.

## The afterburner

- **Controls:** click the left stick on a controller, in every layout. On the keyboard and mouse: the right mouse button, or Ctrl.
- **Speed:** while it burns, the ship pushes forward to twice its top speed, 90 m a second, and the pilot can still slide. When it stops, momentum carries the extra speed for a moment, and the ship slows back to its top speed.
- **Power:** the afterburner spends the ship's power. See [Power, shields, and colour](./power.md "power").
- **Look and sound:** a flame in the ship's energy colour glows behind it, for every player to see. The pilot's cockpit view widens by 12 degrees. A whoosh plays when it lights, and the engine is louder and higher while it burns.

## Pilots

A pilot gives a ship its thrust, its turn, its fire command, and its colour sweep. A player is one pilot, and the bot is another. Later, a pilot can also be a player on the network.

The bot turns toward its target, keeps a distance, circles slowly, and fires when it points at the target. For how it picks its colour, see [Power, shields, and colour](./power.md "power").

## Views

- D-pad up, or C, goes through four views in turn: curved from the cockpit, curved tracking, flat tracking, and flat from the cockpit. In a level that is not a noodle, it changes between the cockpit and tracking views.
- The tracking view's camera is 4.5 m behind the ship and 3 m above it, and looks at a point 10 m ahead of the ship. So the ship shows low in the picture.
- A dot in the ship's colour marks where a shot at full range ends.
- In the flat view, shots fly straight, so the power ring sits around the dot.
- In the curved view, the power ring sits 15 m out on the line that shots fly, and a thinner ring 60 m out. The line bends like everything else, so the two rings and the dot show how shots curve, and the dot is off centre.
- In the tracking view, the rings are smaller, so that they do not overlap.
- The screenshot tool can still show the whole noodle from outside, as a hoop. The controls no longer can.

<details>
<summary>Why it works this way</summary>

**Our own physics.** The ship does not use Godot physics. Our own code moves it one step at a time, from the thrust and the turn that the pilot asks for. Godot physics does not understand looping space. See [Why Godot](./engine-choice.md "engine-choice") and [The noodle](./noodle.md "noodle").

**Our own hits.** Each ship and drone is a ball for hits, and `game/scripts/space.gd` finds the first ball that a shot meets, across the edges of looping space.

</details>
