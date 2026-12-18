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
- [x] Set the bots' difficulty
- [x] Pause the whole game when half or more of the players have their menu open
- [x] Pause by majority instead, and let player 1 override: their menu alone pauses, and their Resume closes every menu
- [x] Give each ship a set of stats, and let each player take a handicap
- [>] Add more stats: momentum, shield strength, tail length, fire rate, and fire range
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
- The bots' difficulty has five steps, from Easiest to Hardest, for everyone. Each step brings the bot's ship closer to a player's:

  | | Easiest | Hardest, the same as a player |
  |---|---|---|
  | Size | 2.5, an easy target | 1 |
  | Top speed | 18 m/s | 45 m/s |
  | Turn rate | 1.2 | 2.5 |
  | Damage | 0.05 a second of fire | 1.0, grown by the same factor at each step |
  | Colour sweep | half a player's | a player's |
  | Afterburner | never | to close in on a far target |

- A bot's aim wanders, so it misses some shots, the hardest too: about 3.5 degrees off at Easiest, and about 1 degree at Hardest. Bots also do not lead their shots. Their tactics stay simple: turn toward the nearest player, keep a distance, circle, and fire.
- A change of difficulty takes effect at once: the bots start again with their new ships.
- Smarter bots are a different idea, on the Later list.
- Another setting for everyone makes bots attack the nearest ship, other bots too, not only players. With players away, bots fight each other, which helps test the bots.

### Pause

- The game stops while most of the players have their menu open: with one player, when the menu opens; with 2 players, when both have it open; with 4 players, when 3 have it open. Start opens the menu.
- Player 1 overrides the vote. Their menu alone pauses the game. Their Resume, "Resume for everyone", closes every menu, so the game goes on. Online play uses the same rule, with the host's first player as player 1.
- While the game stops, nothing moves, and the engines go quiet.
- Each player's screen shows how many menus are open, and how many it takes to pause.
- While the game stops, a player whose menu is closed sees their own ship from outside. Their sticks turn the camera around it. When the game goes on, their own view comes back.

### Ship stats and handicaps

- Each ship has a set of stats: size, top speed, turn rate, damage, and toughness. Damage to a ship is divided by its toughness. A player's ship, a bot at each difficulty, and a handicap are each a set. Later, more stats join the set, and new kinds of ship are new sets.
- Each player sets their own handicap in their menu, in 5 steps. Each step gives 25% more health and firepower, up to twice as much. The health bar looks the same, but drains more slowly.

### Controls

- Each player picks a preset for their controller. Full rebinding of each button comes later, if the presets are not enough.
- A cheat sheet in the menu shows the controls of each player's preset.

### Start screen

- Any player can change the game's settings, such as the level.
- Every player, the first too, joins, leaves, and picks their colour, controls, and ship in the same kind of panel.
- Player 1 can play on the keyboard while a controller joins as player 2. Today the first controller always goes to player 1, so one keyboard and one controller cannot be two players.

## Open questions

- The start screen changes how joining works. Design it before building it.
