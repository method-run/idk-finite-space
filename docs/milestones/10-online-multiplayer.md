---
id: online-multiplayer
title: "10: Online multiplayer"
summary: Players on different machines fly in one game, with up to 4 players across all the machines. One player hosts, and the others join through Steam, over a LAN, or by address. Every machine shows the same moment of the game, so a bolt that hits on your screen counts.
parent: milestones
kind: plan
order: 10
tags: [system/milestones/online-multiplayer]
aliases: ["10: Online multiplayer"]
---
# Milestone 10: Online multiplayer

Players on different machines fly in one game. One player's machine hosts the game, and the other machines join it. The game has up to 4 players in all, on any number of machines. So two players on a couch can fly with two more on another machine.

**The first rule:** a player who aims well at what their screen shows must hit, while both ships move. Lag must not make a good shot miss. Lag must not make a shot miss on the screen and then count. This rule comes before cost, and before the number of players.

So every machine shows the same moment of the game, and each player's own machine decides whether their bolt hits. The host checks each hit, and keeps the damage and the scores.

## Tasks

- [x] Split the game from what the players see
- [x] Step a ship from a saved state and a command, with no drawing
- [x] Number each step of the game, and keep a quarter second of commands and ship states
- [x] Check a bolt against only the nearest copy of each body, and test that the hits stay the same
- [x] Add a lag tool for tests: it delays, shakes, and drops the messages between machines
- [x] Run a host and a joiner in one Godot, without a window, with the lag tool between them
- [x] Give every machine the host's clock, so that every machine shows the same step at the same moment
- [x] Send each player's commands to every machine, with the last few commands again in each message
- [x] Run the host's game a few steps behind now, and send a picture of each step
- [x] Draw every ship at now on every machine, from the newest picture and the commands, and blend the corrections
- [x] Add the thrust delay
- [x] Fly bolts on every machine, and move each new bolt forward to now
- [x] Decide hits on the shooter's machine, and check each hit in the host's game
- [x] Build the shooting test: one bot leads its shots, one bot dodges, with and without lag
- [x] Pass the shooting test at 100 ms and at 150 ms of lag
- [ ] Fly two machines on a LAN with added lag, and choose the thrust delay by feel
- [x] Send the rest of the game: ribbons, drones, bursts, hue walls, the black hole, and the wormhole
- [x] Predict your own ship against ribbons and hue walls
- [x] Let a machine that plays online have more than one player, with split screen, and send each player's commands
- [x] Fly 3 and 4 machines, with the host passing commands between joiners
- [x] Make the menu, the settings, the scores, and the pause work across machines
- [x] Add Host and Join to the start screen, with the start screen rework of milestone 11
- [x] Show a slow connection: a flag on the player's panel on the start screen, and an icon in the corner of their screen
- [x] Refuse a joiner whose lag is too high, and drop a player whose connection stays too bad for too long
- [x] Handle players who leave, lose their connection, or join during play
- [x] Let only the host's build join: refuse another build, and tell the player both builds
- [ ] Set up the game's Steam page and app ID (the user does this)
- [ ] Find and join games through Steam: lobbies, friends, and invites, with Steam's relays (lobbies, friends' games, and invites are built; invites are not yet tried between two computers)
- [x] Over Steam, link joiners to each other directly, so that their lags do not add
- [x] Join over the internet by address, with UPnP to open the host's port
- [x] Keep Steam out of the builds on GitHub, make Steam builds for tests over Steam, and join by a typed address in a build without Steam
- [x] Ask the router to open the port when Host online hosts by address, and show its answer on the card
- [x] Measure the traffic, and the frame rate of a Steam Deck that hosts 4 ships
- [ ] Play it over the internet, and tune it
- [ ] Run the play tests on real machines: see "Play tests on real machines"

## Play tests on real machines

The online start screen is built and tested in one Godot, but no one has played these parts on separate machines yet. Each test below needs real machines. Write what each test finds in the "as built" section that it names.

**Builds.** `npm run build` makes the builds without Steam, in `build/`. `npm run build:steam` makes the Steam builds, in `build/steam/`. On a Mac that did not build the game, macOS refuses the app at first: allow it in System Settings, Privacy & Security. Start the game with `-- netlog` to log the connection each second, so that a failed test leaves a record.

### 1. Two computers on one network

Needs two computers on the same network, with the builds without Steam. See "Games on this network, as built".

1. Computer A: Host online. Check that the card shows this network's addresses, and "Not listed on this network".
2. Computer B: Join online. Check that no game shows in the list.
3. Computer B: type A's address, and join. Check that both players show on both screens, and that a match plays.
4. Computer A: stop hosting, host again, and press right on the switch: "Listed on this network". Check that B's Join online lists "Game at" A's address within 2 s, and that A joins from the list.
5. Computer A: press left on the switch. Check that the game leaves B's list within 4 s.
6. If the computer's firewall asks about the game, write down when it asks, on which computer, and what happens after Allow and after Deny.

### 2. Steam invites between two accounts

Needs two computers, each with Steam and a different Steam account, the accounts friends, and the Steam builds. Start the game from Steam on both: a game started from a terminal may not show Steam's overlay. See "The online start screen, as built".

1. Computer A: Host online over Steam. Join online shows Invite friends. Press A, and check that Steam's list of friends shows.
2. Invite B. On B, with the game running, accept the invite. Check that B joins A's game from the start screen.
3. Quit the game on B. Invite B again, and accept. Check that Steam starts the game, and that it opens the start screen and joins A.
4. On B, choose Join game on A in the Steam friends list. Check that B joins.

### 3. Typing an address on the Steam Deck

Needs the Deck, in Game Mode, and a computer on the same network that hosts by address. See "Builds with and without Steam, as built".

1. The Steam build on the Deck: on Join online, press A to look for friends' games, then pick the typed address, and press A. Check that Steam's floating keyboard shows beside Join online, that it types into the address, and that Enter joins. Check that B closes it.
2. The build without Steam on the Deck, added to Steam as a game that is not from Steam: on Join online, press A, then Steam+X. Check that Steam's keyboard types into the address, and that Enter joins.

### 4. Over the internet

Needs a friend on another network, with a build without Steam. This is the task "Play it over the internet, and tune it". See "Joining over the internet, as built" and "The STUN check, as built".

1. Host online by address. Write down the router's answer on the card.
2. Choose Check from the internet on Join online. Write down the answer, and check that it agrees with the router's.
3. If the router kept the port shut, forward UDP port 41960 to this computer in the router's settings.
4. The friend types the address that the card shows, and joins. Check that a match plays, and write down the slow-connection flags, the round trip, and how the ships and hits feel at that lag.
5. If the friend can not join, write down the card's lines on both machines, and keep both netlogs.
6. Then the task in the list above, "Fly two machines on a LAN with added lag, and choose the thrust delay by feel", can use the same session.

## How it works

### Words

- **Machine:** a computer or a Steam Deck that runs the game.
- **Host:** the machine that holds the true game. A **joiner** is a machine that joins the host.
- **Step:** the game moves 60 times a second. Each move is a step of 16.7 ms, and each step has a number.
- **Lag:** the time for a message to reach another machine, and for the answer to come back. A lag of 100 ms is 50 ms each way.
- **Command:** what a pilot asks of a ship in one step: thrust, turn, fire, afterburner, and colour.
- **Now:** the step that every screen shows at this moment.
- **The host's game:** the true game. It decides damage, kills, and scores.
- **Picture:** what the host sends about one step of the host's game.
- **Hit ball:** the ball around a ship that a bolt must touch. Its radius is 2 m.

### Why the first plan missed

This plan replaces the first plan for online play, because the first plan broke the first rule.

- The first plan drew other ships 100 ms in the past, to make them move smoothly. Half the lag came on top of that.
- The host checked each bolt against the true ship, not against the ship on the shooter's screen.
- At a lag of 100 ms, the shooter saw the target where it was 150 ms before. A ship at 45 m/s moves 6.75 m in that time.
- The hit ball is 2 m. So a perfect shot at the ship on the screen passed 6.75 m behind the true ship.
- With the afterburner, at 90 m/s, the gap was 13.5 m.

### The numbers

The table shows each design at a lag of 50, 100, and 150 ms. The hit rates are a share of the hit rate with no lag. They come from a model of 8000 shots for each case.

| Design | The screen draws the target wrong by | Hits on a steady target | Hits on a dodging target | The cost |
|---|---|---|---|---|
| The first plan | 5.6 / 6.8 / 7.9 m | 32 / 25 / 20 % | 44 / 36 / 30 % | Most good shots miss. |
| The host rewinds the target | 5.3 / 7.5 / 9.8 m, and the host allows for it | About 100 % | About 100 % | The target sees each bolt that counts pass 5 to 10 m behind it. |
| Draw the target ahead from its speed, and let the host decide | 0.25 / 0.6 / 1.1 m | 93 / 85 / 73 % | 90 / 78 / 65 % | 5 to 29 % of the hits on the shooter's screen do not count. |
| This plan, with no thrust delay | At most 0.2 / 0.33 / 0.7 m | 99.5 / 98.8 / 97.0 % | 99.0 / 94.5 / 86.1 % | A bolt that counts passes at most 1 m outside the target's hit ball. |
| This plan, with thrust 2 steps late | At most 0.03 / 0.1 / 0.33 m | 99.9 / 99.8 / 98.8 % | 99.7 / 99.0 / 94.5 % | The same, and thrust acts 33 ms late. |

- The first two rows are for a target at 45 m/s. With the afterburner, at 90 m/s, the gaps double.
- The third row is for a target that speeds up at full thrust.
- The last two rows give the worst case: the pilot reverses full thrust at the worst moment.
- With the afterburner, the worst case at 150 ms is 1.14 m with no thrust delay, and 0.54 m with it.
- A target that uses the afterburner half of the time is hit at 99.8 % or more, with the thrust delay, at each lag.
- The model is a calculation, not a measurement. The shooting test measures the same numbers in the game.

### One shared now

- Every machine keeps the host's clock. So every machine shows the same step at the same moment. That step is now.
- Each machine sends its player's command for each step to every other machine at once.
- The host's game runs a few steps behind now. So it has each command before it needs it.
- Every machine draws every ship at now. It starts from the newest picture, and steps each ship forward with the commands it has.
- For the last few steps of another ship, the commands are still on their way. The machine uses that ship's last command again.
- A ship is fast, but it changes its speed slowly. So its last command is almost right for a few steps.

This is why the error is centimetres, not metres:

- The first plan was wrong by the ship's speed times the delay: 45 m/s × 0.15 s is 6.75 m.
- This plan is wrong only by what a change of thrust does in the guessed steps.
- A pilot who reverses full thrust changes the push by 120 m/s each second. In 4 steps, that moves the ship 0.33 m.
- A guess from the ship's speed alone is not enough. A ship that thrusts is not where its speed says, so that guess is 0.6 m wrong at 100 ms.

### The host's game

- The host's game is the true game: the ships, the bolts, the ribbons, the drones, the damage, the kills, and the scores.
- It runs behind now by half of the largest lag, plus 2 steps. At a lag of 50, 100, or 150 ms, that is 4, 5, or 7 steps.
- So each player's command is there before the host's game needs it. The 2 extra steps cover a late or lost message.
- When a command is still missing, the host's game uses that player's last command again.
- The host's game steps each step once, and never goes back. So it does not save and restore the bolts, the ribbons, or the drones.
- Each step, the host sends a picture of that step to every joiner.
- The host's player gets no head start. The host's machine draws now from the host's game, as a joiner's machine does.
- The project runs no servers, so online play costs nothing to run.
- When the host quits, the game ends for everyone. A new host does not take over.

### Commands

- Each step, each machine reads its player's command, and sends it with the step number.
- A joiner sends to the host. The host passes the command on to the other joiners at once.
- Each message also carries the commands of the last few steps again. So one lost message loses no command.
- Each joiner measures its lag, and sets its clock to the host's clock. It keeps the clock right with small changes of speed, not with jumps.

### Your own ship

- Your machine moves your own ship at once, from your own commands. So it turns and fires online as it does alone.
- Your machine knows every command of your own ship. So it draws your ship where the host's game puts it.
- Only something that your machine did not know can change that: a hit, a crash into another ship's ribbon, or a bump from a drone.
- Then your machine eases your ship to the right place over a few frames.
- The ship's physics, gravity, and the wormhole depend only on the ship and its commands. So this works in the black hole level too.

### Other ships

