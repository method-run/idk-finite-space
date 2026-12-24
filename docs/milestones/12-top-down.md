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
- [x] Aim and fire with the arrow keys, as the right stick
- [x] Burn the afterburner the way the ship moves, with its ribbon or cube tail on the plane
- [x] Make ribbons on the plane block ships and shots, as they do in 3D
- [x] Keep bots and drones on the plane, and let bots fight there
- [x] Show what crosses an edge at both edges: ships, shots, shards, and tails
- [x] Refuse the Arena online
- [x] Make cube tails on the plane block ships and shots, as ribbons do there
- [x] Show the health of what a player hits, under it in the shared view
- [x] Add a few asteroids to the Arena. The Arena has no other structures.
- [x] Show each ship's shield clearly from above, in place of the power ring
- [x] Add the Strip: one long, narrow strip, shown as diagonal bands, with portals
- [x] Add asteroids to the Strip, clear of the portals
- [x] Add more top-down levels, of other sizes and shapes
- [x] Add the Gravity well: the Black hole level on one plane, a disc with the hole at its middle and a wall at its edge
- [x] Add Snake, a mode for the top-down levels: ships always fly forward, both sticks steer, and the afterburner lays a tail that destroys any ship that touches it
- [ ] Play it, and tune it: the size of the level, the turn rate, the brake, and how far the right stick is pushed to fire

## How it works

### The level

- The Arena is level 3, after the Noodleverse, the Mine, and the Black hole. Online, a joiner finds the host's level by its number in the list, so a new level goes at the end, and the levels before it keep their numbers.
- The level is one flat plane, 160 m wide and 90 m deep. A ship, a bot, a drone, a shot, a shard, or a ribbon that leaves one edge comes back at the opposite edge.
- Nothing leaves the plane. Ships turn only left and right, with their tops toward the camera. Drones float on the plane, and their shards spray along it.
- The size fits one 16:9 screen at 8 pixels a metre. A ship is about 30 pixels long, a ribbon about 30 to 60 pixels wide, and a drone about 60 pixels wide. A shot crosses the screen in one second. A ship crosses it in 3.5 seconds, or in 1.8 seconds on the afterburner.
- The ships, shields, health, and damage are the ones of the 3D levels. Two things change:
  - Ships turn 5 times faster, so that a ship faces the right stick almost at once. A half turn takes about a third of a second.
  - A shot flies 100 m, a little more than the longest way between two ships across the edges. It keeps its full strength, because every player sees the whole level.
- Players start near the four corners, each facing the middle. Players 1 and 2 start in opposite corners.

### Rocks

- Four rocks sit on the plane: the lumpy rocks of the 3D levels. See [Structures](./9-structures.md "structures"). One is in the middle, one on the middle of the left and right edges, one on the middle of the top and bottom edges, and one on the corners.
- The rocks are halfway between the players' starts. So every player has the same rocks around them, and starts more than 25 m from the nearest rock. The straight way between two players who start in opposite corners goes through a rock, whichever way it crosses the edges.
- A rock on an edge or a corner shows at each side of it, and is solid there too, as everything else that crosses an edge.
- Seen from above, a rock shows its outline. Its solid is that outline, stood up straight. So a ship meets a rock where the rock shows, and a shot stops there.
- A ship slides along a rock and stays on the plane. A ship that flies straight into a rock faster than 25 m/s takes damage, as in 3D.
- Bots do not steer around rocks. They slide along them.
- Drones, and ships that come back, start clear of the rocks.
- There are no other structures in the Arena.

### One shared screen

