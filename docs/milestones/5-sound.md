---
id: sound
title: "5: Sound"
summary: Sound effects for shots, explosions, engines, joining, and the menus. 3D sound with one player, and glowing screen edges that show where sounds come from in split screen.
parent: milestones
kind: plan
order: 5
tags: [system/milestones/sound]
aliases: ["5: Sound"]
---
# Milestone 5: Sound

<!-- idk-plans:progress:start (generated) -->
◐ 88% (8/9)
<!-- idk-plans:progress:end -->

## Tasks

- [x] Play shots, explosions, menu clicks, and Begin, with the sounds made in jsfxr
- [x] Make join sounds and engine hums by code, in three versions each
- [x] Make each ship's engine hum louder with thrust and higher with speed
- [x] Make sounds higher as they come closer and lower as they go away, as the blue and red shift
- [x] Play 3D sound with one player
- [x] Show where sounds come from, with a glow on the screen's edges, with one player and in split screen
- [x] Choose the join sound and the engine hum from the three versions of each: join 3, the rising sweep, and engine 1, the soft low hum
- [x] Test two ships circling each other at about 18 m, where a ship takes up a tenth of the view
- [ ] Play it, and tune the volumes and the glow

## How it works

- **The sounds:** shots, explosions, Begin, and the menu clicks are made in jsfxr. Their jsfxr settings are in `game/sounds/sfxr`, to open in jsfxr and change. The join sounds and the engine hums are made by `game/tools/make_sounds.gd`.
- **Who hears a sound:** the player nearest to it. A sound is at full volume within 20 m, and fades out to the draw distance, 300 m.
- **Pitch:** a sound coming closer is higher, and going away lower, up to half an octave at the full shift. The shift is the same as the blue and red shift that you see.
- **Engines:** each ship hums while it thrusts or turns. The hum is as loud as the thrust, softer for turning, pitching, and rolling (up to 40% of full thrust), and silent when the ship does neither. It fades in and out in a fifth of a second. Speed makes it higher. Your own engine is a little quieter. The hum plays higher than how it was made, from about 70 Hz at rest to 105 Hz at full speed, as laptop and Steam Deck speakers barely play lower notes.
- **One player:** sounds are 3D. Each comes from where you see its source, through the bend.
- **Split screen:** sounds are not panned, as several players share the speakers.
- **The glow:** with one player and in split screen, a blob of light intrudes from outside the edge of your screen, toward each sound near you. Every player sees the sounds near them, also the shots and engines of other players. It sits where the line from the centre of your screen toward the sound leaves the screen. A sound straight ahead or behind shows at the bottom middle. Each kind of sound has a colour:
  - shots red, as the most dangerous
  - explosions orange
  - engines purple

  A blob is an oval along the edge. It is as bright and as deep as its sound is loud, and reaches at most about 55 pixels into the screen. Each kind of sound has its own strength: an explosion is the deepest, a ship that fires on is a little less, and an engine is shallow even close by. It is also wider the closer its source is: round for a source 250 m away, and up to four times as wide as it is deep within about 17 m. So a quiet engine close by makes a long, shallow arc along the edge. Its outline wobbles. The colours of blobs that overlap add together. The sounds of one source share a blob, so a ship that fires makes one red blob, not one for each bolt. Your own shots and engine do not glow. An explosion's blob lingers for about a second, so that it shows; other blobs fade in a fraction of a second.