- At a lag of 100 ms, a command takes 50 ms to arrive. That is 3 steps, and 1 more when it just misses a frame.
- So your machine guesses 3, 4, or 6 steps of another ship's commands, at a lag of 50, 100, or 150 ms.
- When a true command arrives and differs from the guess, your machine steps the ship again from the newest picture.
- Then the ship on your screen moves by at most the error in the table. Your machine blends that move over 0.1 s, so the ship does not twitch.
- The blend goes the short way across the edges of looping space, as hits and distances do now.
- When a ship comes back, or passes through the wormhole, it jumps. It does not blend.

### Stepping a ship again

- A ship's flight is a saved state: its place, its facing, its speed, its fall, its turn, its mirror flag, its afterburner's power, and its shield's edges.
- The game steps each ship through the same state and the same code. So a machine saves a state, steps it with the same commands, and ends where the game's ship ends.
- A test checks this over a quarter second: in the Black hole level, beside a big rock that orbits the hole, with real inertia, along a wall of the Mine, and through a wormhole of the Mine. The two agree to 0.1 mm.
- The Mine's rock is there only from the game's second frame, because Godot bakes it once the game is in the tree. So the test waits for it.
- The step covers thrust, turns, the afterburner, the hole's pull, the edges of looping space, sliding along structures, a push from a structure that moves, riding along with a big rock, real inertia, the ball's wall, the black hole's wormhole, and the wormholes of the Mine.
- The big rocks that orbit the hole move with the game's clock. So a machine that steps a ship again must first put each rock where it was in that step. If it does not, the ship ends up to 2 m away, at 9 m/s apart, after a quarter second beside a rock. The step number gives the clock.
- The step does not cover damage, a death, or a ship that comes back. The host's game decides them, and its picture carries them.
- The step does not cover a push from a drone, a ribbon, or a hue wall. Only the host's game knows them, and its next picture corrects the ship.
- The bolts in flight borrow a share of the ship's power. The step keeps that share as it was saved, so the shield's charge follows the power, as in the game. When the ship fires more or fewer bolts, the charge differs a little. The charge decides when the afterburner can start, so a guess can start it a step early or late. The next picture corrects it.
- The step needs the ship only for its numbers, such as its top speed. It draws nothing.
- The game numbers each step from 1. A paused game does not step, so its steps do not count.
- Each ship keeps its last 15 steps: the command of each step, and the ship's state after it. It keeps one more state, so that each command has a state to step from.
- The oldest state, stepped with the kept commands, ends where the ship is. A test checks this.
- One step of a saved state takes about 4 µs on an Apple M1, away from structures. The game's own ship step now takes about 5.3 µs, in place of 3.7 µs, because it copies its state in and out.

### Thrust delay

- Your thrust and your afterburner act 2 steps after you ask for them. That is 33 ms.
- Your machine sends them at once. So every other machine knows them 2 steps sooner, and guesses 2 steps fewer.
- Your turns and your fire act at once, so your aim never waits.
- A turn that another machine does not know yet moves your ship by about 1 cm at most on its screen.
- A ship takes 0.75 s to reach its top speed, so 33 ms more is hard to feel. The prototype tests this with real players.
- The delay is the same for every player, and the host's player has it too. Offline, there is no thrust delay.

### Bolts

- A bolt flies straight at 160 m/s, and only the black hole bends it. So its path depends only on where it starts.
- So every machine flies each bolt by itself, and no machine steps a bolt again.
- Your own bolt starts at once, at your muzzle, with its sound.
- Another ship's bolt starts on your machine when its fire command arrives. Your machine starts it where that ship fired, and moves it forward to now.
- So a bolt is at the same place on every screen at the same moment.
- You first see another ship's bolt about 8, 11, or 16 m from its muzzle, at a lag of 50, 100, or 150 ms. A flash at the muzzle shows where it came from.
- The host's game says where each bolt starts. A machine that started the bolt somewhere else moves it.

### Hits

- Your machine decides whether your own bolt hits. It checks the bolt against each ship as your screen draws it.
- When your bolt hits, your machine shows the sparks at once. It tells the host which bolt hit which ship, at which step.
- The host's game checks the hit when it reaches that step. The message is there by then, because the host's game runs behind now.
- The check asks three things. Is the bolt real and still in flight? Is the ship alive? Does the bolt pass within 1 m of the ship's true hit ball?
- If so, the host's game deals the damage, with the ship's true shield and colour. Every machine shows the result.
- If not, the ship takes no damage, and the bolt ends.
- The host's game never looks by itself for a hit of a player's bolt on a ship. So a bolt that misses on your screen never counts.
- Every machine stops a bolt where it meets a ship on its own screen.
- Hits on drones work the same way.
- The host's game decides by itself what a bolt does at a ribbon or a hue wall. They do not move, so every machine draws them at the same place.
- The host keeps a quarter second of ship places. So it can check a hit that arrives late.
- Damage, kills, and scores on your screen come only from the host's game. They show 0.1 to 0.2 s after the sparks.

### What the target sees

- Your own ship is exact on your own screen.
- A bolt that counts touches your hit ball on your screen, or passes at most 1 m outside it.
- In the model, at 150 ms with no thrust delay, 4 of 1000 bolts that count pass more than 0.25 m outside. The furthest is 0.84 m.
- With the thrust delay, 1 of 1000 does, and the furthest is 0.39 m.
- You see a bolt that comes at you 3 to 6 steps after its shooter fires it. At a lag of 100 ms, that is 67 ms.
- Your damage shows 0.1 to 0.2 s after the bolt reaches you.

### Limits

- **Lag:** the design is built for a lag of up to 150 ms, and it holds to about 200 ms.
- Above 200 ms, a pilot who reverses thrust can move their ship more than 1 m on another screen. Then the host refuses some hits on that ship.
- The host's game runs at most 8 steps behind now. A joiner with more than 200 ms of lag has their own ship corrected often.
- **Players:** up to 4 players in all, on any number of machines, bots included. A machine with more than one player shows split screen, as on one machine alone, and sends each of its players' commands. `players=N` sets this for now. See "More than one player on a machine, as built".
- **Two machines** are the first aim, and the most exact.
- **Three and four machines:** over Steam, joiners link to each other directly, so their lags do not add. Over ENet, two joiners see each other by way of the host, so their lags add: two joiners at 75 ms each see each other as two machines at 150 ms do. A direct link over ENet needs an open port on every joiner's router, which most players can not set up.
- So the player with the best connection hosts.
- The idea on the Later list, where a beaten player gets some say over the winner's controls, still fits. Every machine mixes the two players' commands in the same way.

### Slow connections

The game warns every player about a slow connection, and keeps out a connection that is too slow to play. The numbers are a start, and play tests tune them.

| Lag | What happens |
|---|---|
| Under 150 ms | Nothing. |
| 150 ms or more | The player's panel on the start screen shows a "slow connection" flag, which every player sees. During play, a small icon shows in the corner of that player's screen while it lasts, so they see when it gets bad and when it recovers. |
| 250 ms or more | The host refuses the machine when it tries to join. |
| 250 ms or more for 10 s, or no message for 5 s | The host drops the machine from the game. Its players leave as a player who drops out does. |

- What a laggy player feels: their own ship answers as everyone's does. Their hits count as they see them. Other ships jump a little more when they turn hard.
- What their opponents feel: a bolt can hit them just after they reach cover. At 150 ms and top speed, that is up to about 7 m behind it.
- Typical lag, for scale: 20 to 60 ms within a country, 70 to 90 ms across the United States, 80 to 120 ms across the Atlantic, and 150 ms or more between continents or on poor Wi-Fi.

### The rest of the game

- **Ribbons:** the host's game lays them, and sends each new point. Your machine also draws the newest part from the ship that it shows.
- **Drones:** the host's game moves them. A drone has no pilot, so every machine steps it to now from the newest picture.
- **Bots:** a bot is a player that sits at the host's machine. The host's machine reads the bot's command at now, and sends it as a player's command. Bots online come after the first online version.
- **Bursts and sparks:** the host sends the event. Each machine throws its own sparks, because they are only for the picture.
- **Shards:** the host sends the shards of a drone that bursts, because they do damage. The host's game decides what they hit.
- **Random places:** only the host's game picks them, for drones and for ships that come back.
- **The black hole:** each machine draws the hole's bent light for its own player. The hole has no state to send.
- **The wormhole:** a ship's mirror flag travels with the ship. Your machine flips your picture and your controls at once, when your own ship passes through.
- **Sounds:** each machine plays sounds from the events and the ships that it shows.

### Settings and the pause

- The host owns the settings for everyone: the level, the bots, the drones, and the difficulty. A player on another machine asks the host to change one, and the host sends the change to everyone. A vote of all players can come later.
- Each player still owns their own settings: their colour, their layout, and their handicap. The host checks that two players do not take one colour.
- Online, the game pauses by the same rule as on one machine: it pauses while half or more of all the players, on every machine, have the menu open. The host's first player can override the vote, to pause or to go on.
- Every screen shows who has the menu open, so a player on another machine sees why the game stopped.
- The host decides the step on which the pause starts and ends, and sends it. Every machine stops at that step, so no machine runs ahead. A machine that has drawn a little past it moves its ships back to it.

### Host, join, and the start screen

- The start screen of [Game setup](./11-game-setup.md "game-setup") gets two more choices: Host and Join.
- Host opens the game to other machines. The start screen shows every player who has joined, from every machine, in the same panels.
- Join finds a game on the LAN, takes an address, or, on Steam, opens the friends list.
- A machine can join during play. Its player comes in as a player does when they press A.

### Finding each other

| Way | How | Cost |
|---|---|---|
| LAN | The host announces itself on the LAN. Join lists the games it finds. | None |
| Address | The host's player tells the others their address. UPnP opens the port on the host's router, if the router allows it. | None. Some routers block it. |
| Steam | The host makes a Steam lobby. Friends join from the list, or from an invite. Steam's relays carry the messages, so no port needs to be open, and no player sees another's address. | None to run. Steam asks a one-time fee to list the game. |

- Steam is the main way to find each other and to play over the internet. LAN and address play are for players without Steam. There is no join code and no server of our own.
- The game uses Godot's own network layer, ENet, for LAN and address play. Steam play uses the same game code, with Steam's network layer under it.
- The game code talks only to a connection: it sends and receives messages to and from players. It does not know Steam or ENet. So the game code does not change with the way the players found each other, and other ways can come later: a Mac or PC that hosts on a public address, or WebRTC for the web and the iPad.

### The connection and the lag tool

- The game talks to a connection. A connection sends a message to one machine or to every machine, and gives the messages that arrived since the last time it was asked.
- A message is bytes, with the number of the machine that sent it. The host is machine 0.
- A message can arrive late, out of order, or never. The game sends again what must arrive.
- In a test, a local network links machines inside one Godot. Its messages arrive at once, in order.
- The lag tool wraps any connection. It holds each message that its machine sends, and each message that its machine receives, for half of the lag.
- So `lag=100` on one machine adds 100 ms to a message and its answer. This is how the plan measures lag.
- `shake=10` moves each delay by up to 10 ms either way, so some messages arrive out of order. `lost=1` loses 1 message in 100, either way.
- The tool reads the time from a clock that it is given. A test moves that clock itself, so the test runs faster than real time and gives the same result each time.
- The game must ask for messages each step. The tool starts the delay of a message that came in when the game asks, so a later ask adds to the delay.

### The ENet connection

- The ENet connection links machines over UDP, for a LAN or a typed address. The host listens on port 41960.
- Each joiner links only to the host. The host passes each joiner's message on to the other joiners at once, so two joiners' lags add.
- Each message carries one byte more. From a joiner, it says which machine the message is for. From the host, it says which machine sent it.
- The host knows which joiner sent each message, so a joiner can not say that it is another machine.
- The host gives each joiner its machine number when the joiner links. ENet sends that number again until it arrives. Game messages are not sent again.
- The host takes 3 joiners. A fourth joiner gets no number. When a joiner leaves, the next joiner takes its number.
- The connection sends each message at once, and does not wait for the next frame.
- The test links machines over 127.0.0.1, so no other computer and no firewall question takes part. It also plays a host and a joiner for a second in real time.

### Playing online from the command line

