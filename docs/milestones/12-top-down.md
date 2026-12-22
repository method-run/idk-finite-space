---
id: top-down
title: "12: Top-down arena"
summary: A small level on one plane, which every player sees from straight above on one shared screen. Twin-stick controls, with the afterburner's tail as a snake's body, in space that loops at the edges of the screen.
parent: milestones
kind: plan
order: 12
tags: [system/milestones/top-down]
aliases: ["12: Top-down arena"]
---
# Milestone 12: Top-down arena

The first top-down level is the Arena. It mixes snake and twin-stick shooting. Every player sees the whole level at once, from straight above, on one shared screen. Space loops at the edges of the screen, as in Asteroids. The ships, ribbons, cube tails, bolts, bots, and drones are the ones of the 3D levels, so the Arena looks like a 3D level seen from above.

## Tasks

- [x] Add the Arena: one plane that loops at the edges of one screen
- [x] Show the whole level from straight above, on one screen that every player shares
- [x] Show each player's HUD in their own corner, and their menu in their own part of the screen
- [x] Fly with two sticks: the left stick moves, and the right stick aims and fires
- [x] Fly with the keyboard and mouse: WASD moves, the mouse aims, and the left button fires
- [x] Burn the afterburner the way the ship moves, with its ribbon or cube tail on the plane
- [x] Make ribbons on the plane block ships and shots, as they do in 3D
- [x] Keep bots and drones on the plane, and let bots fight there
- [x] Show what crosses an edge at both edges: ships, shots, shards, and tails
- [x] Refuse the Arena online
- [ ] Let cube tails stop shots on the plane as ribbons do. Now only the cubes that cross the plane stop a shot.
- [ ] Show the health of what a player hits, under it in the shared view
- [ ] Add asteroids and structures to the Arena
- [ ] Add more top-down levels, of other sizes and shapes
- [ ] Play it, and tune it: the size of the level, the turn rate, the brake, and how far the right stick is pushed to fire

## How it works

### The level

- The Arena is the last level in the list, after the Noodleverse, the Mine, and the Black hole. Online, a joiner finds the host's level by its number in the list, so the levels before it keep their numbers.
- The level is one flat plane, 160 m wide and 90 m deep. A ship, a bot, a drone, a shot, a shard, or a ribbon that leaves one edge comes back at the opposite edge.
- Nothing leaves the plane. Ships turn only left and right, with their tops toward the camera. Drones float on the plane, and their shards spray along it.
- The size fits one 16:9 screen at 8 pixels a metre. A ship is about 30 pixels long, a ribbon about 30 to 60 pixels wide, and a drone about 60 pixels wide. A shot crosses the screen in one second. A ship crosses it in 3.5 seconds, or in 1.8 seconds on the afterburner.
- The ships, shields, health, and damage are the ones of the 3D levels. Two things change:
  - Ships turn 5 times faster, so that a ship faces the right stick almost at once. A half turn takes about a third of a second.
  - A shot flies 100 m, a little more than the longest way between two ships across the edges. It keeps its full strength, because every player sees the whole level.
- Players start near the four corners, each facing the middle. Players 1 and 2 start in opposite corners.

### One shared screen

