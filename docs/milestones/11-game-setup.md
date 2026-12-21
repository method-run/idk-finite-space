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
- [x] Let player 1 override the pause: their menu alone pauses, and their Resume closes every menu
- [x] Give each ship a set of stats, and let each player take a handicap
- [>] Add more stats: momentum, shield strength, tail length, fire rate, and fire range
- [x] Give each player their own controller layout: three starter layouts, inverted look, saved for each kind of controller
- [x] Show a diagram of the controller with the player's layout, in the menu and after a controller joins
- [x] Change single buttons and pairs on the diagram, with Restore defaults
- [x] Add a Keyboard tab: change keys, mouse movement, and the mouse wheel for each action
- [ ] Let two players share one keyboard, or one keyboard and one mouse
- [x] Win a game: first to a number of kills, or a number of lives with the last ship standing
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

- The game stops while half or more of the players have their menu open: with one player, when the menu opens; with 3 players, when 2 have it open. Start opens the menu.
- Player 1 overrides the vote. Their menu alone pauses the game. Their Resume, "Resume for everyone", closes every menu, so the game goes on. Online play uses the same rule, with the host's first player as player 1.
- While the game stops, nothing moves, and the engines go quiet.
- Each player's screen shows how many menus are open, and how many it takes to pause.
- While the game stops, a player whose menu is closed sees their own ship from outside. Their sticks turn the camera around it. When the game goes on, their own view comes back.

### Winning

- A setting for everyone says how a game is won. It applies to every ship, players and bots alike:
  - **No limit:** the game goes on until player 1 ends it. This is the default.
  - **First to N kills:** the first ship to destroy N ships wins. Destroying yourself takes a kill away. Kills of drones do not count.
  - **N lives:** a ship that loses its last life does not come back. The last ship that still flies wins. One life is pure last standing. A ship that is alone ends the game when it loses its last life, and nobody wins.
- Each player's corner shows their count toward the win, such as "First to 10: 3" or "Lives 2 of 3". A ship with no lives left shows "Out of lives".
- When a ship wins, every screen shows who won for 5 seconds. Then the game goes back to the start screen, with the players still joined.
- For now, the Win item of the player's menu sets the rule: no limit; first to 5, 10, or 20 kills; or 1, 3, or 5 lives. A change starts the count again. The new start screen will set it under the game mode.
- On the command line, `win=kills:10` or `win=lives:3` sets it, after `--`.
- Online play keeps no count yet. The host's game would have to send it.

### Ship stats and handicaps

- Each ship has a set of stats: size, top speed, turn rate, damage, and toughness. Damage to a ship is divided by its toughness. A player's ship, a bot at each difficulty, and a handicap are each a set. Later, more stats join the set, and new kinds of ship are new sets.
- Each player sets their own handicap in their menu, in 5 steps. Each step gives 25% more health and firepower, up to twice as much. The health bar looks the same, but drains more slowly.

### Controls

- Each player has their own controller layout. They pick one of three starter layouts: Default, Stick moves, and No bumpers. See [Controls](../controls.md "controls").
- The game saves each player's layout for their kind of controller, in the player's own settings file. The next controller of that kind starts with it. Without a window, as in tests, nothing is saved or read.
- Each player's menu can invert look up and down, and look left and right.
- Start, Back, and the menu buttons (D-pad, A, B) are the same in every layout, so that no player can lose the menu.
- Actions come in groups. A pair group takes two inputs that sit next to each other on the controller. Strafe left / right, look left / right, and roll need a pair across. Strafe up / down and look up / down need a pair up and down. Forward / back and colour take either. A diagonal pair fits any group.

#### The diagram

- A diagram of an idealised controller shows each group's name, with a line to its button or buttons. Under the name, the label gives the buttons in the same order, by the names of the player's kind of controller.
- The diagram opens after a controller joins on the start screen, before the player is ready. Player 1 opens theirs from a row of the start screen, and any player from the controller layout item of their menu during a game. Left and right change the starter layout on the diagram.
- With more than one player on the start screen's diagrams, each has their own quarter of the screen.

#### Changing buttons on the diagram

- Select (Back), or up and down, goes through the groups, and lights the chosen group and its lines. The bottom face button starts a change. The player presses the new button, or either button of a new pair. When only one button finishes the pair the way the group needs, the pair is done. Otherwise the diagram rings the buttons that would finish it, and waits for one. Select cancels, and stays on the group.
- A new binding replaces all of the group's bindings.
- A button that another group uses goes to that group in a swap, where the old button fits. A group that nothing fits is left with no button, and says "Not set". The diagram flashes the groups that changed.
- Restore defaults goes back to the starter layout. Invert look up and down, and invert look left and right, are rows under the diagram.
- On the start screen, B on the diagram says the player is ready, since A starts a change.

#### Keyboard

- The Keyboard tab lists each action with its keys and mouse buttons, then mouse movement and the mouse wheel, each of which drives an action pair. The player can change each one. Esc, F1, and F2 are fixed.
- Each player who plays on the keyboard has their own keys, saved by player number. Only one player can have the mouse.
- Tab, or LB and RB, switch between the Controller and Keyboard tabs. Only a keyboard player has the Keyboard tab.
- The menu keys stay fixed: arrows and W A S D move, Enter and Space choose, Backspace goes back, and Esc closes.

### Start screen

- Any player can change the game's settings, such as the level.
- Every player, the first too, joins, leaves, and picks their colour, controls, and ship in the same kind of panel.
- Player 1 can play on the keyboard while a controller joins as player 2. Today the first controller always goes to player 1, so one keyboard and one controller cannot be two players.

## Open questions

- The start screen changes how joining works. Design it before building it.