- Until the start screen has Host and Join, the command line starts an online game. The game then skips the start screen.
- `host` hosts on port 41960, on every network of the computer. `join=ADDRESS` joins the host at that address.
- `port=N` picks another port. `delay=N` sets the thrust delay on the host, from 0 to 3 steps. `lag=`, `shake=`, and `lost=` add the lag tool to that machine.
- `bind=127.0.0.1` makes the host listen only on its own computer. The tests use it, so that the firewall does not ask about them.
- The world ticks the machine each frame. It moves each ship to where the machine draws it at now, and the views draw that. Before the game steps again, each ship goes back to its place in the game.
- The world draws the bolts at now, not the bolts of its own game.
- Each machine has one player for now. A controller's A does not add a player.
- The menu items that would change only one machine's game do nothing online: colour, handicap, bots, difficulty, drones, and the next level. The game does not pause online.
- Player 1's Quit ends the program, because the start screen would start the same online game again.
- Two worlds in one Godot share one 3D space, so each draws the other's ships too. The test that runs a host's world and a joiner's world in one Godot checks only numbers. For a picture, run the host in another Godot.

### Machines in one Godot

- A machine holds its own game, its connection, and its player. It steps its game 60 times a second by the host's clock, and reads its messages each frame.
- The host's machine starts its game at once, and its player is player 1. A joiner asks the host to join. The host adds a player for it, and welcomes it with the level, its player number, and how many players there are. The joiner then starts its own game, with every player's ship in the same order.
- A message can be lost. So a joiner asks again every 0.1 s until the welcome arrives. A joiner that asks again gets the same welcome, and the host adds no second player for it.
- The host takes up to 4 players. It does not answer a joiner when the game is full. Later, it will say no, and why.
- A machine ignores a message that is broken, that comes from a game of another version, or that does not make sense, such as a welcome from a machine that is not the host.
- Each machine's game has its own ships, and its own physics space for the structures. A level builds its rocks from a fixed seed, or bakes the Mine's rock from its scene, so every machine has the same rocks.
- The machines in the test play in the Mine. Godot bakes the Mine's rock only from a game's second frame, and the test checks the messages in its first frame. So in those checks, the ships fly without the rock. A last check waits for the rock, and finds that a line from each start meets the same wall on both machines.
- The level, the size of space, and the hole's pull are the same for the whole Godot. So the machines in one Godot must play the same level. This is true in every test, and on real machines each Godot has its own.
- Every ship in every machine's game flies with the commands that the machine knows of its player. See "The host's game runs behind now".
- A test runs a host and up to 4 joiners in one Godot, with a lag tool on each joiner, and moves the clock itself. At 150 ms of lag, a joiner joins after 150 ms, give or take the shake and one step of the host's game. With half the messages lost, it still joins.

### The host's clock

- Every machine counts the steps of the game by the host's clock. So every machine shows the same step at the same moment.
- The host's clock starts at 0 when the host's game starts. Step n is due when it shows n steps of 1/60 s.
- A joiner asks the host the time every 0.1 s, and sends its own time with the question. The host answers with that time and its own. The hello and the welcome carry the same two times, so a joiner's clock is set from the moment it joins.
- So each answer gives the time there and back: the lag. And it gives what the host's clock showed about halfway through.
- A delay on the internet only makes a message slower. So of the last 8 answers, the clock follows the one with the shortest time there and back. Of two answers as quick, it follows the newer one, because two clocks drift apart a little.
- The lag that the joiner measures is the middle of the last 8 times there and back. The rules for a slow connection will use it.
- After the first answer, the clock does not jump. It runs at most 2 % faster or slower until it agrees with the host, and it never goes back. Only an error of more than 0.5 s makes it jump, such as after a long stall.
- A joiner's game starts at the host's step, with the big rocks where they are on the host. So it does not step through the time before it joined.
- A machine must read its messages each frame. A machine that read them only at each step held each question and each answer for up to a step, and its clock was up to 8 ms wrong.
- A test runs a host and two joiners for 8 s at 0, 50, 100, and 150 ms of lag, with 10 ms of shake and 1 lost message in 100. The joiners' own clocks start at other times, and run 0.1 % fast or slow. Every machine shows the same step, give or take one, and each joiner's clock is within 7 ms of the host's: under half a step.
- That error comes from the lag tool's shake, which also makes some messages quicker. On the internet a delay only adds, so the clock does better there.
- The worst error depends on the lag tool's random draws. Each message through the tool takes the next draws, so a change that sends more messages moves the worst error between about 5 and 8.4 ms. Half a step is 8.3 ms. If a later change makes this check fail by a little, the cause is probably the draws, not the clock.
- The drones' messages moved the worst error at 50 ms of lag from 6.5 to 8.3 ms. So the machines test has drones only in its drone tests.

### Sending commands

- After each step, a machine sends its player's command of that step, and the commands of the 7 steps before it again. So up to 7 messages in a row can be lost, and no command is lost.
- A message of 8 commands is 71 bytes: 8 bytes for each command, and 7 for the player and the step. So each player sends about 4.3 KB a second.
- A joiner sends to the host. The host keeps the commands, and passes the same message on to the other joiners at once.
- Each machine keeps the commands that it gets, by player and step, for about a second. A command can come late, twice, or after a newer one, and each one goes to its own step.
- A message carries each axis of the thrust and the turn, and the colour, as a whole number from -127 to 127. So online, each step rounds every ship's command to those steps before the ship uses it. Then a ship flies with exactly the same command on every machine. The rounding is less than 0.4 % of a full stick.
- A machine keeps a player's commands only from that player's machine, through the host. It ignores a message that is broken, that has a step far after its own now, or that has its own player's commands.
- A joiner knows only the players who were there when it joined. It ignores the commands of the players who join after it, until the game handles players who join during play.
- A test flies a host and two joiners for 4 s, each with a pilot that changes every part of its command each step. At 0, 50, 100, and 150 ms of lag, with 10 ms of shake and 10 lost messages in 100, every machine gets every command of every player, exactly as that player's ship flew it.
- In that test, the host always has every joiner's command from 5, 6, or 7 steps before now, at 50, 100, or 150 ms of lag. That is half the lag and the shake, rounded up to steps, and 2 steps more. At 50 and 100 ms, that is a step more than the host's game above runs behind now, because the test loses 10 messages in 100. The next task sets how far behind the host's game runs.
- A joiner gets another joiner's commands later, up to 13 steps at 150 ms, because they pass through the host.

### The host's game runs behind now

- At each step of now, every machine reads its player's command, and keeps it with the commands that it gets. Every ship in every machine's game flies with the commands that the machine knows of its player, step by step. The host's player flies this way too.
- When the command of a step has not arrived, the ship uses the newest command that the machine knows: a guess.
- Each joiner sends the longest of its last 8 times there and back with each time question. The host's game runs behind now by half of the longest of them, rounded up to steps, and 2 steps more. At 50, 100, and 150 ms of lag, with 10 ms of shake, that is 4 to 5, 5 to 6, and 7 to 8 steps.
- It runs further behind at once, when a joiner gets slower. It runs less far behind by one step a second, so that one slow message does not make it go back and forth.
- After each step, the host sends a picture of that step to every joiner: each player's ship, its health, and the seconds until it comes back. A joiner keeps the newest picture, and ignores one that is broken, older, or not from the host.
- A picture gives each ship's place, facing, and speeds exactly, because they are 32-bit floats in the game too. Its other numbers, such as the power, lose a little.
- A test flies a host and two joiners for 4 s at 0, 50, 100, and 150 ms of lag, with 10 ms of shake. The host's game never guesses. It flies each joiner's ship exactly as the joiner's own machine does, to the last bit. Every picture matches the host's game.
- With 10 lost messages in 100 at 150 ms, the host's game guessed no command in the test either. The commands of the next message, and the 2 extra steps, cover a lost one.
- **A gap when a joiner joins.** Until the host hears a joiner's lag, its game runs only 2 steps behind. The joiner's first commands come too late, and the host's game makes those steps without them. The host can not go back, so that joiner's ship in the host's game is a little off from where the joiner's machine has it. Each machine draws its ships at now from the host's pictures, so it draws that ship where the host's game has it. The test's pilots wait half a second before they move, so that the test can compare every step exactly.
- The host's player's pilot reads the ship in the host's game, which runs behind now. So a part of the controls that depends on the ship, such as the mirror flag, sees the ship a few steps old. Each machine now has every ship at now, but a pilot reads a ship node. A later task gives the pilot the ship at now.
- A joiner's game still runs at now, with its own commands and guesses for the others. Its ships are not what the joiner draws: see the next section.

### Every ship at now

- Every machine keeps every player's ship at now. It takes each ship from the newest picture: from its own game on the host, and from the host's picture on a joiner. Then it steps each ship forward to now with the commands that it knows. A missing command is the newest command that it knows: a guess.
- When a picture or a command arrives, the machine steps each ship again from the picture. Each tick with nothing new, it steps each ship on by the new steps only. Nothing new means the same commands, so both ways end at the same place.
- A wrong guess moves the ship. The machine draws the ship where it was, and blends the move away: after 0.1 s, 5 % of it is left. The move and the blend go the short way across the edges of looping space. A move over 10 m is a ship that comes back or passes through a wormhole: it jumps.
- A test flies a host and two joiners for 4 s, with pilots that change every part of their command each step, and with 10 ms of shake. It compares each machine's ships at each step with the host's game, when the host's game reaches that step. With no thrust delay:

| Lag | Your own ship | Other ships, on average | Other ships, at most |
|---|---|---|---|
| 0 ms | 0 | 0 | 0 |
| 50 ms | 0 | 0.005 m | 0.084 m |
| 100 ms | 0 | 0.026 m | 0.28 m |
| 150 ms | 0 | 0.082 m | 0.80 m |

  With the thrust delay of 2 steps, see "The thrust delay, as built" below.

- A machine knows every command of its own player, so it draws its own ship exactly where the host's game puts it, and never corrects it.
- The guess matters. With an empty command in place of each guess, the other ships are 3 to 4 times as far off on average: 0.034, 0.12, and 0.28 m.
- These pilots change their commands far more than a player does. The shooting test measures real flying.
- Stepping 4 ships 12 steps forward takes about 0.6 ms on an Apple M1: 12 µs a step. The machine does it each frame that brings a picture, so nearly every frame. On a Steam Deck it takes 0.92 ms. See "The Steam Deck, measured".
- The machine keeps the ships at now, but nothing draws them yet. The task that flies two machines on a LAN draws them in a window.

### The thrust delay, as built

- Each message still carries the pilot's whole command of each step, as the pilot gave it.
- At each step, a ship takes its turn, its fire, and its colour from the command of that step. It takes its thrust and its afterburner from the command of 2 steps before. Every machine does the same: in its game, and for the ships at now.
- So for the thrust, a machine has 2 more steps of commands than for the turn. A missing part is a guess from the newest command that the machine knows, as before.
- The host decides the delay, from 0 to 3 steps, and sends it in its welcome. So every player has the same delay. A joiner ignores a welcome with a longer delay.
- Offline, there is no thrust delay: only an online game reads its commands this way.
- A test asks a ship to turn and thrust at the same step. On each machine, the ship turns at once, and moves 0, 2, or 3 steps later, as the delay says.
- The test of the ships at now, with the thrust delay of 2 steps:

| Lag | Other ships, on average | Other ships, at most |
|---|---|---|
| 50 ms | 0.0002 m, from 0.005 m | 0.013 m, from 0.084 m |
| 100 ms | 0.006 m, from 0.026 m | 0.11 m, from 0.28 m |
| 150 ms | 0.033 m, from 0.082 m | 0.46 m, from 0.80 m |

- So the delay takes 60 to 95 % of the error away, in a test whose pilots change their turn each step as much as their thrust. The rest comes from turns, which do not wait.

### Bolts at now, as built

- Every machine keeps its own bolts at now, apart from its game's bolts. Each bolt knows its player and the step at which its ship fired it.
- A ship's saved state now has its reload: the time until its laser can fire again. As the machine steps each ship at now, it fires as the game does: when the pilot asks, the reload has run out, and the ship has the power.
- A ship fires a bolt at now only when the machine knows the fire command of that step, not on a guess. Stepping again from a picture fires the same shots again, so the machine starts one bolt for each player and step.
- The bolt starts where the ship was at the end of that step, and moves forward to now. The game moves a new bolt in the step that fires it, so a bolt of step 10 at step 14 has moved 5 steps.
- The picture carries the reload as a 64-bit float. As a 32-bit float, a little less reload can make the ship fire a step early.
- These bolts stop on structures, and on the ships at now. See "Hits, as built".
- A test flies a host and two joiners for 4 s, and each pilot fires 3 steps in 7. It compares each bolt on each machine with the same bolt in the host's game, at each step:

