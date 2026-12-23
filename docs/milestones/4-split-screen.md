---
id: split-screen
title: "4: Split screen"
summary: Two to four players fly in one noodle, each on their own part of the screen, with their own colour, health, and kill count.
parent: milestones
kind: plan
order: 4
aliases: [couch play, "4: Split screen"]
tags: [system/milestones/split-screen]
---
# Milestone 4: Split screen

Up to four players fly in one noodle on one screen. Each player has their own part of the screen, their own view, and their own menu.

## Tasks

- [x] Give each player their own view: their own camera, HUD, copies, and bend
- [x] Arrange the screens for 1 to 4 players, and put the minimap where the borders meet
- [x] Use one shot range everywhere, and stop drawing things past a draw distance
- [x] Let each controller drive its own ship, and let a controller press A to join
- [x] Have fewer drones as players join
- [x] Add an start screen: pick a test level, let players join and choose their colour, then start
- [x] Add a menu for each player: Resume, split, colour, next level, and quit
- [x] Give players six colours to choose from, balanced to the same lightness
- [x] Add health bars and kill counters
- [x] Respawn a destroyed player at a random place, away from other ships
- [x] Make the grid a faint rainbow, with the blue and red shift over it as you fly
- [x] Shift things bluer as they come closer and redder as they go away
- [x] Measure the frame rate with 1 and 4 players in every level
- [x] Play it with real controllers on the Mac
- [ ] Play it with real controllers on the Steam Deck

## How it works

### Screens

| Players | Screens | Minimap |
|---|---|---|
| 1 | full screen | bottom right corner |
| 2 | side by side, or stacked (chosen in the menu) | side by side: bottom end of the border. Stacked: right end of the border |
| 3 | four quarters, one empty | big, in the empty quarter |
| 4 | four quarters | at the centre, where the borders cross |

The screens change at once when a player joins or drops out. With more than one player, the minimap does not turn with any player, and it shows a dot in each player's colour.

Each player chooses their own view: cockpit or outside (Y), and curved or flat (D-pad up).

### Start screen

The game opens on an start screen, before any level.

- Pick a test level: Noodle, Thin noodle, Fat noodle, or Open space.
- **Credits and licences:** the game's licences, Godot's licence notice, and the licences of the libraries inside Godot. Godot's licence asks every game to include its notice. Every build also has them in its `licenses` folder.
- **Quit the game.**
- Each controller presses A to join, and picks a colour. A colour that another player has is greyed out.
- Start begins the level with everyone who has joined.

Players can still join during play, and the menu still changes the level.

### Players and controls

- Player 1 is whoever starts the game. Player 1 has the keyboard, the mouse, and the first controller that is used: any button or a firm push of a stick.
- Another controller presses A (Cross on PlayStation) to join, up to 4 players.
- Each controller drives only its own ship, with its own layout (Back changes it). The help shows that controller's own button names.
- If a controller is unplugged, that player's menu opens. The player stays until they quit or the controller comes back.
- Each extra player removes a quarter of the level's drones: all, 3/4, 1/2, then 1/4 with 4 players. The bot stays.

### The menu

Start, or Esc on the keyboard, opens a menu over that player's own screen. The game pauses while half or more of the players, or player 1, have their menu open: see [Game setup](./11-game-setup.md "game-setup"). Until then, a player whose menu is open has their ship stop and not fire, but others can still hit it.

- **Resume**
- **Controls help** for that player's own controller, and the keyboard for player 1, below the items. The screen during play shows only the player's status and how to open the menu. Later, the controls moved to pages of their own, and the menu became a card: see [Game setup](./11-game-setup.md "game-setup").
- **Split:** side by side or stacked. It changes for everyone. There is no button for it during play.
- **Colour:** one of six. A colour that another player has is greyed out.
- **Next level:** changes it for everyone. The players stay.
- **Quit:** for player 2, 3, or 4, Quit drops that player out. The other screens grow to fill the space, and the players after them move up a number. For player 1, Quit ends the match for everyone, and the game goes back to the start screen.

The start screen has the way to close the game.

Controller mapping comes later, in the same menu.

### Colours

Players choose from red, green, blue, cyan, magenta, and yellow. Yellow is a little lighter than the other five, because a yellow as dark as them looks olive. A player who joins gets the first free colour, in the order blue, red, green, yellow, cyan, magenta.

Pure blue and red look much darker than yellow, cyan, and green on a dark background. So all six have the same lightness in OKLCH, a colour system that measures lightness the way eyes see it. Blue and red get lighter. Yellow, cyan, and green get a little less vivid. Each player's shots are a lighter tint of their colour. The bot is grey-white.

