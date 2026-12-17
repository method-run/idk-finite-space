---
id: online-multiplayer
title: "10: Online multiplayer"
summary: Players on different machines fly in one game. One player hosts, and the others join over a LAN, by address, or through Steam. Each machine can still have split screen.
parent: milestones
kind: plan
order: 10
tags: [system/milestones/online-multiplayer]
aliases: ["10: Online multiplayer"]
---
# Milestone 10: Online multiplayer

Players on different machines fly in one game. One player's machine hosts the game, and the other machines join it. Each machine can still have up to 4 players in split screen.

## Tasks

- [ ] Split the game from the screens: one part steps the game, and another part draws each player's view
- [ ] Number each step of the game, and name each player by their machine and their seat on it
- [ ] Add a lag tool for tests: it delays, shakes, and drops the messages between machines
- [ ] Fly two machines on a LAN: one hosts, one joins, and both see the ships and the bolts
- [ ] Predict your own ship on your own machine, and correct it when the host's answer comes
- [ ] Show your own bolts at once, and let the host make up for your lag when it decides hits
- [ ] Send the rest of the game: ribbons, drones, bursts, hue walls, the black hole, and the wormhole
- [ ] Play split screen on each machine, with up to 8 ships in the game
- [ ] Make the menu, the settings, the scores, and the pause work across machines
- [ ] Add Host and Join to the start screen, with the start screen rework of milestone 11
- [ ] Join over the internet by address, with UPnP to open the host's port
- [ ] Handle players who leave, lose their connection, or join during play
- [ ] Find and join games through Steam: lobbies, friends, and invites, with Steam's relays
- [ ] Measure the traffic, and the frame rate of a Steam Deck that hosts 8 ships
- [ ] Play it over the internet, and tune it

## How it works

### The host

- One player's machine hosts the game. It runs the whole game, as one machine does today: the pilots, the ships, the bolts, the ribbons, the drones, the bots, and the black hole.
- The other machines join the host. Each one sends its players' commands to the host, and shows what the host sends back.
- The host decides every hit, every kill, and every score. So two machines never disagree about who won.
- The project runs no servers, so online play costs nothing to run. A free game can not pay for servers that grow with its players.
- When the host quits, the game ends for everyone. A new host does not take over.

### The first step: two machines on a LAN

The first step proves the approach before the rest is built.

- Two machines on one LAN, with one player on each.
- One machine starts with `host` on the command line. The other starts with `join=ADDRESS`.
- The noodle level, with no drones and no bots.
- Both players see both ships move and fire. The host decides the hits.
- The lag tool adds 100 ms each way, so that the step tests a real internet connection, not only a LAN.

The step succeeds when your own ship feels the same as it does alone, and other ships move smoothly.

### Commands and steps

- The game steps 60 times a second, on every machine. Each step has a number.
- Each pilot already turns its input into a ship command each step. Online, a player's machine sends that command to the host, with its step number.
- Each message also carries the last few commands again, so that one lost message loses no command.
- On the host, a player on another machine is one more pilot. Its command is the one that came from their machine for that step. If none came, the host uses the last command again.
- Bots run only on the host. Their commands do not travel.

### What the host sends

- 30 times a second, the host sends each machine a picture of the game, with the step number.
- For each ship: its place, its facing, its speed, its fall speed, its turn, its colour, its health, its power, its shield, and whether it is alive, burns its afterburner, or is mirrored.
- For each drone: its place, its colour, and its health.
- New points of each ribbon, as the ship lays them.
- Events, as they happen: a bolt fires, a ship or drone is hit, a ship is destroyed, a drone bursts, and a ship comes back.
- Scores and settings, when they change.
- The host also sends the last step of each player's command that it has used. A machine needs this to correct its own ship.

With 8 ships and 30 drones, a picture is about 1 KB. At 30 a second, each machine gets about 30 KB a second. A host with 7 other machines sends about 2 Mbit a second. A home connection can send this. Packed numbers can make it smaller if the tests show a need.

### Your own ship

- Your own machine moves your own ship at once, from your own commands. It does not wait for the host. So your ship feels the same online as it does alone.
- Your machine keeps the commands that the host has not used yet.
- When a picture comes, your machine puts your ship where the host says, and steps it again with each command that the host has not used yet. Most of the time, the ship ends where it already was, and you see nothing.
- When they differ, as after a bump with another ship, your machine eases your ship to the right place over a few frames, so that it does not jump.
- The ship's physics, gravity, and the wormhole depend only on the ship and its commands. So the prediction is right most of the time, in the black hole level too.

### Other ships

- Your machine shows other ships 100 ms in the past, between the last two pictures from the host. So they move smoothly, even when a message is late.
- This blend goes the short way across the edges of looping space, as hits and distances do now.
- When a ship comes back, or passes through the wormhole, it jumps. It does not blend.

### Bolts and hits

- When you fire, your machine shows your bolt at once, and plays its sound. The host fires its own bolt, which decides the hit.
- Your bolt and the host's bolt fly the same way, and bend the same way near the black hole, because both start from the same place. A bolt that you see miss can still hit, and the other way round, when lag is high.
- The host moves your bolt forward by your lag, up to 150 ms, before it flies. So the bolt is where you saw it, not behind your ship.
- The host does not move ships back in time to check hits. Bolts are slow enough that players lead their shots, so the gain is small, and it is costly to build.
- Hit bars, damage, and kills on your screen come only from the host's events.

### The rest of the game