| Lag | Lost messages | Bolts | Missing | Off from the host's game | Another ship's bolt starts, on average |
|---|---|---|---|---|---|
| 0 ms | 0 | 104 | 0 | 0 | 0 steps behind now |
| 50 ms | 0 | 101 | 0 | 0 | 1.2 steps behind |
| 100 ms | 0 | 104 | 0 | 0 | 2.5 steps behind |
| 150 ms | 0 | 104 | 0 | 0 | 4.1 steps behind |
| 150 ms | 10 in 100 | 104 | 0 | 0 | 4.1 steps behind |

- Each bolt is exactly where the host's game has it. A machine knows every command up to the step of the fire command, so it knows exactly where the ship was.
- At 50, 100, and 150 ms, another ship's bolt first shows about 3, 7, and 11 m from its muzzle, on average. The plan said 8, 11, and 16 m. The test's lag is half each way, and its clocks agree to a few milliseconds.
- With one step too few to catch up, every bolt is 2.67 m off, and the test fails.
- Nothing draws these bolts yet. The task that flies two machines on a LAN draws them.

### Hits, as built

- Each machine checks every bolt at now against every ship at now, where it draws them. A bolt that meets a ship stops there.
- When the bolt is the machine's own player's, the machine claims the hit: it tells the host the shooter, the step at which the bolt was fired, the ship that it hit, and the step of the hit. The host's machine keeps its own player's claims for its game.
- The host's game checks each claim right after it makes the step of the hit. The hit counts when:
  - the host's game has that bolt in flight,
  - the ship is alive, now and at that step,
  - and the bolt's move in that step passes within 1 m of the ship's hit ball, as the host's game has them.
- Then the host's game deals the damage, with the ship's true shield and colour, and the bolt ends. Otherwise the ship takes no damage. A refused bolt flies on in the host's game.
- A claim that comes after its step takes the ship's place from the ship's history, and the bolt's place from its straight path back. The history holds a quarter second.
- An online game never looks for a hit of a ship's bolt on a ship by itself. Its bolts still stop on structures, ribbons, and hue walls by themselves.
- The host ignores a claim from a machine that is not the shooter's, and a claim whose steps make no sense.
- A test flies a joiner that aims at the host's ship, as the joiner's machine draws it, for 6 s. The host's ship wanders slowly, and does not die:

| Lag | Hits claimed | Counted | Refused |
|---|---|---|---|
| 0 ms | 30 | 29 | 0 |
| 50 ms | 22 | 22 | 0 |
| 100 ms | 25 | 24 | 0 |
| 150 ms | 29 | 28 | 0 |

- The last claim of each run has not been checked when the test ends.
- The host's game deals damage only for the hits that it counts. With the host's game looking for hits by itself, the test fails.
- This target moves slowly, so the shooter's machine draws it almost exactly. With no margin at all, the host still refuses none of these hits. The shooting test measures the margin with a target that dodges.
- An earlier run let the target die after 10 hits. The host then refused a hit on it, because the target was dead in the host's game, but alive on the shooter's screen. That is right: the shooter's screen learns of a death only with the next picture.
- Damage, kills, and scores reach the other machines only in the pictures for now. Nothing on a joiner shows them yet.

### The shooting test, as built

- The joiner's bot leads its shots at the host's ship, as the joiner draws it at now. It aims where a bolt meets that ship if the ship keeps its speed. It turns as fast as that point moves, and closes the rest of the angle.
- The joiner's bot keeps a distance that changes every 2 s. It fires only from 20 to 120 m away.
- The host's bot dodges: it picks a new thrust in a random direction every 0.2 to 0.6 s.
- The ships have opposite colours, so no shield blocks a bolt. The target lives through every hit.
- The ships fly in the Mine before its rock bakes, so in open space, as the plan's model does.
- The test compares each bolt with a ghost bolt. The ghost leaves from the same place at the same step. It turns by the angle between the lead point that the shooter saw and the true lead point, from the host's game. So the ghost has the shooter's own error of aim, but no lag. The test flies the ghost against the target's true path, step by step.
- The share is the hits that count, as a share of the ghosts' hits. A hit that the shooter's screen misses, that the host refuses, or that a lost message loses, does not count.
- With no lag, the test flies each real bolt the same way, and must find nearly the hits that the host's game counts. So the test's own flight of the bolts is right. In a run with 3000 bolts, 3 of 943 true hits missed on the shooter's screen with no lag. Each passes 4 to 22 cm inside the edge of the ship, so the screen draws the target a few centimetres off.
- Each run gives the same result, because the test moves the clock itself, and every random number has a seed.
- Why the ghost: a first version compared the hit rate of each case with the hit rate with no lag. But the shooter flies a different path in each case, so it fires from other distances at other moments. Close shots hit far more often: about 80 % of the shots from 20 to 45 m hit, and about 4 % from 95 to 120 m. That version said 103 % at 150 ms, and it needed 2000 bolts for each case to come within 5 %. The ghost compares the same shots, so only the shots where the bolt and its ghost differ add chance. 500 bolts are enough.
- `npm test` fires 500 bolts for each case, in about 50 s. A run with 3000 bolts for each case agreed with 500 within 0.6 %. With 250 bolts, the share at 100 ms moves by about 2 %, and the plan's limit is only 3 % below it. So 500 bolts is the fewest that checks the limits safely.
- The shooter stops firing 2 s before a case ends, so the host checks every claim.
- A fault check: a shooter that aims at the target's place in its own game, behind now, makes 16 to 31 % of the ghosts' hits. The test fails at every lag.
- 500 bolts for each case:

| Lag | Ghosts' hits | Hits that count | Share | Plan's limit | True hits that miss on the shooter's screen | Refused | Widest hit outside the ship |
|---|---|---|---|---|---|---|---|
| 0 ms | 158 | 158 | 100 % | | 0 | 0 | 0 m |
| 50 ms | 154 | 153 | 99.4 % | | 1 | 0 | 0 m |
| 100 ms | 182 | 178 | 97.8 % | 95 % | 4 | 0 | 0 m |
| 150 ms | 174 | 169 | 97.1 % | 90 % | 0 | 0 | 0.08 m |

- The test passes every row of the plan's table: the shares, the refused hits, the widest hit, the circling ships, and the time on a Steam Deck. The prototype's other half, two players at `lag=150` who see their good shots hit, is the LAN play test.
- Lag costs about 2 to 4 % of the hits at 100 and 150 ms. The lost hits are true hits that miss the target on the shooter's screen, because the screen guesses where the target is.
- The host refuses no hit, and the widest hit passes 8 cm outside the ship. So this test does not need the 1 m margin.
- The shooter's machine sends each hit twice: at once, and again at the next step. The host keeps one claim for each bolt. Before, the lag tool's 1 lost message in 100 lost 1 or 2 good hits in each case. Now it loses none. A hit message is 11 bytes, and a player makes at most about 10 hits a second, so the copy costs about 0.1 KB a second.
- The machines test checks the other rows of the table above:
  - **Your own ship:** at every lag, no machine corrects its own ship by 1 cm or more.
  - **Circling ships:** two ships circle each other 18 m apart for a full lap, as players do when they meet. Each pilot points its nose at the other ship, as its machine draws it, slides sideways, and keeps 18 m away. A lap takes 5 s, and the ships stay 18.0 to 18.5 m apart. Each machine draws the other ship, as its screen shows it, near its place in the host's game at every step:

| Lag | On average | At most | Without the thrust delay, at most |
|---|---|---|---|
| 0 ms | 0 m | 0 m | 0.005 m |
| 50 ms | 0.0002 m | 0.004 m | 0.019 m |
| 100 ms | 0.003 m | 0.014 m | 0.034 m |
| 150 ms | 0.008 m | 0.066 m | 0.079 m |

  - A fault check: a machine that draws the other ship from its own game, behind now, draws it 10 to 17 m off. The test fails at every lag.
  - The circling pilots change their commands smoothly, so the thrust delay matters less here than for a dodging ship.
- The time to draw 4 ships at now on a Steam Deck is now measured: 0.92 ms. See "The Steam Deck, measured". The world does not draw a machine's view yet, so the circling test saves no picture. The LAN task adds both.

### Health and deaths, as built

- Each picture from the host carries every ship's health, and how long until it comes back when it is dead.
- A joiner's ships take their health from the newest picture. A ship that loses health glows, as in a game on one machine.
- A ship dies on the joiner when the picture says that it is dead. Its sound plays then.
- A ship comes back on the joiner only when the picture says that it is back. The joiner's own game never brings it back, so only the host's game decides.
- The shooter's screen shows its hit, with the target's health bar, as soon as the shooter's machine finds the hit. The bar then follows the host's game. So the bar can drop a moment after the hit shows.
- The host has a view only for its own player. So the host's world finds the view of a hit by its ship, not by its player number.
- Kills and scores do not travel yet. They are part of the task for the menu, the settings, and the scores.

### Drones, as built

- Online games have the level's drones, but no bots yet. Each player who joins retires some drones, as in a game on one machine.
- A drone has no pilot. Its home, drift, age, turn, and tumble fix where it goes, so every machine moves it the same way.
- The host sends every drone's state each 6 steps, and at once when a drone is hit, dings, dies, comes back, or retires. A message carries up to 16 drones, so that it fits in one packet. 10 drones cost about 7 KB a second to each joiner.
- A joiner takes each drone's state, and moves it on to its own step. In a test at 100 ms of lag, every drone is at the same place on the joiner as in the host's game, at the same step, to 1 cm.
- On a joiner, only the host's game decides a drone's hits, dings, bursts, and comebacks. The joiner's bolts hit no drone. A drone ticks near your ship on every machine, for its sound.
- The host's game runs behind now. So the host draws each drone where it will be at now.
- A burst drone has infinite damage. The host sends its health as 0, because a message with a number that is not finite is thrown away. Before that fix, one burst drone stopped every drone's messages.
- A ship that bumps a drone moves on the host before your own machine sees it, so your own ship jumps a little. The task to predict your own ship against ribbons and hue walls adds drones.

### Bursts and shards, as built

- A drone's shards hurt ships. No shooter's machine claims a shard's hit, so the host's game decides it, on ships too. Every machine then shows the damage from the host's pictures.
- A joiner's drone bursts when the host's message says so, and throws its own shards for the picture. They hit nothing.
- Online, the host's game throws its shards with its own random numbers, so a test gives the same shards each time. In a game on one machine, shards still use Godot's random numbers.
- A joiner's own copy of a ship can be a metre from the host's, after a drone bumps it. So whether a joiner's shard would hit can not be tested. The test checks the rule instead: a joiner's shards have nothing to hit.

### Ribbons, as built

- The host's game lays every ribbon, because only it has each ship's true path. Each strand has a serial number, and each point a number from the strand's first point.
- Each time ribbons lay a point, every 3 steps, the host sends each strand that a ship lays now, or that stopped less than a second ago, with its 4 newest points. So a lost message loses no point. 4 burning ships cost about 18 KB a second to each joiner.
- A joiner adds the points that it does not have. Its ribbons use the host's times, from the host's first step, so they fan out and fade on every machine as in the host's game.
- A joiner never lays a ribbon, and never crashes a ship into one. Only the host's game deals that damage, and every machine shows it from the pictures.
- The newest point is always a little behind the ship at now. So each machine draws the last piece from the newest point to the ship as it draws it, after it puts the ships at now.
- A bolt at now loses to ribbons and hue walls the share that the host's game takes from its own bolt. So the shooter does not see a hit through a ribbon that the host then refuses.
- In a test at 100 ms of lag, with 1 message in 100 lost, every point of each ribbon on the joiner is where the host's game laid it, with its time and colour.
- When your own ship meets a ribbon, the host decides first, so your ship can jump a little. The last part of this work predicts your own ship against ribbons.

### Hue walls, crashes and the disk, as built

- The hue walls come from the level, so every machine has the same walls. Nothing about them travels.
- A joiner's game deals no damage of its own: not from hue walls, crashes into structures, or the black hole's disk. Only the host's game deals it, and every machine shows it from the pictures.
- This fixes a real bug, not only a flicker. When a joiner's game destroyed a ship by itself, the next picture still said that the ship was alive, so the joiner brought it back at once at a new place.
- A joiner's hue walls still hold back and bog down ships, so a ship there moves as it does in the host's game.
- Bolts at now lose to hue walls what the host's bolts lose. See "Ribbons, as built".

### The black hole and the wormhole, as built