A player's colour shows on their ship, their shots, their minimap dot, their health bar, and the border of their screen.

### Health and kills

- **Your health:** a small bar in your colour, in the corner of your screen furthest from the centre of the whole screen. With 1 player, top left. Side by side: the outer top corners. Stacked: the left corners. Quarters: each quarter's outer corner.
- **Kill count:** under your health bar. It counts ships you destroy: other players and the bot. If your own bolt destroys you, it counts as −1. Drones have their own smaller count.
- **Hits:** when you hit a ship or a drone, a tiny bar shows under it on your screen for about 2 seconds. Only you see it.
- **Respawn:** a destroyed ship comes back after 2 seconds. Of 24 random places in the level, it takes the one furthest from the other ships. The bot comes back this way too.
- **Scores** last through level changes, and start again from 0 when a match begins on the start screen.

There is no score limit or match end yet.

### Range and drawing

- The shot range is 200 m in every noodle. Before, it was 2.5 tube widths: 100 m in Thin, 400 m in Fat.
- Ships, drones, bolts, and dust are full up to the shot range, fade past it, and are not drawn past a draw distance. The draw distance starts at 300 m, and is one setting to tune.
- The game does not send what is past the draw distance to be drawn at all, so it saves work.
- Dust draws only the 9 nearest copies of the noodle, not 25. Its far copies are tiny and dim.
- The fade by tube widths stays. An object gets whichever fade is stronger. So the Thin noodle still draws 2 copies on each side, not 7.
- The grid has its own large draw distance, measured on screen after the bend: full to 400 m, gone at 800 m. The whole hoop stays visible in every level.
- The outside view shows every ship at any distance.

### Frame rate

On a Mac, with every change of this milestone in, each level runs at more than 100 frames a second with 4 players: Noodle 108, Thin noodle 124, Fat noodle 140. Before the draw distance, the Fat noodle ran at 47 with 4 players.

### Blue and red shift

Things that come closer look bluer, and things that go away look redder. The shift comes from the speed along the line of sight, between the thing and the viewer. The game has its own "speed of light", 60 m a second, so that a ship at full speed, 45 m a second, shows a clear shift, and a bolt, 160 m a second, the full shift.

- The grid and dust stand still, so their shift comes from your own motion: walls ahead turn bluer and walls behind redder.
- Bolts are always at the full shift, so a tint would hide their colour, which shields block by. So a bolt's hue only turns, by 18 degrees at most, in OKLab: toward blue as it comes closer, toward red as it goes away. Its lightness and its strength stay. A bolt brighter than the screen can show is dimmed as a whole, not cut off by channel, which would turn it white.
- The shift is a tint laid over each thing's own colour, and keeps its brightness. On ships, drones, and the bot it covers 70% of the colour at the full shift, so that each player stays recognisable. They also get brighter when they come closer and dimmer when they go away.
- At rest, the grid is a faint rainbow once around the hoop, always in motion: its colours slide around the hoop, one full cycle every 10 seconds, and a slow wave of brightness runs along its lines. The blue and red shift lies over the rainbow, and the rainbow shows through.

<details>
<summary>How each view gets its own bend</summary>

Before this milestone, the bend used one centre for the whole picture: the player's ship. Split screen needs a different centre for each screen.

- Each player gets their own set of copies of the noodle, on their own render layer. Each player's camera draws only that layer. Each player also has a second layer for things that only their outside view shows.
- Each copy knows which player it is for, from a value set once when the copy is made.
- Each player's position, speed, and curve are global shader values, one set for each player. The shader picks the set of the copy's player.
- So each frame, the game sets a few values for each player, not one value for each copy.

The physics does not change. Only the picture is drawn once for each player.

Each extra player adds a set of copies to draw. That is why the draw distance matters most with four players, and in the Fat noodle.

</details>

<details>
<summary>Why these choices</summary>

- **Press A to join**, not a lobby: the game has no menus before play, and a player can join at any time.
- **Side by side by default:** each view keeps more height, which matters when you look up and down in six axes.
- **Four quarters for 3 players:** every player gets the same size and shape of view, and the empty quarter has room for a big map.
- **Start opens the menu:** most games use Start for this. Next level moved into the menu.
- **One shot range:** the range is part of how the game plays, so it should not change with the size of the level. The draw distance follows from it: what you can not hit does not need to be drawn.
- **Balanced colours:** with pure colours, a blue or red player is harder to see than a yellow one.

</details>
