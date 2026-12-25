# Finite Space

Finite Space is a free, open-source space shooter. You fly a ship that moves and turns freely in every direction, in space that loops back on itself.

Fly far enough along one direction and you return to where you started. Some directions loop after a short distance and some after a long one, so you see the same ship many times: once close by, and again further away.

- **The project** is on GitHub at [github.com/method-run/idk-finite-space](https://github.com/method-run/idk-finite-space): the code, the releases, and the issues.
- **Play it:** see [Download](./docs/download.md "download") for Linux and Steam Deck, Windows, and macOS.
- **The game** is a [Godot](https://godotengine.org/) project in [game/](./game/README.md "game").
- **Steam builds** are for contributors who test online play over Steam: see [Steam builds](./docs/steam-builds.md "steam-builds"). The builds on GitHub have no Steam, and play online by address.
- **The plan** is on these pages. Read it as a site at [method-run.github.io/idk-finite-space](https://method-run.github.io/idk-finite-space/), or run `npm install`, then `npm run plans`, to see it at http://127.0.0.1:4747/.
- **Licence:** the code is free under the GNU AGPL 3.0 or later, and the art and docs under CC BY-SA 4.0. Both require credit and share-alike. See [Licensing](./LICENSING.md "licensing").

## What it looks like

Four players share one screen. Players 1 and 2 circle each other and fire bursts. The glow at the edge of a screen shows where a sound comes from. Player 3 burns the afterburner and leaves a wall of light, and player 4 flies beside it.

![Four players on one screen](./docs/media/four-players.png)

![Four players on one screen, a moment earlier](./docs/media/four-players-2.png)

Energy has a colour. You sweep it around the colour wheel, and a shield blocks light of a colour close to its own. Here the tracking view follows a ship toward a wall of light. The rings and the dot show how its shots curve with the noodle.

![The tracking view, behind a ship that flies toward a wall of light](./docs/media/tracking-view.png)

A drone bursts into its 20 faces. Before it bursts, it ticks like a Geiger counter, and then it dings.

![A drone that bursts into triangle shards, in front of a wall of light](./docs/media/drone-burst.png)

One ship, seen from outside. It has a shield in front. The shield shrinks while the ship fires. The afterburner moves the shield to the back and leaves a ribbon of light in the colour of its energy, which fades from its tip. Click a picture to see the video, with sound.

| From the side | Beside the ship | From behind |
|---|---|---|
| [![The ship from the side](./docs/media/side.gif)](https://method-run.github.io/idk-finite-space/docs/media/side.mp4) | [![The ship, seen from beside it as it flies](./docs/media/tracking.gif)](https://method-run.github.io/idk-finite-space/docs/media/tracking.mp4) | [![The ship, seen from behind as it burns](./docs/media/rear.gif)](https://method-run.github.io/idk-finite-space/docs/media/rear.mp4) |

## Parts

<!-- idk-plans:children:start (generated) -->
- [Download](./docs/download.md "download"): Download the newest build of the game for Linux and Steam Deck, Windows, or macOS. The game is in early development.
- [Privacy](./docs/privacy.md "privacy"): What the game collects about you: nothing. What other players see while you play online, and the rules for any future telemetry.
- [The game](./game/README.md "game"): The Godot project. It holds the ship, the weapons, the pilots, and the levels.
- [Milestones](./docs/milestones/README.md "milestones"): The steps that we build the game in. Each milestone ends with something that you can fly and test.
- [Why Godot](./docs/engine-choice.md "engine-choice"): The game uses Godot 4 with GDScript. Godot is open source, it exports to every target platform, and custom shaders are easy to write.
- [Licensing](./LICENSING.md "licensing"): The code is free under the GNU AGPL 3.0 or later. The art, sound, levels, and docs are free under CC BY-SA 4.0. Both require credit, and both require that changed versions are shared on the same terms.
<!-- idk-plans:children:end -->