- A ship's saved state already steps through the hole's pull, the ball's wall, and the wormhole, and it carries the ship's mirror. So every machine moves each ship through them the same way. See test_online.
- The host's game runs a few steps behind now. So a ship passes the wormhole at now before it passes in the host's game. The view's mirror and the controls must follow the pass at now, as the player sees it:
  - The world draws each ship's mirror at now, with its place, and puts the game's mirror back before the game steps.
  - The machine reads the controls with the ship's mirror at now. Without this, the host's player steered the wrong way for 6 steps after each pass.
- The last piece of a ribbon runs on to its ship at now. After a jump through the wormhole, it would cross the level. So a piece longer than 40 m is not drawn. The host's game cuts the ribbon when its own ship passes, as before.

### Your own ship against ribbons and hue walls, as built

- Each machine draws every ship at now by stepping its saved state. That step left out ribbons and hue walls, which only the host's game had. So a ship at now flew through a wall, and the host's picture then pulled it back by about 2 m.
- Now a saved state's step meets ribbons and hue walls as the game's ships do, after it moves: a wall of the ship's colour holds it back, and other colours bog it down. It deals no damage. Only the host's game does.
- The game's ships and the saved states use the same code to push and bog down, so they can not drift apart. A test checks that both end in the same place, at a hue wall and at a ribbon.
- The step at now uses each machine's own copy of the ribbons. On a joiner, the newest points come a little late, so a ship can still meet a brand-new ribbon late. A ship's own newest ribbon does not hold it back, so this matters only for other ships' ribbons.

### The Steam Deck, measured

- game/tools/deck_timing.gd times the online work, without drawing. It runs from the editor's Godot with `-s`. An exported game ignores `-s`, so for the Deck it ran as the start scene of a separate build, in its own folder, which was then deleted.
- 4 players on 4 machines in the Noodleverse, with 10 drones, firing, and 100 ms of lag:

| Work | Steam Deck | Apple M1, editor's Godot |
|---|---|---|
| 4 ships at now, 12 steps each | 0.92 ms median, 1.30 ms in the slowest 1% | 0.62 ms |
| The host machine's whole tick | 2.66 ms median, 4.03 ms in the slowest 1% | 2.86 ms |
| A joiner machine's whole tick | 1.42 ms median, 2.21 ms in the slowest 1% | 1.48 ms |

- 4 ships at now meet the 1 ms limit at the median, and pass it in the slowest 1% of frames.
- A host's whole online work is about a sixth of a 60 fps frame. The rest is for the picture.
- The Mac numbers come from the editor's Godot, which is slower than an exported game. So the Deck is not truly faster than the M1.
- The Deck's frame rate as a host, with the picture on screen, is in "A Steam Deck that hosts, measured". The traffic is in "The traffic, measured".

### The traffic, measured

- `game/tools/traffic.gd` runs 4 machines with 4 ships, 10 drones, and firing, at 50 ms of lag, for 20 s, and counts every message. It adds about 39 bytes to each message for IPv4, UDP, and ENet.
- Each second:

| | Messages | KB of messages | KB with UDP and ENet | Most of it |
|---|---|---|---|---|
| Host sends | 790 | 182 | 213 | Pictures: 121 KB to the 3 joiners |
| Host receives | 208 | 13 | 21 | Commands |
| A joiner sends | 69 | 4.4 | 7.1 | Commands |
| A joiner receives | 263 | 61 | 71 | Pictures: 40 KB |

- So the host needs about 1.7 Mbit/s of upload for 3 joiners, and a joiner about 0.6 Mbit/s of download. Most home internet has that, but a slow upload or poor Wi-Fi can not.
- A picture is about 670 bytes for 4 ships, and the host sends one each step, 60 a second, to each joiner. Each ship's state is 153 bytes of it.
- Ways to send less, if the internet play test shows a need: a picture every 2 or 3 steps, since the commands already let each machine draw at now; ship states in fewer bytes; or each joiner's own commands to the other joiners only from the host's picture.
- The run laid no ribbons, so it does not count them. Ribbons add a message each time that a ribbon lays a point, while a ship boosts.

### A Steam Deck that hosts, measured

- An LCD Steam Deck hosted in Game Mode, in the Noodleverse, over Wi-Fi. game/tools/flying_joiners.gd joined it from a Mac on the same network: machines whose ships fly, fire, and boost, each with its own link. The Deck's own players did not touch the controls.
- The game printed its frame rate each second, with Godot's `--print-fps`:

| On the Deck | Machines that joined | Vsync | Frames each second |
|---|---|---|---|
| 1 player | 3 | On | 58 to 61, for the whole minute |
| 1 player | 3 | Off | About 365: 2.7 ms a frame |
| 2 players, split screen | 2 | Off | 230 to 290: about 4 ms a frame |
| 4 players, split screen | none | Off | About 197: 5 ms a frame |

- So a Deck that hosts 4 ships holds 60 fps with time to spare, in each mix of players. The frames did not slow when the machines joined.
- The Deck's own ships sat still, so their views showed less than in play. The spare time is large enough that play should still hold 60 fps. The LAN play test checks it.
- The timing build ran from its own folder on the Deck, which was then deleted.

### More than one player on a machine, as built

- `players=N` on the command line gives a machine N players, with split screen. Player 1 plays on the keyboard and mouse, or takes the first controller that is pressed. Each other player takes the next controller that is pressed. Later, the start screen sets the players.
- A joiner's hello says how many players it brings. The host gives them the player numbers that follow, and welcomes the machine with its first number and its count. When they do not fit in 4 players, the host does not answer.
- Each machine reads each of its players' controls, and sends one COMMANDS message for each player, as before. The host checks that each message comes from that player's machine.
- A hit claim carries the shooter's player number. The host checks that the shooter belongs to the machine that claims.
- In a test at 100 ms of lag, a host with 2 players and a joiner with 2 players draw their own ships within 1 cm of the host's game, and never correct them.
- Task 19 lets a joiner learn of the players who join after it.

### 3 and 4 machines, as built

- The host already passed each joiner's commands on to the other joiners. What was missing: a joiner knew only the players who were in the game when it joined.
- Now a joiner adds each player that the host's picture has and it does not, in order. Their commands count from then on, and the world draws their ship.
- A command from one joiner reaches another through the host, so it travels about twice the lag. The host's game runs only 2 steps behind the slowest joiner, so that command can come after the host's picture of its step. Then the joiner never stepped the shot, and never showed the bolt: 1 bolt in 117 at 150 ms of lag.
- So each ship in a picture now says whether it fired at that step. A joiner that has not started that bolt starts it from the picture. A bolt starts once for each player and step, so it never starts twice.
- In a test at 100 ms of lag, 4 machines with a player each, where the first joiner joins before the others, end with all 4 players on every machine. Each machine draws every other ship near the host's game.
- Over Steam, joiners will link directly, so their commands will not wait for the host.

### Scores, as built

- Only the host's game decides hits, so only it counts kills and drones. A joiner's game counted none, and its HUD showed 0.
- Each ship in a picture now carries its player's kills and drones. Every machine shows the host's count.

### Pause, as built

- The rule is the same as on one machine: the game pauses while half or more of the players, or the host's player 1, have their menu open. The host's machine decides, because only it knows every player's menu.
- Each joiner tells the host when its players' menus open and close, and again every quarter second, so a lost message does not matter.
- Every machine counts its steps from the host's clock. So a pause stops that count at one step, on every machine. The host picks a step a little ahead, so that every machine hears of it before it gets there. Then every machine stands still at the same step.
- To go on, the host picks a time a little ahead. From that time, every machine counts on from the paused step, less the paused time. So no machine skips steps, and all go on together.
- The host sends the pause again every quarter second, and in its welcome, so that a machine that joins after a pause counts the same steps.
- The game's own pause flag stays off while the machine steps the game, so the host's game can always reach its step. The world turns the flag on only to show the pause.
- The host counts the open menus and the players who play, and sends both with the pause. So every machine shows the same "Menus open: 2 of 3". A player who left counts for nothing, so one menu of the 2 players who stay pauses the game.

### Leaving and dropping, as built

- A machine that quits says so, and the host takes its players out at once. A host that quits says so too, and every joiner stops.
- ENet drops the messages that wait when a link closes at once, so that last message often does not arrive. So the connection also says when a link closes, as a message with no bytes. The game takes that as the same news.
- The host drops a machine that sends nothing for 5 s. A joiner stops when the host sends nothing for 5 s.
- Each joiner sends the longest of its last 8 times there and back. The host refuses a machine whose time is 250 ms or more in its first 2 s. It drops a machine whose time stays at 250 ms or more for 10 s.
- The joiner learns why, and its screen says so for 5 s: the host left, the connection was lost, it is too slow to join, or it stayed too slow. Then the game ends, as at the end of an online match.
- A player who leaves keeps their place. Their ship goes, and every machine hides it. The next machine to join takes the free number, with a ship that comes back at once and scores of 0. So the player numbers stay the same on every machine, and the messages need no new order.
- A machine can still join during play. It takes a free number first.
- Not yet: a refused machine plays for up to 2 s before the host refuses it, because its times there and back come after its welcome. Host and Join on the start screen can measure them before the game starts.

### A slow connection, as built

- The host knows each machine's longest time there and back. A player whose machine's time is 150 ms or more is slow.
- The host's pictures flag each slow player, so every machine knows who is slow. The host's own players are never slow.
- A slow player sees "▲ Slow connection" in their screen's corner, under their health and status, while it lasts. The longest of the last 8 times decides, so the mark goes about 2 s after the lag falls.
- Not yet: the flag on the player's panel on the start screen. It comes with Host and Join.

### The menu and the settings online, as built

- Each player's own items work as on one machine: Resume, the controls, the layout, the inverted sticks, split screen, Colour, Handicap, and Quit.
- The settings are the host's alone, as decided. The host's Drones, Win, and Next level items work online: the host's game makes and retires the drones, and keeps the match, and every joiner's game follows it.
- Online, these items do nothing yet, on every machine:
  - Bots, their difficulty, and whether they fight: bots online come later.
- Colour and handicap online:
  - The menu offers the next colour that no player in the game has, on any machine.
  - The host's game settles the change, as for a player who joins: a colour that another player took meanwhile becomes the next free one. The host's pictures carry each player's seat, so every machine paints the ship and sets its handicap. The player's own seat follows what the host settled, so their menu shows it.
  - A joiner sends its change to the host every 250 ms until the host's pictures show it, at most 8 times. So a lost message only makes the change come later.
  - A joiner sees its own change after one trip there and back, because it waits for the host's picture.
- So the task "Make the menu, the settings, the scores, and the pause work across machines" is done. Only the bots wait, for bots online.

### The match online, as built

- The host's game keeps the match: the rule, each player's kills and lost lives, and the winner. A joiner's game deals no damage, so it can not count them.
- The host sends the match at each change, and again each second. So every machine shows the same "First to 10: 3" or "Lives 2 of 3".
- When the host's match is over, every machine shows the winner, once, for 5 s. Then each game ends, as at the end of an online match. A joiner hears that the host left just after, and the winner stays on its screen.
- Under the lives rule, a player who leaves no longer flies. So when one ship flies, it wins.
- A ship that never comes back, as with no lives left, would put an endless number in the host's pictures, and every joiner would refuse them. So a picture says "never" with 1 000 000 000 s.
- A joiner's destroyed ship waits for the host's picture to come back. Before, its corner said "Out of lives" for each death. Now it shows the host's countdown.

### The Steam connection, as built

