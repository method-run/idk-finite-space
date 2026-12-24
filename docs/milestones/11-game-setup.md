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
  - [ ] Play on two halves from the command line: `keyboard=halves` puts player 1 on the left half, and player 2 on the right half and the mouse, each with their half's default keys and menu keys
  - [ ] Split the keyboard on the start screen: the keyboard player picks a half on their device row, a key on the free half joins a new player, and the keyboard merges when one of the two leaves
  - [ ] Customize a half: the Keyboard page shows, changes, and saves only the player's own half, and refuses keys on the other half
  - [ ] Name each key as the player's own keyboard names it, such as Z for the place of W on a French keyboard
  - [ ] Show each player's half in a small picture of the keyboard, on their card and on their Keyboard page
  - [ ] Light each key on the Keyboard page while it is held, so that players find the keys that their keyboard drops
  - [ ] Online, name the half on the cards of other machines, and let the host accept a player on each half
  - [ ] Play it with two players, on a laptop and on a desk keyboard, and tune the keys
- [x] Win a game: first to a number of kills, or a number of lives with the last ship standing
- [x] Rework the start screen, so that every player joins, leaves, and sets up the same way
- [x] Give each player a cursor in the menus, on their left stick, and on the mouse for the keyboard player
- [x] Give each player one device, the keyboard and mouse or one controller, which their first press picks, and name buttons by their icons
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

### The menu in a game

