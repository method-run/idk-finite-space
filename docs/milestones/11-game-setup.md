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
- [x] Rework the start screen, so that every player joins, leaves, and sets up the same way
- [ ] Play it, and tune it

## How it works

### Bots, drones, and difficulty

- The number of bots and the number of drones are settings for everyone, in each player's menu. Left and right change them, and the game changes at once. They also help measure performance, on the Steam Deck too.
- Bots go from 0 to 4. With 0, players can test physics alone, or fly against each other.
- Drones go from the level's own number, which drops as players join, to any number from 0 to 30, which does not drop.
- On the command line, `bots=N` and `drones=N` set them, after `--`.
- The settings last until the game quits. A new level keeps them.
- The bots' difficulty has five steps, from Easiest to Hardest. On the start screen, each bot has its own difficulty. In a game, the difficulty in the menu sets every bot. Each step brings the bot's ship closer to a player's:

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
- The start screen sets the rule under the game mode, as "Game length". During a game, the Win item of the player's menu changes it: no limit; first to 5, 10, or 20 kills; or 1, 3, or 5 lives. A change starts the count again.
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
- On the start screen, Customize on a player's card opens the diagram in that card. During a game, any player opens it from the controller layout item of their menu. Left and right change the starter layout on the diagram.

#### Changing buttons on the diagram

- Select (Back), or up and down, goes through the groups, and lights the chosen group and its lines. The bottom face button starts a change. The player presses the new button, or either button of a new pair. When only one button finishes the pair the way the group needs, the pair is done. Otherwise the diagram rings the buttons that would finish it, and waits for one. Select cancels, and stays on the group.
- A new binding replaces all of the group's bindings.
- A button that another group uses goes to that group in a swap, where the old button fits. A group that nothing fits is left with no button, and says "Not set". The diagram flashes the groups that changed.
- Restore defaults goes back to the starter layout. Invert look up and down, and invert look left and right, are rows under the diagram.
- On the start screen, B goes to Back, since A starts a change. B on Back puts the controls back as they were when the diagram opened. Start, or Confirm, keeps them.

#### Keyboard

- The Keyboard tab lists each action with its keys and mouse buttons, then mouse movement and the mouse wheel, each of which drives an action pair. The player can change each one. Esc, F1, and F2 are fixed.
- Each player who plays on the keyboard has their own keys, saved by player number. Only one player can have the mouse.
- Tab, or LB and RB, switch between the Controller and Keyboard tabs. Only a keyboard player has the Keyboard tab.
- The menu keys stay fixed: arrows and W A S D move, Enter and Space choose, Backspace goes back, and Esc closes.

### Start screen

![The start screen with 4 players. Player 3 is ready. Each player is on a row of their own card.](../media/start-screen-4-players.png)

- Each player who has joined has a card. One player has one big card. Two players have two cards side by side. Three or four players have a grid of 2 by 2. The side cards stay in their two columns on the right, so they do not move as players join. Everything fits at 1280 by 720, and at 1280 by 800 on the Steam Deck.
- A card's border and tint are the player's colour. Its rows, top to bottom: the level that the player votes for, their ship, their colour, their controller, their controller layout with Customize under it, and their handicap. Ready is a bar across the bottom. When the card has room, a picture of the player's ship turns in its right half, or under its rows, in the player's kind of ship and colour.
- Each player has their own focus: the place that they are on. Up and down go through their places, and round. Left and right change a value. A or Enter chooses.
- Player 1 goes through the game mode and the game length at the top, their own card, the Bots and Hazards cards, and then Quit, Credits & licences, and Start at the bottom. The settings for everyone are player 1's, so only player 1 goes to the top and to the side cards. The other players go through their own card, and then the bottom row. The Join locally, Host online, and Join online cards are not places. They only show what to do, or what is coming.
- What a player is on is gold. Lines and words that have no colour of their own take the rainbow that slides across the screen, as on the controller diagram. When more than one player is on the same place, each player after the first has a small mote of light in their colour. The mote circles the place on a tilted orbit that turns slowly. Behind the label, it is smaller and dimmer.