- A Steam connection is ready, behind the same connection as ENet. The command line can use it: see "GodotSteam in the game, as built".
- The host makes a Steam lobby for its friends. A joiner joins it from the friends list, an invite, or the lobby's number.
- The host gives each machine its number, and keeps the list in the lobby's data. Steam gives that data to every member, so every machine knows every number. A machine's number is not known until the list has it.
- Every machine links to every other machine directly, through Steam's relays. No player sees another's address, and no port needs to be open.
- A machine accepts messages only from a member of the list. A Steam user who is not in the game can not talk to it.
- When a member leaves the lobby, every machine hears that its link closed. When the host leaves, every link closes. A new joiner takes the lowest free number.
- The lobby shows the host's build, so a joiner can see it before it joins.
- Messages are not sent again, as over ENet. Steam starts a broken link again by itself.
- Steam holds a machine's first messages until its link works, for about 1 s. So the first welcomes answer old hellos, and their time there and back looks too slow. The first play test between two Macs found this: the host refused every joiner. Now a joiner skips a welcome that took 250 ms or more, and waits for the welcome of a newer hello. A joiner that stays slow for 2 s starts anyway, and the host refuses it. The host's join check starts again at each hello, so it starts when the joiner starts.
- As a match starts, each machine builds the level and draws it for the first time, so its first frames can each take hundreds of ms. A message that arrives during a long frame waits for the next one, so its time there and back looks slow. The second play test found this: a joiner from the start screen was refused. Now a machine ignores the times there and back that it reads after a frame of 100 ms or more. The host does not answer a time question then, and the joiner keeps no answer then. Steady lag still counts, since its frames are short.
- The third play test found two more causes, from a log of each machine. The host ran at 27 to 38 frames a second for the first 6 seconds of a match, with single frames up to 1 s, then at about 100. And the joiner's warning used the slowest of the last 8 trips, so one late message showed it. Now each trip leaves out the frames that the messages waited for: the host sends the length of its frame with each answer, and the joiner takes both machines' frames away. It can take away more than the true wait, so a slow frame never makes the network look slow. The warning, the refusal, and the drop use the middle of the last 8 trips. How far the host's game runs behind still uses the slowest whole trip, since commands wait for frames too. The start screen measures its trips the same way.
- The host's slow first seconds were Godot compiling shaders: the first frames of a level draw everything for the first time. With Godot's caches off, as on a player's first run, the Noodleverse took up to 1.3 s a frame for 2 s, and stuttered until about 6 s. The Black hole level's first frame took 2.1 s. Building the level took another 0.6 to 1.2 s before its first frame.
- Now every level gets ready first, offline and online. The level shows behind a dark screen that says "Getting ready", and nothing moves until 30 frames in a row each take less than 34 ms, or 10 s pass. Online, the host holds the game at step 0 until its own world and every machine of the lobby or the level before says that it is ready, with a READY message, or 10 s pass. A joiner knows the wait from the pause: a pause with no menu open, and no time to go on yet. A machine that is ready first says that it waits for the other players.
- With the caches off and the wait, the Noodleverse was ready after 1.2 s, and its frames after that took at most 50 ms. Things that a level first draws in play, such as the first explosion, can still take one long frame. Drawing them while the level gets ready can come later.
- Tests and tools do not wait, since they count their frames from the start. World.waits_to_get_ready sets it.
- In that play test, the joiner saw its own shots as two bolts. The joiner starts its own bolt at once, from its own guess of the ship. When its fire command reached the host late, the host's game fired that shot a few steps later, and a newer picture started a second bolt at that step. Now a bolt of a machine's own ship ends every other bolt of that ship fired less than one reload before or after it: the ship can not fire twice so soon, so they are the same shot. The newest guess is the best, so the new bolt stays. Pictures now also carry the host's steps of the machine's own shots, for the same reason.
- In the next play test, the host saw its own shots as two bolts side by side. The world draws the bolts at now, but the game's own bolts were in the tree too. Only what the world hands to the views leaves the default layer, and player 1's cameras see that layer. So the host's view also drew its game's bolts, a few steps behind now. Now the world hides the game's own bolts online, and draws only their shards.
- That play test still showed "slow" early on the start screen, and a rejoin was fine. Over Steam, a new link is slow while Steam finds a way between the machines, and a rejoin uses the way that Steam found already. Now a joiner's start screen keeps no time there and back for the first 3 seconds after its first ping, and it keeps 3 seconds of them, not 2.
- A test checks it against a fake Steam that keeps each machine's callbacks until it asks for them, as Steam does. A host and two joiners play over it. The fake has GodotSteam's names, read from its documents, but no test has run it against the real GodotSteam yet.
- Joiners link directly: see "Joiners linked directly, as built".

### Joiners linked directly, as built

- A connection says whether it links every machine to every other. Steam's does. ENet's does not: every message between joiners goes through the host.
- When it does, a joiner sends its commands to every machine at once, and the host does not pass them on. So another joiner gets them after one trip, not two, and the host sends less.
- Each ship in a picture now carries its player's machine. A joiner takes a player's commands from the host, or straight from that player's machine, and from no other machine.
- In a test with 100 ms of lag on each machine, the host too, a joiner got another joiner's commands about 6 steps after it sent them, not 12 through the host. Every command arrived either way.
- Only the test's own network has tried it, acting as Steam. A game over Steam between two computers has not yet.

### GodotSteam in the game, as built

- GodotSteam 4.24, built for Godot 4.4 and later, loads in Godot 4.8. Its files are not in git, because they are large: `scripts/godotsteam.sh` downloads one exact version, checks it, and puts in only the libraries for macOS, Linux, and Windows. The export of the Steam builds runs it first: see "Builds with and without Steam, as built".
- The script leaves out GodotSteam's editor updater, which asks the internet for new versions and could change the version that the game uses.
- Without those files, as in the tests, the game runs as before, with no Steam.
- The game starts Steam only when a player hosts or joins over Steam. So offline play and play over ENet never need Steam.
- Until the game has its own app ID, it uses Steam's test app, 480. Steam shows the players as playing Spacewar.
- The command line:
  - `host steam` makes a Steam lobby for the host's friends. The host's screen shows the lobby's number until a friend joins.
  - A friend should be able to join from the Steam friends list with Join game: Steam then starts the game with the lobby's number, and the game joins it. No one has tried it yet.
  - `join=steam:LOBBY` joins a lobby by its number.
- The Steam builds have GodotSteam's library, Steam's own library, and GodotSteam's licence. The builds on GitHub and the iPad build leave GodotSteam out: they have no Steam.
- On macOS, Godot gives its signed app the right to load these libraries.
- Not yet: a game over Steam between two computers with Steam. That needs two Steam accounts, one on each computer. Then Host and Join over Steam on the start screen.

### Builds with and without Steam, as built

- Valve has rules for games that use Steamworks. So a build with Steam reaches players only through Steam, and the builds on GitHub have none. See [Steam builds](../steam-builds.md "steam-builds").
- `npm run build` makes the builds for GitHub Releases, with the same zip names as before. Their presets leave out `addons/godotsteam/`, so Godot copies none of GodotSteam's files or libraries, even when GodotSteam is in the project. The script then checks that no file is named for Steam, and that the game's program and pack never name GodotSteam or Steam's library.
- `npm run build:steam` makes the Steam builds, in `build/steam/linux/`, `build/steam/windows/`, and `build/steam/macos/`. They are folders, not zips. The script checks that each one has GodotSteam's library and Steam's. `npm run deck` makes the Steam build for Linux, for the developer's own Deck.
- On a pull request that changes how the game is built, CI exports the Steam builds after it uploads the builds for GitHub, and then deletes them. So no Steam build is ever an artifact of a run. A release does not wait for this check.
- The game finds out as it runs whether it has Steam. Without Steam, the online cards say nothing of Steam. Host online hosts on this computer's address, and shows it. Join online takes a typed address, with a port after a colon when the host uses another port.
- A on Join online opens the address for typing. Every key then types into it, the menu's letters too, but up, down, and Tab, which stop the typing and move. Enter joins, Esc stops the typing, and Ctrl+V or Cmd+V pastes. A key on a keyboard that no player has types too, and joins no player.
- A Steam build takes a typed address too, for a host whose Steam did not start. It comes after the first press of A on Join online, after the games on this network and the Steam friends' games. With no game to pick, Join online says that no Steam friend hosts a game, and offers the address. So the first press still looks for friends' games.
- In a Steam build, A on the address opens Steam's own keyboard for a player with a controller. It floats over the game, clear of Join online, and types as a keyboard does. Steam shows it only on a Steam Deck or in Big Picture. Esc, B, or leaving Join online closes it. No one has tried it on a Deck yet.
- A Steam build whose Steam did not start offers the address after the first press. Before, the press only failed.
- A join by address that no host answers in 10 s ends, and the card says so. Before, it waited until the player chose Leave.
- The address stays only while the game runs. The game never saves it.
- A Steam build's credits now show GodotSteam's licence before Godot's. Before, it sat between Godot's heading of its libraries and the list.
- A test plays the start screen of a build without Steam: its cards have no word of Steam, Host online never starts Steam, and a typed address joins a host over ENet on this computer.
- Host online asks the router to open the port, as a host from the command line does: see "Joining over the internet, as built".

### The next level online, as built

- Only the host's players can choose Next level. The host's game goes to the next level, and every machine goes with it.
- Each world loads the level again, as on one machine, but it keeps the connection open for the next world. The host's next machine starts the level. Each joiner's next machine joins it again, as it joined the first time. So the joining, the clock, and the welcome are the same code, which the tests already check.
- The host sends the next level to each joiner once. A joiner that lost it still sends commands of the level before. The host answers those with the next level again, at most every 250 ms.
- Each level starts a new match, as on one machine. Each player keeps their kills and drones: the host carries its joiners' counts to its next machine, and gives them back when each joiner joins again.
- A joiner can get a new player number in the next level, because the joiners join again in the order that they arrive.

### Builds, as built

- Two builds can step the same game in different ways, and then their games drift apart. So every machine must run the host's build, exactly. A layer that lets close builds play together can come later.
- A build is the game's version and its commit, such as "0.2.0 3f9c2a1". It ends in "+changes" when the game's files have changes that are not in a commit.
- The export scripts write the commit into the game just before they export, and delete it after. A game that runs from the project asks git. A game that Godot's editor exports, without the scripts, is "unknown".
- Each joiner's hello carries its build. The host refuses a joiner of another build, or of another message version. Its answer has a fixed kind and layout that never change, so a joiner of any build can read it.
- The joiner's screen shows both builds: "The host runs build 0.2.0 3f9c2a1. This game runs build 0.2.0 8e1d004. To play together, both need the same build." The joining note shows this game's build too.
- Over Steam, every player gets the same build from Steam, so a refusal is rare. It matters most for LAN play and for builds from the project.

### Seats, as built

- Each player flies the ship, colour, and handicap that they chose on the start screen, on every machine. These three are the player's seat.
- A joiner's hello carries the seat that each of its players asks for. The host gives each player a colour that no other player has: a player who asks for a colour that another player has gets the next free one. The host's own players choose first.
- The welcome carries every player's seat, and every picture carries each ship's seat: 3 bytes for each ship. So a joiner builds each ship as the host's game has it, and a lost message changes nothing.
- A ship can not change its kind. So a new player who takes the place of one who left gets a new ship, of their own kind, on every machine.
- A player's kills and drones belong to their seat, so a new player in a left player's place starts from 0.

### Joining over the internet, as built

- A host asks its router to open the game's port, UDP 41960, with UPnP. Many home routers do it.
- Until a player joins, the bottom of the host's screen shows where to join: the address on the same network, the address on the internet once the router answers, and the build.
- When the router does not open the port, the host's screen says to forward UDP port 41960 to this computer by hand.
- The router can take seconds to answer, so the host asks it on another thread, and the game goes on.
- When the game ends, the host closes the port again.
- `upnp=off` asks no router. A host on this computer alone, as in the tests, asks none either.
- The tests use fake routers. No test has asked a real router yet. The internet play test does.
- A joiner behind its own router needs nothing: it links out to the host.
- To learn its address on the internet, the game asks the router, on this network. Host online on the start screen also asks a STUN server: see "The STUN check, as built". A host that lists its game on this network also announces it to the machines of this network: see "Games on this network, as built". See [Privacy](../privacy.md "privacy").
- Host online on the start screen asks the router too, when it hosts by address. Over Steam it asks none: Steam's relays need no open port. Under the players, its card says "Checking the router…", and then one of these:
  - "Friends on the internet join at:" and the router's address, with the port after a colon when it is not 41960.
  - "The router kept the port shut." or "Could not check the router.", and "For the internet, forward UDP port 41960 to this computer." A router that answers but opens no port kept it shut. Could not check means that no router answered in 2 s.
  - "Friends on the internet can not join: a provider or a second router shares this address." The router's own address is private, such as 100.64.0.0/10, which internet providers share. Then the card says "Another friend can host instead.", or in a Steam build, "Play over Steam instead."
- The router's answer comes after the players, because it changes while the host waits. The lines above it stay put.
- The port stays open through the match, and the router closes it when the host stops hosting, when the match ends, or when the game quits. Stop hosting does not wait for a router that has not answered: the port closes once it answers.
- `port=N` and `upnp=off` on the command line work for Host online too.
- Host online is now the tallest card of its column, and the online cards draw as many lines as fit. Every answer fits at 1280 by 720 and at 1280 by 800. In a Steam build whose Steam did not start, at 720, the last line about a shared address does not fit.

### Games on this network, as built