- **Ribbons:** the host sends each new point. Your own ribbon starts at once from your own ship, and the host's points replace it.
- **Drones:** the host moves them. Your machine blends them, as it blends other ships.
- **Bursts and sparks:** the host sends the event. Each machine throws its own shards and sparks, because they are only for the picture.
- **Random places:** only the host picks them, for drones and for ships that come back. So the game does not need to be the same on every machine.
- **The black hole:** each machine draws the hole's bent light for its own players from the ships it shows. The hole has no state to send.
- **The wormhole:** a ship's mirror flag travels with the ship. Your machine flips your picture and your controls when your own ship passes through, at once.
- **Sounds:** each machine plays sounds from the events and the ships that it shows.

### Players on each machine

- Each machine can have up to 4 players in split screen, as today. Each player keeps their own seat: controller, colour, layout, and handicap.
- A player is named by their machine and their seat on that machine.
- The game holds up to 8 ships, bots included. The start places, today for 4 players, grow to 8.
- Each machine draws views only for its own players. Other machines' players are other ships.
- Six colours are not enough for 8 players. See the open questions.
- The idea on the Later list, where a beaten player gets some say over the winner's controls, fits this design. The host mixes two players' commands into one command for one ship.

### Settings and the pause

- The host owns the settings for everyone: the level, the bots, the drones, and the difficulty. A player on another machine asks the host to change one, and the host sends the change to everyone.
- Each player still owns their own settings: their colour, their layout, and their handicap. The host checks that two players do not take one colour.
- Online, the game does not pause. Your menu stops your own ship, and others can still hit it, as before the pause rule. One player can not stop a game for players on other machines.
- On one machine alone, the pause rule stays as it is.

### Host, join, and the start screen

- The start screen of milestone 11 gets two more choices: Host and Join.
- Host opens the game to other machines. The start screen shows every player who has joined, from every machine, in the same panels.
- Join finds a game on the LAN, takes an address, or, on Steam, opens the friends list.
- A machine can join during play. Its players come in as players do when they press A.

### Finding each other

| Way | How | Cost |
|---|---|---|
| LAN | The host announces itself on the LAN. Join lists the games it finds. | None |
| Address | The host's player tells the others their address. UPnP opens the port on the host's router, if the router allows it. | None. Some routers block it. |
| Steam | The host makes a Steam lobby. Friends join from the list, or from an invite. Steam's relays carry the messages, so no port needs to be open, and no player sees another's address. | None to run. Steam asks a one-time fee to list the game. |
| Join code | A small server gives each game a short code, and helps the two machines reach each other. | A small server to run. See the open questions. |

- The game uses Godot's own network layer, ENet, for LAN and address play. Steam play uses the same game code, with Steam's network layer under it.
- So the game code does not change with the way the players found each other.

### Tests

- The lag tool runs on any machine. It adds a delay, a shake to the delay, and lost messages. So every test can run as if over the internet.
- An automatic test starts a host and a client in one Godot, without a window. It flies scripted commands, and checks that the client's ships end where the host's ships are.
- The play tests use two machines. One of them is a Steam Deck.

<details>
<summary>Why these choices</summary>

**One player hosts, not a server.** A server costs money each month, and more as players come. The game is free, so it can not pay for that. A host costs nothing. Its drawback is that the host's player has no lag, and the others do. That is fair enough among friends. A server can come later from the same code: the host's code runs without a window. Anyone can run one, at their own cost.

**The host decides, not every machine.** The other choice is rollback: every machine runs the whole game from every player's commands, and steps back when a late command comes. Rollback needs a game that runs exactly the same on every machine. This game does not: it uses random numbers, and Godot's maths can differ a little between machines. Rollback also steps the whole game again, several steps at a time. With ribbons, bolts, and 30 drones, that is too much work for a Steam Deck in GDScript. Rollback suits fighting games with 2 players. A shooter with 8 ships suits a host.

**Predict only your own ship.** Your own ship is what you feel. Other ships, a few steps late, look smooth and feel right. To predict one ship costs little.

**No moving back in time for hits.** Games with instant shots need it, because the shot hits where you point. Here bolts fly for up to 2 seconds, and players aim ahead of a ship. The host moves only your bolt forward by your lag. This is simple, and it gets most of the gain.

**No pause online.** The pause rule lets half the players stop the game. Online, a player on one machine would stop a game for players on another, who do not see their menu. That feels broken. On one machine, the players sit together, so the rule works.

**ENet first, then Steam.** ENet comes with Godot, and works on a LAN with no account. So the first step needs nothing else. Steam comes later, through the GodotSteam add-on. Its lobbies, friends, and relays solve the hard part of the internet: routers that block a host. Its relays cost the project nothing.

**Not WebRTC.** WebRTC needs a server to start each connection, and a relay server for players whose routers block it. Both cost money. It is right only if the game comes to the web. See the open questions.

**Our own messages, not Godot's synchronizer nodes.** Godot can copy node properties across the network by itself. But this game keeps its bolts and ribbons in plain lists, not in nodes, and it needs step numbers for prediction. So the game sends its own picture of the game. Add-ons such as netfox do prediction, but they expect their own step loop and node layout. The game needs only a small part of that.

</details>

## Open questions

- Is Steam the main way to play online? If so, the game needs a Steam page first, and Steam asks a one-time fee.
- Do players without Steam need a join code? That needs a small server, which costs a little each month. Or is a LAN and an address enough for them?
- How many ships can a game have? This plan says 8. Six colours are not enough for 8 players: more colours, or teams?
- Does the game pause online at all? This plan says no. Another choice: only the host can pause, for everyone.
- Who can change the settings online: only the host, or any player, as on one machine?
- Does the game come to the web, or to the iPad, with players on other machines? Then WebRTC, and its servers, come back into the plan.
- Do we publish a host build without a window, so that players can run their own servers?
- How far does the host favour the shooter? This plan moves a bolt forward by up to 150 ms of the shooter's lag.