![4 players in the Arena, with its rocks. Each player's health and kills are in their own corner, and their number is beside their ship. Small bars under the ships and a drone show their health after hits.](../media/top-down-4-players.png)

- A camera straight above the level shows all of it. The camera is orthographic: it shows the plane flat, at one scale everywhere. So a ship near one edge and its copy past the opposite edge line up exactly, and the mouse pointer points at the same place on the plane everywhere.
- A perspective camera shows almost the same picture, but the floor below the plane comes out smaller than the plane. Then the lines of the floor do not meet the edges of the screen, where everything loops. `top-down-perspective` on the command line, after `--`, shows it, to compare.
- What is near one edge shows past the opposite edge too, through the same copies that the noodle uses in 3D. A long ribbon reaches further, so its copies reach 4 levels each way.
- A faint grid far below the plane, with brighter lines on the edges, and faint specks further below, make the floor. On a screen that is not 16:9, the whole level still shows, and the copies past its edges fill the rest.
- Each player's number is beside their ship, in their colour. A dot in the colour of their shots shows where their shot ends: on what it would hit, or past the opposite edge when the shot crosses an edge.
- There is no power ring around the ship. The shield shows the power instead. See below.
- When a player's shot hits a ship, a bot, or a drone, a small bar under it shows its health for 2 seconds. It fades in the last half second. Every player sees it. It is the bar of the 3D levels: 40 by 4 pixels, in the colour of what was hit, on a dark back. Near the bottom of the screen, it shows over what was hit. Hits by bots and drones show no bar.
- Each player's health bar, kills, and status are in their own corner of the screen, as in split screen. A red flash or a sound's blob over one part of the shared screen would cover other players' ships, so they do not show.
- A player's menu opens in their own part of the screen: the whole screen with one player, half with two, and a quarter with three or four. The pause works as in 3D.
- With one player, sounds come from the left or the right of the screen.

### The shield from above

![4 players sit still in a row. Player 1 rests, and a full arc of shield is at its nose. Player 2 fires, so its arc is smaller. Player 3 burns the afterburner, so its arc is at its tail. Player 4 has a quarter of its power, so its arc is very small.](../media/top-down-shields.png)

- In 3D, the shield is a shell around the ship, with bright rims and a faint middle. From straight above, the rims are seen edge on, and the shell is hard to see.
- So in the Arena, the shield is a flat band on the plane of the wings, in place of the shell. It is a bright arc at the shell's reach, 2 m from the middle of a ship of size 1, around the same angles from the nose. Its inner edge fades in toward the ship. The bands of light flow across it, as on the shell.
- So the arc shows the ship's power, and where its shield faces: a third of the way around at the front at rest, smaller while shots are in flight, and at the back while the afterburner burns. See [Power](../power.md "power").
- The 3D levels keep the shell.

### The Strip

![4 players in the Strip. The strip runs down and to the right in wide bands, with narrow striped violet void between them. Two pairs of portals, cyan and pink, and four rocks on the bands' edges sit along it.](../media/strip-4-players.png)

- The Strip is the second top-down level, after the Arena. It is level 4, after the levels that were there before it, so they keep their numbers online. It is local only, as the Arena is.
- The level is one long, narrow strip: 277 m long and 49 m wide, room for 6 or 7 ships side by side. Both ways loop. A ship, a shot, a shard, or a tail that leaves the strip's side edge comes back at the opposite side edge, at the same place along it. The strip's far end joins its start.
- The screen shows the strip turned, so that it runs down and to the right, at about 48°. The screen loops at its own edges too. A ship that leaves the right edge of the screen comes back at the left edge, on the next band down. A ship that leaves the bottom edge comes back at the top, on the next band to the right. So the screen shows the whole strip at once, as about 3 bands.
- The strip crosses one screen width for every two screen heights, so its far end meets its start on the screen too. One screen's loop is 184 m by 103.5 m, a little more than the Arena's 160 by 90. So the bands are 69 m apart: 49 m of strip and 20 m of void.
- The void between the bands is a dim violet, with darker stripes across it, so that it looks unlike the dark floor of the strip. A bright line runs along each band's edge. Nothing flies in the void: a ship at a band's edge goes on at the band's other edge.
- Four rocks sit on the strip's side edge, so each shows at both sides of the strip. Each is behind a player's start, halfway to the portal behind it: about 30 m from the start, and 15 m clear of the portal. The way past a rock is 39 m wide or more.
- The sticks, WASD, and the arrow keys work in screen ways: right on the left stick moves the ship to the right of the screen, whichever way the band runs. The mouse aims at the pointer as the player sees it, over the void too.
- Players start along the middle of the strip, a quarter of its length apart, all facing the same way. Players 1 and 2 start half the strip apart.
- Bots, drones, ships, shots, and tails are as in the Arena.

#### Portals

- Two pairs of portals sit along the strip, cyan and pink. The two portals of a pair are half the strip apart, so a portal saves the longest trip.
- Each portal is a ring of light, black inside, 6 m across: a little larger than a ship. A faint wider ring around it shows it from across the screen.
- A ship that flies into a portal comes out past the other portal of its pair, with the same speed and heading. Its tail is cut at the portal, and a new one starts on the far side. A ship that has just come out does not go straight back.
- Shots and shards stop at a portal's black middle, with a few sparks, whatever their colour.
- Bots do not plan a way through a portal. A bot goes through one only when it flies into it.

#### How it is drawn

- A camera straight above the strip draws all of it, flat, into a picture of its own, with the copies just past each of its edges. Then the view lays that picture down as bands, turned, once for each copy of the screen's loop that shows. So each band shows only the strip, and nothing draws into the void.
- The picture reaches 2 m past the strip's edges, so that the bands meet without seams, and it has 1.25 pixels for each pixel of the screen, so that it stays sharp when turned.

### Two sticks

- Every player has the same two sticks in the Arena. The sticks do not change the player's 3D layout.
- **Left stick: move.** The ship speeds up toward the stick's way, up to its top speed. A small push moves it more slowly.
- **Let the left stick go: brake.** The engines push against the motion, and the ship stops in under a second, in about 17 m. A coast would take 3 seconds and 67 m, more than a third of the screen. A twin-stick player lets go of the stick to stop.
- **Right stick: aim.** The ship turns to face the stick's way. A push past three quarters fires too. A smaller push only aims, so that the player can turn their shield without firing, as firing borrows the shield's power.
- The player's own fire, afterburner, and colour buttons work as in 3D: RB, LB, and the back paddles fire, the left stick's click burns the afterburner, and the D-pad changes the colour, in the Default layout.
- RT fires and LT burns the afterburner too, when the player's layout does not use them for fire, the afterburner, or colour. In the 3D layouts, they move forward and back, which the Arena does not have.
- There is no forward, back, strafe up and down, roll, or look up and down.
- **Keyboard and mouse.** WASD moves, as the left stick. The arrow keys aim and fire, as the right stick pushed far, so the keyboard alone is a twin-stick shooter. Or the ship faces the mouse pointer, after the mouse moves. The left button fires, and Shift or Space burns the afterburner. The player's own keys for fire, afterburner, and colour work too: F, Ctrl, and Z and X, by default. The game does not take the pointer, and the pointer is a cross. Only one player has the keyboard.
- The menu shows these controls.

### The afterburner and tails

![Player 1 burns the afterburner. Their ribbon trails behind them, and crosses the top and bottom edges.](../media/top-down-tail.png)

- The afterburner pushes a ship the way its nose points. So while it burns, the ship turns to the way that the left stick moves it, and its ribbon or cube tail trails behind it. With the left stick let go, the ship burns the way it faces.
- Power, the shield, and the spool are as in 3D. See [Power](../power.md "power").
- A ribbon is flat, so on the plane it is a band along the ship's path. A ship that touches the band is pushed out along the plane, away from the band's middle. A ribbon that blocks the ship's colour is a wall, and one that does not hurts the ship as it passes, as in 3D. A shot that meets the band stops at its edge, by the same rules of colour as in 3D.
- A cube tail is a band on the plane too. It is as wide as the box that its cubes fill: 2.85 m each side of the ship's path, for a ship of size 1. It blocks ships and shots by the same rules as a ribbon. Nothing gets through the gaps between its cubes, but the gaps still show from above.
- A tail runs on across an edge, and comes in at the opposite edge.

![Player 1's cube tail crosses the level. Player 2 has player 1's colour, and its shots stop at the tail's edge. Player 3 has the opposite colour, and its shots go through.](../media/top-down-cube-tail.png)

### Bots and drones

- A bot in the Arena flies as a player does there. It turns to the nearest target, keeps about 25 m away, circles the target, and fires when it points at it. Every other bot circles the other way.
- A skilled bot burns the afterburner to close in on a target more than 45 m away. Its tail then trails behind it.
- Bots sweep their colour to attack and defend, as in 3D.
- Drones float on the plane. A drone that bursts throws its shards along the plane, each at full speed.

### The Gravity well

![2 players slingshot around the black hole. Each burns the afterburner past the hole, a little outside its disk, and the pull bends their ribbons around it.](../media/gravity-well-slingshot.png)

- The Gravity well is the Black hole level on one plane. See [The black hole](../black-hole.md "black-hole"). It is level 5, after the Arena and the Strip, so the levels before it keep their numbers online. It is local only, as the Arena and the Strip are.
- The level is a disc, 90 m in radius, with the black hole at its middle. Its edge is a wall, as the 3D ball's is. A ship that reaches the wall stops there, and loses the speed that takes it out. Shots, shards, and ribbons stop there too. Nothing loops to the other side.
- The hole is the 3D level's hole: the same pull, the same black sphere, and the same accretion disk. Everything is on the disk's plane, so a ship over the disk burns: from 16 m to 31 m from the middle, hottest near the inside. The disk is about 0.6 as wide as in 3D, which runs to 42 m, so ships have more room to slingshot. A ship that stays near the inside burns up in about 1.5 seconds, and counts as no kill, as in 3D. A ship that holds still 72 m out falls into the disk in about 4 seconds.
- A ship that touches the black sphere goes through the wormhole, as in 3D. It comes out 15 m inside the wall, on the side that it was heading for, and heads back toward the hole. A ring in its colour closes into the hole, and another opens where it comes out.
  - Every player shares the picture, so it can not flip. The ship's motion and facing are mirrored, as in 3D, but its picture and controls do not flip.
  - It comes out no faster than a player's top speed, 45 m/s, not the afterburner's 90 m/s of 3D. The disc is small. From 90 m/s, the brakes could not stop the ship before the disk, and it would fall straight back in. From 45 m/s, it stops about 53 m from the hole.
  - While a player's ship is past the point of no return, 18 m from the middle, a ring in their colour shows where they will come out, on the far side of the hole. It is the flat form of the 3D level's view through the hole.
- **Slingshot.** Burn the afterburner toward a point a little outside the disk, and keep the left stick along your way. The pull bends your way around the hole, by about 100 degrees in 2 seconds, and adds about 10 m/s.
- No rocks orbit the hole, and there are no other structures.
- Players start 72 m from the hole, each on a diagonal toward the corner where they start in the Arena, and each facing the hole, as in 3D. Players 1 and 2 start on opposite sides of the hole. Drones float between the disk and the wall, clear of where players start. A ship that comes back starts between 40 m from the hole and the wall.
- A shot flies 190 m, a little more than the disc is wide. Shots bend around the hole as in 3D. Each player's aim dot follows the bend, and stops where the shot ends: on what it hits, at the wall, or in the black sphere.
- Bots keep out of the disk. A bot looks one second ahead, with the hole's pull. When it would come within 40 m of the hole, it moves out, and against its fall. It does not burn the afterburner toward a target past the hole, and it does not fire a shot that passes within 20 m of the hole.

#### How it looks

![4 players circle the hole and fire. The disc's wall is a ring in the grid's rainbow. The hole is black, with a thin bright ring at its edge, and the accretion disk around it.](../media/gravity-well-4-players.png)

- The view shows the whole disc, and 4 m past the wall: 188 m from top to bottom, at about 3.8 pixels a metre on a 1280 by 720 screen. That is about half the Arena's scale, so a ship is about 14 pixels long. Its number, shield arc, and aim dot make it easy to find.
- The 3D hole's picture traces bent light from a camera with perspective, so it does not work from straight above. The view draws the hole flat instead, with the same sizes and colours: a black shadow 16 m in radius, a thin bright ring of light at its edge, and the disk around it, face on. The disk is streaky, turns faster near the inside, and is as bright as it burns.
- The wall is a bright line in the shimmer of the 3D ball's wall: a pale rainbow that slides around it, with a slow wave of brightness. A soft glow spreads from it. The floor's grid and specks stop at the wall, and past it the screen is black.

### Snake

![4 players and a bot play Snake in the Arena. Players 2 and 3 burn their afterburners, and lay white tails. Each corner shows the player's kills, and a bar of afterburner power.](../media/snake-arena-4-players.png)

Snake is a mode for the top-down levels: the Arena, the Strip, and the Gravity well. Each ship always flies forward, and its tail is its only weapon.

#### The setting

![Two players have their menus open in Snake. Player 1 is on Mode. Player 2 picked Classic, so the row shows what to press to start the level again in it. Drones is grey.](../media/snake-menu-2-players.png)

- Mode is a setting for everyone: Classic or Snake. Classic is the default. On the start screen, it is beside the game mode. In each player's menu, it is the first row of the frame for everyone. See [Game setup](./11-game-setup.md "game-setup").
- In the menu, left and right pick a mode, and A starts the level again in it, as Level does. So a new mode starts a new match.
- In a 3D level, the game plays Classic, and Mode in the menu is grey. On the start screen, a press that picks Snake says "Snake plays in the top-down levels".
- The game does not save the setting. It lasts until the game quits. On the command line, `snake` after `--` picks Snake.

#### Flying

- A ship always flies forward, at 30 m/s. No input stops it or slows it.
- Both sticks steer. The ship turns to the way of the stick that is pushed further. So a player can steer with either hand, and a stick that rests does not bend the turn. With neither stick, the ship flies straight on.
- WASD and the arrow keys steer too. So does the mouse, once it moves, until a key or a stick steers again.
- A ship turns at 3.5 radians a second, so a half turn takes about 0.9 seconds. At 30 m/s, it turns in a circle about 17 m across, and while it burns, about 29 m across.
- The afterburner inputs are the same as in Classic: the afterburner inputs of the player's layout, the left trigger when the layout leaves it free, and Shift or Space. The afterburner speeds the ship up to 50 m/s, and lays its tail. It lights at once, as there is no shield to move to the back first.
- A full afterburner burns for 15 seconds, 4 times as long as in Classic. It refills as in Classic, after the burn stops. The bar in the player's corner shows its power, in place of health.
- No ship has a laser or a shield. Fire, the right trigger, and the colour inputs do nothing. A right stick pushed far steers, and does not fire.

#### Tails

- Every tail is white, the same for every ship. Its light and shade make it a silver band with a white line down it. White shows on the dark floor of each level, and it is unlike any player's colour, the Strip's bands, and the hole's disk.
- A ship lays a tail only while its afterburner burns. The tail keeps the last 6 seconds of the burn: 300 m at most. While a ship burns longer, the far end of its tail fades as the ship lays more, so the tail follows the ship as a snake's does. When the burn stops, the tail fades from its far end, as in Classic.
- A tail destroys any ship that touches it at once: a ribbon and a cube tail alike. Nothing pushes a ship back out, as no ship has a shield. The tail's ship gets the kill.
- A ship's own tail destroys it too, and that is no one's kill. But a ship never touches the part of its own tail that it laid in the last 0.4 seconds, as in Classic: about 20 m at burn speed, right behind it. So a ship that burns straight on, or turns, is safe from its new tail.

#### The levels

- A rock does no harm. It deflects a ship, as a mirror does light: the ship comes off as fast as it went in, and turns to face its new way. The user chose this after a play test. The wall only stops a ship.
- In the Gravity well, the accretion disk does no harm. A ship flies over it, and can reach the black sphere and its wormhole. The pull works as in Classic.
- The Strip's portals work as in Classic.
- Snake has no drones, as no ship shoots. In the menu, Drones is grey and says "None in Snake".
- Players start where they start in Classic. Each faces around the middle of the level, not toward it, as the Arena has a rock at its middle and the Gravity well its hole. In the Strip, each faces along the strip, as in Classic.
- A ship that comes back starts at least 30 m from every tail, when it finds such a place, and the furthest from the other ships of those places. It faces the way with the most room, as it starts to fly at once.
- The win rules are as in Classic.

#### Bots

- Every bot flies with a player's numbers. Its difficulty changes only how it plays: how far ahead it looks, how often, how far it attacks from, and how much power it keeps.
- A bot looks ahead along the path that its ship would fly: a turn as tight as the ship turns, then straight on, with the hole's pull. It steers clear of tails, rocks, and the wall. It also keeps out of the way of other ships: a tail lies there when they burn. It crosses another ship's way only where it gets there well before that ship.
- Near a target, a bot heads for a point ahead of the target that it can reach well before the target does, and burns, so that its tail crosses the target's way.
- With no target near, a bot wanders. In the Gravity well, it goes around the hole, and every other bot goes the other way, so bots meet.
- In the tests, 3 bots at Medium live about 90 seconds each, on average, in the Arena, and burn about 30% of the time. In longer runs of 4 bots at Medium, a bot lives about 80 seconds in the Arena, 60 seconds in the Strip, and 50 seconds in the Gravity well. Most die on a tail.

### Online

- The Arena, the Strip, and the Gravity well are local only. Their players share one screen, which online play does not have.
- A host on the command line starts in the level that was chosen last. In a top-down level, it says "This level is local only", and does not host.

### Tools

- The screenshot tool has options 52 to 56, 61, and 62 for a top-down level, the Arena or the Strip, with scripted sticks: players who circle and fire, the afterburner's tail, shots and a tail that cross an edge, bots that fight, a drone that bursts near an edge, the shields of players who rest, fire, and burn, and shots on a cube tail. See the top of game/tools/screenshot.gd.
- The frame timing tool takes the level as its fifth argument. In the Arena, it times 4 players who circle and burn the afterburner, 4 bots at the hardest difficulty, and 6 drones.
- In the Gravity well, the screenshot tool's top-down options put their ships where the disc has room: in 52, the players circle the hole. Option 64 shows each player slingshot around the hole. Option 65 shows a pass through the wormhole, with the rings at the hole and at the wall, and the ring of a player past the point of no return.
- The screenshot tool's options 66 to 68 are for Snake. 66 plays Snake in a top-down level: a Snake bot's brain moves each player's sticks. 67 opens every player's menu on Mode. 68 shows the start screen with Snake picked.