- A host by address lists its game on this network only when its player turns the list on: left and right on Host online. The list is off until then, and stays as the player left it while the game runs. Without the list, friends on this network type the address that Host online shows.
- A host that lists its game announces it once a second, to every machine on the network: its port, its count of players, its build, and a random number that is the same for each announcement. The announcement has no name. A host over Steam does not announce, and shows no switch.
- Join online starts to listen when a player first reaches it, and stops when the machine hosts or joins. So the computer's firewall can ask about the game only then. A game that it did not hear for 3.5 s leaves the list. A host that each network hears twice shows once, by its random number.
- Only one program can listen on a port. So Join online listens on the first free one of UDP ports 41961 to 41964, and a host announces to all 4. So up to 4 copies of the game on one computer each find the games.
- A host announces to 255.255.255.255, and to the .255 address of each of its networks, since some computers send the first on one network only.
- The host stops announcing when the match starts. A player can not find a match that has started.
- The picks of Join online are the games on this network, then the games of Steam friends once a player looked for them, and in a build without Steam, the typed address last. Left and right pick, and A joins. The pick stays on the same game while the list changes. An empty typed address that no one types gives way to a game that comes.
- A game of another build shows, and says that the host must have this build.
- This works without Steam, so the builds without Steam play on this network too. Steam play is for the Steam build alone.
- Host online is now taller, so that the switch fits above its button with every answer of the router, in a build without Steam at 1280 by 720.
- The tests send on this computer alone, on ports of their own, so they never hear a real game on the network. No test has tried two computers on one network yet.

### The STUN check, as built

- While a machine hosts by address, Join online becomes Check from the internet. Its line says that the check sends this computer's address to Cloudflare or Google. The game asks a STUN server only when the player chooses it, since the server sees the address. The router check stays automatic: it never leaves this network.
- The check asks which address this computer has on the internet: stun.cloudflare.com, then stun.l.google.com when the first does not answer in 2 s. It asks again every 0.5 s while it waits. The question is one UDP message of 20 bytes, with a random id and no name. The privacy page says so.
- While it waits, Join online says "Checking…", and Host online "Checking the internet…". Then Join online offers Check again, and Host online puts the two answers together:
  - Both give the same address: "Friends on the internet join at:" and the address.
  - The internet sees another address than the router's: a second router or an internet provider shares it. The card says that friends on the internet can not join, as for a private address of the router.
  - The router kept the port shut, or no router answered, but the STUN server gave the address: the card says to forward the port, "Then friends join at:", and the address. Before, a player who forwarded the port by hand did not learn the address.
  - No STUN server answers: the router's answer alone, as before.
- The check does not prove that the port is open. A STUN server answers to another port of this computer, and no server here sends to the game's own port. Only a friend's join proves it.
- Every answer fits both cards at 1280 by 720 in a build without Steam. A Steam build whose Steam did not start cuts the last line of Host online, as for the shared address.
- The tests and the screenshot tool ask a STUN server of their own, on this computer, or none. A host from the command line asks only the router.
- Once, by hand, the check asked both real servers, and each gave the address.

### The online start screen, as built

- The start screen keeps one lobby on each machine: the players, what each chose, and the settings for everyone. Online, the host's lobby is the truth.
- A link joins the start screens of every machine before the match.
- Host online hosts over Steam. When Steam does not start, it hosts on this network, and shows the addresses to join at. A again stops hosting, and the players of other machines go.
- Join online asks Steam for the games that the player's Steam friends host. Left and right pick one, and A joins it. Steam starts only then, so offline play never starts it. While the game uses Steam's test app, a friend who plays Steam's own test game shows too, and a join of that game fails and says why.
- While a machine joins, its players reach their own card, Join online to leave, and the bottom row. The host's Start starts every machine, and a joiner's Start says that the host starts.
- Each card of a player whose connection is slow shows the slow flag.
- Join online lists the games on this network, in every build: see "Games on this network, as built". A build without Steam also joins by a typed address: see "Builds with and without Steam, as built".
- While a machine hosts over Steam, Join online becomes Invite friends. A opens Steam's list of friends to invite.
- A player who accepts an invite, or chooses Join game in the Steam friends list, while the game runs, joins the friend's lobby from the start screen. Steam tells the game only after Steam started, so before a player pressed Host online or Join online, they find the friend's game in Join online instead.
- When the game does not run, Steam starts it with "+connect_lobby LOBBY". The game then opens the start screen, and joins that lobby. Before, it skipped to a match, which can not join a host that is still on its start screen.
- Steam's overlay shows the list. The overlay may not show in a game that Steam did not start, such as one started from a terminal. The play test checks it.
- A joiner's hello carries its build, a name for its machine, and its players. The host adds them to its lobby, gives each one an id, and sends the whole lobby to every joiner. Each joiner takes it, with its own players' ids from the host.
- The name is never the computer's or the user's own name, which other players should not see. With no name, the cards say "Host" or "Machine 2".
- A joiner's players choose on their own screen as on one machine. The link sends each change of their ship, colour, handicap, vote, and ready to the host. The host applies it with every check of a change on its own machine. So a refused change, such as a colour that another player has, comes back corrected.
- A player's controller, keyboard, and layout stay on their own machine.
- Only the host's players change the settings for everyone.
- Each start screen message is sent again every half second. So a lost message does not matter, and these messages need no order. They are small and rare, so they are JSON.
- Times there and back start in the lobby, before the match:
  - At 150 ms or more, every machine marks that player slow, for the flag on their card.
  - At 250 ms or more for 2 s, the host refuses the joiner. So a slow joiner never plays, which the game's own check can not promise.
  - A machine that sends nothing for 5 s leaves the lobby.
- When every player is ready, the host starts. Every machine takes the host's settings and level, and its own players' seats. Each world then plays the match over the link's own connection.
- When the match ends, the link ends with it. The players are back on the start screen, and link again to play again.
- The command line still starts an online game, for tests and play tests.
- The link works over Steam as over ENet. The host makes a Steam lobby for its friends, and a joiner joins it by its number. A start screen shows the number, so friends can join without an invite. The match then plays over the same Steam link, with every machine linked to every other.
- When Steam does not start, the link does not start, and SteamApp says why. When Steam can not make or join the lobby, the link ends and says so. Then the start screen is the machine's own again.

### The prototype

The prototype is the first 16 tasks. It proves the first rule before the rest is built.

- Two machines, with one player on each, fly in the noodle level. There are no drones, bots, ribbons, menus, or start screen.
- One machine starts with `host` on the command line. The other starts with `join=ADDRESS`.
- `lag=100` adds 100 ms of lag: 50 ms each way. `shake=10` changes each delay by up to 10 ms. `lost=1` drops 1 message in 100.
- `thrust-delay=2` sets the thrust delay in steps, from 0 to 3.
- The lag tool is part of the game. So two windows on one machine can test lag, and so can two machines on a LAN.

The prototype succeeds when the shooting test passes, and when two players with `lag=150` see their good shots hit.

### The shooting test

- The test runs a host and a joiner in one Godot, without a window, with the lag tool between them.
- The test moves the clock itself. So it runs faster than real time, and it gives the same result each time.
- One ship has a bot that leads its shots at the ship that its machine draws.
- The other ship has a bot that dodges: it picks a new thrust every 0.2 to 0.6 s.
- The test fires at least 2000 bolts for each case, from 20 to 120 m away.
- It runs with no lag, and then at 50, 100, and 150 ms of lag. Each run with lag has 10 ms of shake, and 1 lost message in 100.

The test passes when all of these are true:

| Measure | Pass |
|---|---|
| Hits that count, as a share of the hits with no lag | At least 95 % at 100 ms, and at least 90 % at 150 ms |
| Hits on the shooter's screen that do not count | At most 1 % at 100 ms, and at most 2 % at 150 ms |
| Hits that count, but miss on the shooter's screen | None |
| Hits that count, but pass more than 1 m outside the hit ball on the target's machine | None |
| Two ships circle 18 m apart for a full lap: each machine draws the other ship near its true place | Within 0.1 m at 150 ms |
| Your own ship, with no hit and no crash | No correction over 1 cm |
| The time to draw 4 ships at now | Under 1 ms a frame on a Steam Deck |

The circling test also saves a picture of each machine's view, with Godot's own screenshots.

### Cost

- **Traffic:** the host sends 60 pictures a second. A picture of 4 ships is about 300 bytes. The prototype's picture is 650 bytes, because it sends each ship's whole state as 32-bit floats, and its reload as a 64-bit float. The task that measures the traffic packs it smaller. With the other players' commands, each joiner gets about 31 KB a second.
- A host with 3 joiners sends about 0.6 Mbit a second, and a joiner sends about 4 KB a second. A home connection can do this.
- **Work for ships:** one step of one ship takes 13.5 µs on an Apple M1. To draw 4 ships at now, over 12 steps, takes about 0.6 ms a frame.
- No machine steps bolts, ribbons, or drones again. So the work stays small in GDScript.
- **Work for hits:** a bolt checked 27 copies of each body in looping space. One check of a bolt against 4 ships took 48 µs on an Apple M1.
- Now a bolt checks only the nearest copy of each body. That takes 9 µs, and finds the same hits. It helps the game offline too.
- This is exact, not a guess. A copy that a bolt's step hits is within the step plus the body's radius. Two copies of one body are at least the shortest loop apart.
- A step is 2.7 m, and the biggest radius is 5 m, for the easiest bot. The thinnest noodle is 40 m across. So only one copy is ever in reach, and it is the nearest.
- A longer line, as in some tests, still checks every copy in reach.
- A test aims 20000 lines in each size of space, many of them across an edge. Both ways find the same hits.
- The host's machine flies each bolt twice: once in the host's game, and once at now for its own screen.
- The Steam Deck is measured: 0.92 ms, just under the limit. See "The Steam Deck, measured".

### Libraries

| Library | What it gives | Licence | State | In this plan |
|---|---|---|---|---|
| Godot's network layer: ENet, `MultiplayerPeer`, and UPnP | It carries messages between machines. | MIT, with Godot | Part of Godot 4.8 | Use it. It carries the game's own messages. |
| Godot's `MultiplayerSynchronizer` and `MultiplayerSpawner` | They copy node properties to other machines. | MIT, with Godot | Part of Godot 4.8 | Do not use them. They have no step numbers and no prediction, and bolts and ribbons are lists, not nodes. |
| netfox | A shared clock, rollback and prediction for nodes, an input delay, and a weapon helper | MIT | Active. Godot 4. About 1200 stars. Its page lists 5 games on Steam. | Study it. Do not build on it. See below. |
| noray | A server that helps two machines reach each other, and relays for them when they can not | MIT | Small. Someone must run the server. | Use it only if the game gets join codes. |
| GodotSteam, with its `MultiplayerPeer` | Steam lobbies, friends, invites, and relays | MIT. The Steamworks SDK under it is closed. | Active. Godot 4. Its last change is from November 2026. | Use it for Steam play, after the prototype. |
| steam-multiplayer-peer | Steam's network layer alone | MIT | Its author paused it, and points to GodotSteam. | Do not use it. |
| Godot Rollback Netcode, with SG Physics 2D | True rollback between equal machines, with exact maths | MIT | The exact maths is for 2D only. | Do not use it. This game is 3D, and this plan needs no exact maths. |
| GGPO and GGRS, through GDExtension | True rollback, in C++ or in Rust | MIT. GGRS: MIT or Apache 2.0. | Both need native code that the game compiles. | Do not use them. They need a game that is exactly the same on every machine. |

- Every library here suits an open-source game. The game's licence already allows a build with the Steamworks SDK: see [Licensing](../../LICENSING.md "licensing").
- **netfox is the nearest library to this plan.** Its clock gives every machine the same step. It can step another player's node ahead with a guessed input. It has an input delay.
- The weapon helper in netfox starts a projectile at once on the shooter's machine, and lets the host check its start. It has no rule for hits, so the game builds the hit rule of this plan in any case.
- The host in netfox steps back, and steps the game again, when a late input arrives. The host in this plan never steps back.
- The clock in netfox is an autoload, so one Godot holds one machine. The shooting test needs a host and a joiner in one Godot.
- The game needs only a small part of netfox: the clock, and the repeated commands. netfox is MIT, so the game can take ideas and code from it, with its notice.

### Language

- The game stays in GDScript. It needs no C#, no C++, and no Rust.
- The host's game is the truth, and its pictures correct every machine at each step. So the machines do not need to compute exactly the same numbers.
- Only ships are stepped again, and that takes 0.33 ms a frame. So GDScript is fast enough.
- True rollback is the design that needs native code. It needs exact maths on every CPU, and it steps the whole game again many times a frame. This plan does not use it.
- C# also stops the web build: see [Why Godot](../engine-choice.md "engine-choice").
- GodotSteam is native code, but it comes built. The game does not compile it.