![Two players are ready, and both are on Start. Player 2's red mote circles Start.](../media/start-screen-ready.png)

#### At the top

- The title, Finite Space, is at the top left.
- The game mode is at the top in the middle: Free for all. Team match and Story mode show as coming soon, and no one can choose them.
- The game length is under the game mode: No limit, First to N kills, or N lives. A new rule starts at its own count: 10 kills, or 3 lives. When the match starts, the start screen writes the rule and its count into Setup. The world does the counting.
- The level is at the top right: the level with the most votes, or the levels that tie, such as "Mine / Noodleverse". Start picks one of the levels that tie at random.

#### Joining and leaving

- Player 1 has the keyboard. Any button on a controller that no one has joins a new player, with the first free colour. The press that joins does nothing else.
- Player 1's controller row is "Keyboard + any controller" or "Keyboard only". While player 1 waits for a controller, the first controller goes to them. With Keyboard only, the first controller joins as player 2.
- The Join locally card says what to do: connect a controller, press any button on one, or that the game is full.
- B on a controller says that its player is not ready. When they are not ready, B leaves, and their card goes.

#### Ready and Start

- A on the Ready bar, or Start on a controller, says that a player is ready. The bar fills with their colour.
- When every player is ready, every player's focus goes to Start, and one more press starts the match. Start on a controller starts it too.
- Until every player is ready, Start is dim and does nothing. Beside it, the screen says who the match waits for.
- After a match, the start screen comes back with the players still joined, and no one is ready. Choices from the menu during the match, such as a player's colour and the number of bots, show on the start screen.

#### Customize

- Customize fills the player's card with their controls page: the controller diagram, and the Keyboard tab for the keyboard player. Back and Confirm are under it. Restore defaults is the last place on the page, and down from it goes to Confirm.
- Changes show at once. Back puts the controls back as they were when the page opened. Confirm keeps them.
- B or Esc goes to Back first, so that one press does not undo the changes. B on Back goes back. Start confirms.
- In a grid of 3 or 4 players, the card takes the whole height of its column, since the diagram needs room. The other card in that column becomes a strip: the player's number, whether they are ready, and the row that they are on. That player can still change it.

![Player 4 customizes. Their card takes its column, and player 2's card is a strip.](../media/start-screen-customize.png)

#### The side cards

- Bots: a row for each bot, each with its own difficulty. + adds a bot with the difficulty of the last one. − takes the last bot away. There are 0 to 4 bots.
- Hazards: one slider, from None to Most. For now it sets the drones: none, 3, the level's own number, 20, or 30. Later it can set asteroids too. When the menu sets a number of drones that is not on the slider, the slider shows the nearest step, and the menu's number stays until a player moves the slider.
- Host online and Join online are coming soon. Their cards show the parts to come, dimmed. Host online: Host, the name and address with port 41960, Invite friends, the players who joined, and Stop hosting. Join online: the games on this network, an address, Join a friend, Cancel, and a line for what is happening.

#### Quit, credits, and other machines

- Quit takes two presses, so that one press by mistake does not end the game for everyone.
- Credits & licences opens a page that scrolls: who made the game, its licences, and Godot's licence notice. Up and down scroll it. A, B, Esc, or Start closes it.
- The card of a player on another machine shows the same rows, with no arrows and no focus. A small screen and the machine's name are in its top corner. The card keeps room for a flag that says the connection is slow.
- The start screen keeps everything it shows in one plain object, the lobby. The lobby turns into plain data and back, so that online play can send it to other machines. The screen only reads the lobby, and changes it through a few functions, such as set_choice() and set_ready().

## Open questions

- Should the keyboard be able to join as a player other than player 1? The world gives the keyboard to player 1, so the start screen does too.
- Should a change to the settings for everyone make the players who are ready not ready? For now, they stay ready.
- Should the world keep to Keyboard only during a match? Today it gives an unused controller to player 1 when someone presses it.
