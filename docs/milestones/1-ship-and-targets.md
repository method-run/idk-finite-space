---
id: ship-and-targets
title: "1: A ship and targets"
summary: You fly a ship with a controller, fire a straight beam, and shoot at target drones and a simple bot pilot.
parent: milestones
kind: plan
order: 1
aliases: ["1: A ship and targets"]
tags: [system/milestones/ship-and-targets]
---
# Milestone 1: A ship and targets

<!-- idk-plans:progress:start (generated) -->
◐ 60% (6/10)
<!-- idk-plans:progress:end -->

You fly a ship with a controller in open space. The ship moves and turns freely in every direction. You fire a straight beam at target drones and at a simple bot pilot.

This milestone gives you things to look at and shoot at. Without them, you can not see what looping space does in [milestone 2](./2-looping-sandbox.md "looping-sandbox").

## Tasks

- [x] Install Godot 4.8, and create the project in `game/`
- [/] Move the ship along three axes and turn it around three axes with a controller. The code is written. It needs a test flight with a real controller.
- [/] Fly the ship with keyboard and mouse, for tests without a controller. The code is written. It needs a test flight.
- [x] Show fixed points in space, such as dust or a grid, so that you can see your own motion
- [x] Fire a straight beam from the ship
- [x] Place target drones, and show when the beam hits one
- [x] Add a bot pilot that flies its own ship and turns toward you
- [x] Give the controller two layouts, with the button names of Xbox, PlayStation, Nintendo, and Steam Deck controllers
- [ ] Choose the default controller layout after a test flight
- [ ] Tune the speed and the turn rate of the ship until the flight feels right

## Controls

See [Controls](../controls.md "controls"). There are two controller layouts, and the View button changes between them.

<details>
<summary>How it works</summary>

The ship does not use Godot physics. Our own code moves it one step at a time, from the thrust and the turn that the pilot asks for. Milestone 2 needs this, because Godot physics does not understand looping space. See [Why Godot](../engine-choice.md "engine-choice").

The ship flies like the ships in Descent. It reaches its top speed quickly, and it stops soon after the pilot lets go. It does not drift.

A beam hit is our own math too. Each ship and drone is a ball for hits, and `game/scripts/space.gd` finds the first ball that the beam meets. Milestone 2 changes only that file to make beams cross the edges.

A pilot is anything that gives a ship its thrust, its turn, and its fire command. The controller is one pilot, and the bot is another. Later, a pilot can also be a player on the network.

</details>