### Risks

- **The numbers come from a model, not from the game.** The shooting test comes before most of the work. If it fails, the work stops there, and the plan changes.
- **This exact mix is new.** Other games prove each part, but no game that we found mixes them with flying bolts.
- **The thrust delay can feel wrong.** With no delay the plan still works, but a dodging target at 150 ms is hit at 86 % of the offline rate.
- **Other ships can twitch when their pilot changes thrust.** olmod's players see this in Overload. Here the move is at most 0.33 m at 100 ms, and 0.1 m with the thrust delay.
- **Three and four machines add their lags.** Two joiners at 100 ms each hit a dodging target at 90 % of the offline rate.
- **Wi-Fi delays and drops messages in bursts.** The 2 extra steps cover one lost message. A longer gap moves a ship on other screens, and corrects the player's own ship.
- **The Steam Deck is measured, but only without drawing.** A host's online work takes about 2.7 ms of a 16.7 ms frame. Its frame rate with 4 views on screen is still to measure.
- **A changed game can cheat.** A joiner can claim hits up to 1 m outside the hit ball, and a host can do anything. This is fair enough among friends.
- **Different CPUs can compute slightly different numbers.** The host's pictures correct each machine at each step, so the differences stay tiny. The 1 m of the hit check covers them.
- **Damage shows after the sparks.** A hit that the host refuses shows sparks and no damage. The shooting test limits how often this happens.

### Tests

- The lag tool adds a delay, a shake to the delay, and lost messages. So every test can run as if over the internet.
- The parts that send, predict, and check are plain classes. They take the time and the messages as input, so a test runs them without a window and without a clock.
- A test steps a ship from a saved state with the same commands as the game. The ship must end where the game's ship ends.
- A test checks bolts against the nearest copy of each body, and against all 27 copies. The hits must be the same.
- A test flies scripted commands through a host and a joiner, with lag, shake, and lost messages. Each machine's own ship must match the host's game.
- The shooting test and the circling test measure the first rule. See the shooting test above.
- The play tests use two machines. One of them is a Steam Deck.

<details>
<summary>Why these choices</summary>

**The shooter's machine decides the hit.** Then a hit is what the shooter sees, and a bolt that misses on the screen can not count. The host still checks each hit against the true ship, so a changed game gains at most 1 m. Battlefield 3 decides hits on the shooter's machine for the same reason: its bullets fly for a time, and a check in the past for each bullet costs too much.

**The host does not rewind the target.** Rewind gives the shooter every hit, but the target pays. Each bolt that counts passes 5 to 10 m behind their ship on their own screen, and 10 to 20 m with the afterburner. Two ships that circle 18 m apart see each other 16 to 28 degrees from the true direction. Rewind suits instant shots. Half-Life uses it for instant shots, and not for projectiles.

**Joiners do not run ahead of the host.** In the usual design, the host's player sees the true game, and each joiner guesses the whole lag. In the model, a joiner then hits a dodging target at 79 % of the offline rate at 100 ms, and the host's player at 100 %. One shared now halves the guess, and makes it the same for both players.

**The host's game runs behind now.** So each command is there before the host's game needs it, and the host's game never steps back. A host that steps back must save and restore the bolts, the ribbons, and the drones. The cost is that damage shows 0.1 to 0.2 s after the sparks.

**Not true rollback.** In true rollback, no machine holds the truth. Every machine runs the whole game from the commands, so every machine must compute exactly the same numbers. The GGPO guide says: "The game simulation must be fully deterministic." Godot's maths can differ between a Mac and a Steam Deck, and the game uses random numbers. True rollback also steps the whole game again each frame, with its bolts and ribbons. This plan takes the good part of rollback: every machine gets every command, and guesses the late ones. The host's game stays the truth, so small differences never grow.

**Only thrust waits.** Fighting games delay every input by a few frames, to shrink the guess. Here only thrust moves the hit ball. So only thrust waits, and aim stays sharp.

**Players, not machines.** The game counts up to 4 players across all the machines, so couch play and online play mix. The messages carry a player number, not a machine number, so a machine with two players sends two players' commands. The prototype started with one player on each machine, because the first rule was hard enough with one view. Task 18 added more.

**One player hosts, not a server.** A server costs money each month, and more as players come. The game is free, so it can not pay for that. A host costs nothing. In this plan the host's player gets no head start. There is no host build without a window: players host from the game itself.

**The pause works online.** Half or more of all the players pause the game, and the host's first player can override. Every screen shows who has the menu open, so a pause from another machine does not feel broken.

**ENet first, then Steam.** ENet comes with Godot, and works on a LAN with no account. So the prototype needs nothing else. Steam is the main way to play online, but it comes after the prototype, through the GodotSteam add-on. Its lobbies, friends, and relays solve the hard part of the internet: routers that block a host. Its relays cost the project nothing.

**Not WebRTC.** WebRTC needs a server to start each connection, and a relay server for players whose routers block it. Both cost money. It is right only when the game comes to the web or the iPad, which is later.

**Our own messages, not Godot's synchronizer nodes.** Godot can copy node properties across the network by itself. But this game keeps its bolts and ribbons in plain lists, not in nodes, and it needs step numbers for every message. So the game sends its own commands, pictures, and events.

</details>

<details>
<summary>How other games do it</summary>

- **Half-Life and Source.** Other players are drawn 100 ms in the past. For instant shots, the server moves the targets back in time. For projectiles it does not: "we simply don't lag compensate projectile objects". The cost of rewind is the player who is "shot around a corner". The same paper says that QuakeWorld guessed ahead by at most 100 ms. Sources: [Bernier, 2001](https://developer.valvesoftware.com/wiki/Latency_Compensating_Methods_in_Client/Server_In-game_Protocol_Design_and_Optimization), [a copy of it](https://www.gamedevs.org/uploads/latency-compensation-in-client-server-protocols.pdf), and [Gambetta's account of lag compensation](https://www.gabrielgambetta.com/lag-compensation.html).
- **MechWarrior Online.** The server decides hits. It starts a projectile ahead by the shooter's lag, and checks the skipped part against the target's past places. Its maker says that this works because mechs turn slowly. Source: [Teymory, 2016](https://www.gamedeveloper.com/programming/why-making-multiplayer-games-is-hard-lag-compensating-weapons-in-mechwarrior-online).
- **Battlefield 3.** Its bullets fly for up to 1.5 s. So "the client does the hit detection, not the server", and the server does "a basic plausibility check". Source: [Ronacher, 2011](https://kotaku.com/networking-how-a-shooter-shoots-5869564).
- **Descent 1 and 2.** The machines are equals. Each machine sends its ship's place and its shots, and flies its own copy of every shot. The machine of the ship that is hit decides the hit. Nothing corrects for lag. Source: [the DXX-Rebirth code](https://github.com/dxx-rebirth/dxx-rebirth).
- **Overload, with olmod.** Overload is the nearest game to this one, and olmod is an add-on that its players made. It draws enemy ships ahead by the player's lag, "at the expense of ships jumping around when ships change direction". Its "sniper packets" let the server fire each shot where the shooter's machine says. Source: [olmod](https://github.com/overload-development-community/olmod).
- **Rocket League.** A player's machine draws the ball and the other cars ahead, at the time when its own input reaches the server. "The server never re-simulates", and it "will repeat the last known inputs" when an input is late. Sources: [Cone, GDC 2018](https://www.gdcvault.com/play/1024972/), and [his answer to a player](https://devtrackers.gg/rocket-league/p/bb42f194-rocket-league-netcode-question-is-your-local-client-constantly-extrapolating-the-ball-other-players).
- **Fighting games, with GGPO.** Every machine runs the whole game from every input, and steps back when a late input arrives. "The game simulation must be fully deterministic." Source: [the GGPO guide](https://github.com/pond3r/ggpo/blob/master/doc/DeveloperGuide.md).
- **Guesses ahead.** A simple guess ahead "works well for short time periods (50-250ms or so)", for things that move in mostly straight lines, such as spaceships. It breaks when things collide. Source: [Fiedler, Snapshot Interpolation](https://gafferongames.com/post/snapshot_interpolation/).
- **Exact maths.** Floating point gives the same result only from the same compiler on the same kind of CPU. Sources: [Fiedler, Floating Point Determinism](https://gafferongames.com/post/floating_point_determinism/), and [SG Physics 2D](https://gitlab.com/snopek-games/sg-physics-2d).
- **Godot libraries.** Sources: [Godot's multiplayer](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html), [netfox](https://github.com/foxssake/netfox) and [its guides](https://foxssake.github.io/netfox/), [noray](https://github.com/foxssake/noray), [GodotSteam](https://codeberg.org/godotsteam/godotsteam), [steam-multiplayer-peer](https://github.com/expressobits/steam-multiplayer-peer), [Godot Rollback Netcode](https://gitlab.com/snopek-games/godot-rollback-netcode), [GGPO](https://github.com/pond3r/ggpo), and [GGRS](https://github.com/gschup/ggrs).

This plan mixes parts that these games prove:

- From Rocket League and olmod: draw every ship at one moment, ahead of the last word from the host.
- From rollback: give every machine every command, and use the last command again for the late ones.
- From Battlefield 3: the shooter's machine says what it hit, and the host checks it.

</details>

<details>
<summary>How the numbers are worked out</summary>

- A small program flies one target with the game's own rule for speed. The speed moves toward the speed that the pilot asks for, by 60 m/s each second.
- The afterburner asks for 90 m/s, and changes the speed by 135 m/s each second.
- A shooter with perfect aim leads the target that its screen draws. It fires one bolt at 160 m/s, from 20 to 120 m away.
- The program asks three things. Does the bolt hit on the shooter's screen? Does the hit count? Where does the bolt pass on the target's screen?
- It runs 8000 shots for each design, each lag, and each kind of target.
- A steady target picks a new thrust every 0.5 to 1.5 s. A dodging target picks one every 0.2 to 0.6 s. A third target uses the afterburner half of the time.
- With no lag, the shooter hits the steady target with 45 % of the shots, the dodging target with 40 %, and the third target with 34 %. The target changes course while the bolt flies, so perfect aim also misses.
- The table gives each hit rate as a share of those rates.
- The worst error of this plan is worked out by hand. A pilot who reverses full thrust changes the push by 120 m/s each second.
- Over n guessed steps of 1/60 s, that moves the ship 120 × n × (n + 1) / 2 / 3600 m.
- A machine guesses 3, 4, or 6 steps at a lag of 50, 100, or 150 ms. With the thrust delay, it guesses 1, 2, or 4 steps of thrust.
- With the afterburner, the worst change of push is 195 m/s each second.
- The model blends each correction over 0.1 s, as the plan does.
- The model has no lost messages and no shake. It fires single bolts, not streams. The shooting test measures the game with all of these.
- The times in the Cost section are from Godot 4.8 on an Apple M1, without a window.

</details>

## Later

- [>] Fly bots online, as players that sit at the host's machine
- [>] A vote of all players to change the shared settings
- [>] Players on the web and the iPad, with WebRTC and its servers
- [>] Host on a public address from the Mac app, or from a PC
- [>] More than 4 ships online
- [>] Draw another ship's bolt from its muzzle, and let it catch up with its true place

## Open questions

The prototype answers these, with players who fly it:

- How long is the thrust delay? This plan starts at 2 steps. The prototype lets you feel 0 to 3 steps.
- How far does the host favour the shooter? This plan allows 1 m outside the hit ball. A smaller number refuses more good shots at high lag.

## Decisions

Made with the user on 17 December 2026:

- Steam is the main way to find each other, talk, and play online. LAN and a typed address are enough for players without Steam. No join code.
- The game code stays apart from the connection, so that other ways can come later, such as hosting from the Mac app on a public address.
- Up to 4 players in all, across couch and online play, on any number of machines.
- A slow connection shows a flag to every player, and an icon to the slow player. The host refuses a joiner with very high lag, and drops a player whose connection stays too bad for too long.
- Over Steam, joiners link directly. Over ENet, the host passes messages between joiners.
- Bots fly online, but not in the first online version.
- The game pauses online when half or more of the players vote, and the host's first player can override.
- The host owns the shared settings. A vote can come later.
- The web and the iPad come later.
- No host build without a window.
- The user sets up the Steam page.
