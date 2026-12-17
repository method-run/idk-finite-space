---
id: game-setup
title: "11: Game setup"
summary: Settings before and during a game, a true pause, ship stats with handicaps, controller presets, and a start screen that treats every player the same.
parent: milestones
kind: plan
order: 11
tags: [system/milestones/game-setup]
aliases: ["11: Game setup"]
---
# Milestone 11: Game setup

Players can set up a game before it starts, and change it while they play. This helps play tests: with more control over bots, drones, and controllers, a group can test what they want to test.

## Tasks

- [x] Set the number of bots and drones, in the menu and on the command line
- [ ] Set the bots' difficulty
- [ ] Pause the whole game: with one player, when the menu opens; with several, by a vote
- [ ] Give each ship a set of stats, and let each player take a handicap
- [ ] Add controller presets for each player, and a cheat sheet of the controls
- [ ] Rework the start screen, so that every player joins, leaves, and sets up the same way
- [ ] Play it, and tune it

## How it works

### Bots, drones, and difficulty

- The number of bots and the number of drones are settings for everyone, in each player's menu. Left and right change them, and the game changes at once. They also help measure performance, on the Steam Deck too.
- Bots go from 0 to 4. With 0, players can test physics alone, or fly against each other.
- Drones go from the level's own number, which drops as players join, to any number from 0 to 30, which does not drop.
- On the command line, `bots=N` and `drones=N` set them, after `--`.
- The settings last until the game quits. A new level keeps them.
- A bot's difficulty sets its top speed, turn rate, aim, and fire rate. Smarter bots are a different idea, on the Later list.

### Pause

- With one player, opening the menu pauses the whole game.
- With several players, the game pauses when half or more of the players ask for a pause. Until then, a player whose menu is open sees the menu, and the others fly on, as now.
- Player 1 can force a pause, and force the game to go on, so that one player cannot hold up the rest.

### Ship stats and handicaps

- Each ship has a set of stats: speed, momentum, handling, shield strength, tail length, fire rate, fire range, and fire strength.
- A handicap is a weaker set of stats. Players and bots each take a set, so the same stats can later make new kinds of ship.

### Controls

- Each player picks a preset for their controller. Full rebinding of each button comes later, if the presets are not enough.
- A cheat sheet in the menu shows the controls of each player's preset.

### Start screen

- Any player can change the game's settings, such as the level.
- Every player, the first too, joins, leaves, and picks their colour, controls, and ship in the same kind of panel.

## Open questions

- The start screen changes how joining works. Design it before building it.
- What does the pause vote look like on screen?