![Two players have their menus open. Each menu is a card in the player's colour, with the settings for everyone in a rainbow frame under it. Player 2 picked Black hole on Level.](../media/pause-cards-2-players.png)

- Each player's menu is a card in their own part of the screen, in the style of their card on the start screen: their colour, their number, the same labels and values, and the row that they are on in gold. Resume is the bar along the bottom, where Ready is on the start screen.
- The settings for everyone are in a frame of their own, with a rainbow border, as on the start screen's side cards: Bots, Difficulty, Bots attack, Drones, Game length, Screens, and Level. Screens shows only with two players.
- Level picks a level by its name, from the level in play. Left and right pick, and nothing happens yet. Then A goes to the level that the player picked, by the same way that F2 goes to the next level: the world loads again in it, and the players stay. A on the level in play picks the next one, so A alone never starts the level in play again. Online, only the host picks, and Level skips the levels that are local only, such as the Arena.
- Each player's menu has its own frame, under the card, or beside it in a wide part of the screen. So each player reaches it with their own cursor, and a menu that is open while the game goes on covers only its own player's part of the screen.

  ![Four players have their menus open. Each frame for everyone is beside its card, over or under the minimap.](../media/pause-cards-4-players.png)

- The card and the frame keep clear of the minimap. The words are as big as the room allows.
- Customize controller opens the picture of the player's controller. A keyboard player also has Customize keyboard, which opens the picture of their keys, in the style of the picture of the controller. Each fills a card of its own, with Back at the top right. So the keys do not crowd the menu.

  ![Player 1 is on the keyboard page, and player 2 is on the controller page.](../media/pause-pages-2-players.png)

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

### Kinds of ship

- Players choose the tri-hump ship or the cubes ship. The tri-hump ship is the default.
- Every bot flies a plain four-sided shape, like a four-sided die, with one point forward. So bots look apart from players at a glance.
- The first ship, the wedge, stays in the code as a placeholder, for tests and for when another kind has a problem. Nobody chooses it. The screenshot tool can still show it by name.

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

- A diagram of an idealised controller shows each group's name, with a line to its button or buttons. Under the name, small icons give the buttons in the same order.
- Words on the screen name a controller's buttons by these icons too, never by letters such as A or Cross, since each kind of controller letters its buttons differently. Where any button works, the words say "any button". This holds for each player's corner, the menu's help, the help under the diagram, and the hints on the start screen. Keys keep their names, such as Enter and Esc.
- On the start screen, Customize on a player's card opens the diagram in that card. During a game, any player opens it from Customize controller in their menu. Left and right change the starter layout on the diagram.

#### Changing buttons on the diagram

- Select (Back), or up and down, goes through the groups, and lights the chosen group and its lines. The bottom face button starts a change. The player presses the new button, or either button of a new pair. When only one button finishes the pair the way the group needs, the pair is done. Otherwise the diagram rings the buttons that would finish it, and waits for one. Select cancels, and stays on the group.
- A new binding replaces all of the group's bindings.
- A button that another group uses goes to that group in a swap, where the old button fits. A group that nothing fits is left with no button, and says "Not set". The diagram flashes the groups that changed.
- Restore defaults goes back to the starter layout. Invert look up and down, and invert look left and right, are rows under the diagram.
- On the start screen, B goes to Back, since A starts a change. B on Back puts the controls back as they were when the diagram opened, and Confirm keeps them. Start does what A does there, and Select moves down: after Restore defaults, it goes on to Confirm. The menu buttons under the diagram say so: Next for Select, and Confirm for Start. In a game, they say Next layout and Menu.

#### Keyboard

- The picture of the keys shows each action with its keys and mouse buttons in small key caps, then mouse movement and the mouse wheel, each of which drives an action pair. It is drawn as the diagram of the controller is, in sections, with no keyboard. The player can change each one. Esc, F1, and F2 are fixed.
- One player at a time plays on the keyboard and mouse. It can be any player, not only player 1. That player has no controller. In a match, the keyboard flies that player's ship, and Esc opens their menu. Their keys are saved by their player number.
- On the start screen, Tab switches between the Controller and Keyboard tabs. Only a keyboard player has the Keyboard tab, and they start on it. In a game, the menu has an item for each: Customize controller, and for a keyboard player, Customize keyboard.
- The menu keys stay fixed: arrows and W A S D move, Enter and Space choose, Backspace goes back, and Esc closes. On the start screen, Tab moves down, as Select does, except in Customize, where it switches the tabs.

### Start screen

![The start screen with 4 players. Player 3 is ready. Each player is on a row of their own card.](../media/start-screen-4-players.png)

- Each player who has joined has a card. One player has one big card. Two players have two cards side by side. Three or four players have a grid of 2 by 2. The side cards stay in their two columns on the right, so they do not move as players join. Everything fits at 1280 by 720, and at 1280 by 800 on the Steam Deck.
- Every size on the start screen is in layout units: 1280 by 720, or wider or taller to match the window's shape. The game's stretch scales the units to the window, as it does for the HUD. So every word and line grows and shrinks with the window, and stays that size. A window of another shape gets a layout of its own: the cards and side cards fill its room. No size depends on what the words say: the rows of every card have one size of words, set by the room in the cards, and a longer value, such as the full name of a controller, is cut short with "…". So a press never changes a size.
- A card's border, tint, and words are the player's colour. Its rows, top to bottom: the level that the player votes for, their ship, their colour, their device with Change device under it, their controller layout with Customize under it, their handicap, and Drop out. Player 1 has no Drop out. Ready is a bar along the bottom of the card, under one straight line, and the card's round corners frame it. When the card has room, a picture of the player's ship turns in its right half, or under its rows, in the player's kind of ship and colour.
- Each player has their own focus: the place that they are on. Up and down go through their places, and round. Select on a controller, or Tab on the keyboard, moves down too. Left and right change a value. A chooses, and so do Start, Enter, and Space. B, Backspace, and Esc do nothing here: they go back only in Customize and in the credits.
- Every player goes through the same places, in the order of the screen:
  1. Their own card, top to bottom. No player goes into another player's card.
  2. The side cards, one column at a time, each top to bottom: Join locally, Host online, and Join online, then each bot, + and −, and Hazards.
  3. Quit, Credits & licences, and Start, at the bottom. Left and right go along this row.
  4. Round to the top: the game mode, and the game length. They sit just above the cards, so up from the top of a card goes to the game length, and down from it comes back.
- The places outside the cards are settings for everyone, and every player on this machine can change them. Online, the host's machine owns them. On a machine that joins, its players have only their own card and the bottom row.
- Join locally only shows what to do. A on Host online or Join online says that they are coming soon.
- What a player is on is gold. Outside the cards, everything that a player can change takes the rainbow that slides across the screen, as on the controller diagram: the game mode and length, each bot's difficulty, + and −, Hazards, the side cards' parts, Quit, and Credits & licences. The title is plain white. The level at the top right is white too, since no one changes it there.
- Each player on a place outside the cards has a small mote of light in their colour, also a player who is alone there. Gold says that someone is on the place, and the motes say who. Every player can be on these places, so gold alone cannot say whose focus it is. Each mote circles the place on a tilted orbit of its own, which turns slowly. Behind the label, it is smaller and dimmer.
- In their own card, a player has no mote, only the gold row. No other player can be there, so the gold row is theirs.

![Player 1 is on Hazards. Players 2 and 3 are both on Bot 1. Each has a mote in their colour.](../media/start-screen-motes.png)

#### At the top

- The title, Finite Space, is at the top left.
- The game mode is at the top in the middle: Free for all. Team match and Story mode show as coming soon, and no one can choose them.
- The game length is under the game mode: No limit, First to N kills, or N lives. A new rule starts at its own count: 10 kills, or 3 lives. When the match starts, the start screen writes the rule and its count into Setup. The world does the counting.
- The level is at the top right: only the name of the level with the most votes, or the names of the levels that tie, such as "Mine / Noodleverse". When levels tie, Start picks one of them at random. The names keep their size: names that do not fit on one line go on to a second line.

#### Joining and leaving

- Each player plays on one device: the keyboard and mouse, or one controller. The mouse goes with the keyboard. A player on the keyboard has no controller, in the match too.
- At first, player 1 has no device, and their card says "Press any button to play". Their first press decides their device: a key, a click, or any button on a controller. On a Steam Deck with no keyboard, that is the Deck's own controls. The press does nothing else.
- A press on a device that no player has joins a new player, with the first free colour: any button on a controller, or any key or click while no player has the keyboard. A key that the start screen uses, such as Esc, joins too. The press that joins does nothing else. A new player's cursor waits until their stick comes back to the middle, so the push that joins does not move it.
- Small moves do not count. A stick counts only when pushed past 0.6 of its travel, and a trigger only past 0.8, since some triggers rest half pressed. Moving the mouse, the wheel, a key that repeats while held, and Shift, Ctrl, Alt, and the other keys that only change keys do not count either.
- Steam Input can show one controller as two devices, so one press comes from both. So a press on a free controller waits 4 frames before it counts. When the same button comes from another device in that time, it counts once, for the device that sent it first. When a player's own controller sent the same button in that time, it does not count. So the ghost device never joins a player. The Join locally card does not count it as a free controller.
- The card's device row names the player's device: "Keyboard and mouse", or the controller's name. Left and right do not change it. Change device, under it, does.
- Change device waits, as a change of a button in Customize waits. The card says "Press any button on the new device". The next press on a device that no player has makes it the player's, and their old device is free. Nothing changes until then. Any press on the player's own device cancels, B and Esc too. The new device has to be another device, so a press on this one can only mean no. And a player who does not know their controller's buttons can still cancel. A new device makes a ready player not ready, as any change to their own card does.
- When a player's controller disconnects, they keep their place, and they are not ready. Their card says "Controller disconnected". When the controller connects again, it is theirs again. Or the next press on a free device takes their place, and no new player joins.
- The next press on a free device goes, in this order: to a player with no device, to the first player who waits in Change device, to a player whose controller disconnected, and else to a new player. The Join locally card says which, such as "Press any button on a controller, or any key, to play as player 1", or "to join". It also says when the game is full, or when no device is free: "Connect a controller to join."
- So no player can strand themselves: no row of the card frees their device, and Change device frees it only after a press on another device. Before, a player on a Steam Deck could give their controller up from their card, with no keyboard to get it back.
- In the match, each player keeps their one device. A controller that no player has goes only to a player who waits for one: a player with no device, as player 1 of a game that starts without the start screen, or a player whose controller disconnected. It never goes to a keyboard player. Offline, the bottom face button on another controller joins a new player, as before. While no player has the keyboard, a key or a click gives it to the first player who waits for a device. A way to add a controller to a player during a match can come later.
- Drop out is the last row of every card but player 1's, just above the Ready bar. It takes two presses within 3 seconds, as Quit does, so that one press by mistake does not drop a player out. After the first press, the row says "Press again to drop out". Player 1 has no Drop out, so the screen always has a player.
- Nothing else drops a player out. B, Backspace, and Esc do nothing on the start screen.
- When a player drops out, their card goes, and the other cards fill the room. Their controller, or the keyboard, can join again.
- Later, two players can share one keyboard, each on one half. The plan for review is [Sharing one keyboard](../plans/shared-keyboard.md "shared-keyboard").

![Player 1 has no device yet. Their card asks for a press, and the Join locally card says that any button or key plays as player 1.](../media/start-screen-first-press.png)

![Player 1 plays on a controller. Player 2 joined on the keyboard, and is on Change device.](../media/start-screen-keyboard.png)

![Player 2 waits in Change device. Player 3's Ready bar and player 4's Drop out show the icon of the button that chooses.](../media/start-screen-change-device.png)

![Player 2's controller disconnected. Their card keeps their place, and the Join locally card says that the next press plays as player 2.](../media/start-screen-disconnected.png)

#### Ready and Start

- Only the Ready bar says that a player is ready, or not. One press on it says that they are ready, and the bar fills with their colour. One more press says that they are not ready, at once, with no question. A, Start, Enter, or Space presses it.
- A player who is ready and changes a choice on their own card is not ready any more, at once. Their choices are their level vote, ship, colour, device, layout, handicap, and their controls from Customize. Moving does not count, and the same value again does not count. The lobby does this in set_choice() and vote(), so it works the same online.
- A change to a setting for everyone, such as the game length, the bots, or the hazards, leaves the players who are ready ready.
- When every player is ready, every player's focus goes to Start, and one more press starts the match.
- Until every player is ready, Start is dim and does nothing. A press on it says that Start waits until every player is ready. When every player is ready, Start fills with the rainbow, and its word is cut out of the fill, so the screen behind shows through the letters.
- After a match, the start screen comes back with the players still joined, and no one is ready. Choices from the menu during the match, such as a player's colour and the number of bots, show on the start screen.

![Two players are ready, and both are on Start. Start fills with the rainbow. A blue mote and a red mote circle it.](../media/start-screen-ready.png)

#### Customize

- Customize fills the player's card with their controls page: the controller diagram, and the Keyboard tab for the keyboard player. Back and Confirm are one bar along the bottom of the card, where the Ready bar is: full width, under one straight line, with one line between its halves. Restore defaults is the last place on the page, and down from it goes to Confirm.
- Changes show at once. Back puts the controls back as they were when the page opened. Confirm keeps them. When Confirm keeps new controls, a player who is ready is not ready any more.
- B or Esc goes to Back first, so that one press does not undo the changes. B on Back goes back. Start does what A does, so Start on Confirm confirms. Select moves down, as on the rest of the start screen.
- In a grid of 3 or 4 players, the card takes the whole height of its column, since the diagram needs room. The other card in that column becomes a strip: the player's number, whether they are ready, and the row that they are on. That player can still change it.

![Player 4 customizes, and is on Confirm, on the bar along the bottom of their card. Their card takes its column, and player 2's card is a strip.](../media/start-screen-customize.png)

#### The side cards

- Bots: a row for each bot, each with its own difficulty. + and − are one split button along the bottom of the card. + adds a bot with the difficulty of the last one. − takes the last bot away. There are 0 to 4 bots.
- Hazards: one slider, from None to Most. For now it sets the drones: none, 3, the level's own number, 20, or 30. Later it can set asteroids too. When the menu sets a number of drones that is not on the slider, the slider shows the nearest step, and the menu's number stays until a player moves the slider.
- Host online and Join online are coming soon. Their cards show the parts to come, dimmed. Host online: Host, the name and address with port 41960, Invite friends, the players who joined, and Stop hosting. Join online: the games on this network, an address, Join a friend, Cancel, and a line for what is happening.

#### Quit, credits, and other machines

- Quit takes two presses, so that one press by mistake does not end the game for everyone.
- Credits & licences opens a page that scrolls: who made the game, its licences, and Godot's licence notice. Up and down scroll it. A, B, Esc, or Start closes it.
- The card of a player on another machine shows the same rows, with no arrows and no focus. A small screen and the machine's name are in its top corner. The card keeps room for a flag that says the connection is slow.
- The start screen keeps everything it shows in one plain object, the lobby. The lobby turns into plain data and back, so that online play can send it to other machines. The screen only reads the lobby, and changes it through a few functions, such as set_choice() and set_ready().

### The menu cursor

![Four players on the start screen, each with a cursor. Player 3's cursor is dim over player 1's card, and player 3's mote circles +, next to player 2's cursor.](../media/menu-cursor-start-screen.png)

- Each player has a cursor in the menus: a small ring in their colour. Their left stick moves it on the start screen, in Customize, on the credits page, and in their menu during a game, on both of its pages. Before, the left stick did nothing in the menus. See [Controls](../controls.md "controls").
- Each player is in one of two modes. In cycling mode, the D-pad and Select go from place to place, as before, and the cursor hides. A push of the left stick past its dead zone shows the cursor, over the place that the player is on. A press of the D-pad or Select hides it again. The press then does what it always does, from the place that the cursor was on last. The cursor shows again only after the stick comes back to the middle.
- The place under the cursor becomes the player's place, so it goes gold and clicks, and A acts on it. Over a place that the player cannot use, such as another player's card, the cursor is dim, and their place stays where it was. On the start screen, A and Start choose. In a game, A chooses, and Start still closes the menu.
- The arrows of a value are places of their own. A on the left arrow steps back, and A on the right arrow steps on. A on the rest of the value does what A does with the D-pad. + and − are two places. In a game, the setting that the player is on shows a < and a > while their cursor shows.
- On a place for everyone, a player's cursor takes the place of their mote, since it shows where they are. The motes of the players who cycle still show.
- The speed comes from the stick's push. The stick has the game's dead zone, 22% of its travel, round the middle. Past it, the top speed grows with the square of the push, from 60 to 1100 units a second, so a small push aims well. The speed builds up at 3000 units a second each second, and drops at once when the push eases.
- The cursor moves in layout units, which the game stretches with the window. So it crosses the screen in the same time in a window of any size.
- The cursor stays in its area: the screen, the player's card while they customize, or the player's own view in a game. Near the top or the bottom of a list that scrolls, it scrolls the list.
- While a player chooses a new button or key, their cursor waits, so the stick is free to choose. A stick that the player holds past half its travel when the change starts counts only after it comes back. So the push that brought them to the label is not the new button.
- The mouse moves the cursor of the player who has the keyboard, and a left click chooses. The arrow keys, W A S D, and Tab hide the cursor, as the D-pad does. Enter and Space keep their roles.
- When every player is ready, every cursor hides, and every player's place goes to Start, so the next A starts the match.
- One shared part, MenuCursor, draws and moves each cursor. Each menu gives it the rects of its places and arrows, and says what a press on each one does.