![4 players in the Arena. Each player's health and kills are in their own corner. A ring in their colour, with their number, is around each ship.](../media/top-down-4-players.png)

- A camera straight above the level shows all of it. The camera is orthographic: it shows the plane flat, at one scale everywhere. So a ship near one edge and its copy past the opposite edge line up exactly, and the mouse pointer points at the same place on the plane everywhere.
- A perspective camera shows almost the same picture, but the floor below the plane comes out smaller than the plane. Then the lines of the floor do not meet the edges of the screen, where everything loops. `top-down-perspective` on the command line, after `--`, shows it, to compare.
- What is near one edge shows past the opposite edge too, through the same copies that the noodle uses in 3D. A long ribbon reaches further, so its copies reach 4 levels each way.
- A faint grid far below the plane, with brighter lines on the edges, and faint specks further below, make the floor. On a screen that is not 16:9, the whole level still shows, and the copies past its edges fill the rest.
- Each player's power ring is around their ship, with their number beside it. A dot in their colour shows where their shot ends: on what it would hit, or past the opposite edge when the shot crosses an edge.
- Each player's health bar, kills, and status are in their own corner of the screen, as in split screen. A red flash or a sound's blob over one part of the shared screen would cover other players' ships, so they do not show.
- A player's menu opens in their own part of the screen: the whole screen with one player, half with two, and a quarter with three or four. The pause works as in 3D.
- With one player, sounds come from the left or the right of the screen.

### Two sticks

- Every player has the same two sticks in the Arena. The sticks do not change the player's 3D layout.
- **Left stick: move.** The ship speeds up toward the stick's way, up to its top speed. A small push moves it more slowly.
- **Let the left stick go: brake.** The engines push against the motion, and the ship stops in under a second, in about 17 m. A coast would take 3 seconds and 67 m, more than a third of the screen. A twin-stick player lets go of the stick to stop.
- **Right stick: aim.** The ship turns to face the stick's way. A push past three quarters fires too. A smaller push only aims, so that the player can turn their shield without firing, as firing borrows the shield's power.
- The player's own fire, afterburner, and colour buttons work as in 3D: RB, LB, and the back paddles fire, the left stick's click burns the afterburner, and the D-pad changes the colour, in the Default layout.
- RT fires and LT burns the afterburner too, when the player's layout does not use them for fire, the afterburner, or colour. In the 3D layouts, they move forward and back, which the Arena does not have.
- There is no forward, back, strafe up and down, roll, or look up and down.
- **Keyboard and mouse.** WASD moves. The ship faces the mouse pointer, after the mouse moves. The left button fires, and Shift or Space burns the afterburner. The player's own keys for fire, afterburner, and colour work too: F, Ctrl, and Z and X, by default. The game does not take the pointer, and the pointer is a cross. Only one player has the keyboard.
- The menu shows these controls.

### The afterburner and tails

![Player 1 burns the afterburner. Their ribbon trails behind them, and crosses the top and bottom edges.](../media/top-down-tail.png)

- The afterburner pushes a ship the way its nose points. So while it burns, the ship turns to the way that the left stick moves it, and its ribbon or cube tail trails behind it. With the left stick let go, the ship burns the way it faces.
- Power, the shield, and the spool are as in 3D. See [Power](../power.md "power").
- A ribbon is flat, so on the plane it is a band along the ship's path. A ship that touches the band is pushed out along the plane, away from the band's middle. A ribbon that blocks the ship's colour is a wall, and one that does not hurts the ship as it passes, as in 3D. A shot that meets the band stops at its edge, by the same rules of colour as in 3D.
- A tail runs on across an edge, and comes in at the opposite edge.

### Bots and drones

- A bot in the Arena flies as a player does there. It turns to the nearest target, keeps about 25 m away, circles the target, and fires when it points at it. Every other bot circles the other way.
- A skilled bot burns the afterburner to close in on a target more than 45 m away. Its tail then trails behind it.
- Bots sweep their colour to attack and defend, as in 3D.
- Drones float on the plane. A drone that bursts throws its shards along the plane, each at full speed.

### Online

- The Arena is local only. Its players share one screen, which online play does not have.
- A host on the command line starts in the level that was chosen last. In the Arena, it says "This level is local only", and does not host.

### Tools

- The screenshot tool has options 52 to 56 for a top-down level, with scripted sticks: players who circle and fire, the afterburner's tail, shots and a tail that cross an edge, bots that fight, and a drone that bursts near an edge. See the top of game/tools/screenshot.gd.
- The frame timing tool takes the level as its fifth argument. In the Arena, it times 4 players who circle and burn the afterburner, 4 bots at the hardest difficulty, and 6 drones.
