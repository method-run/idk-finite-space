class_name Setup
extends RefCounted
## Settings for the whole game, which any player can change in their menu. They last until the game quits.
##
## For tests, the command line sets them too: "bots=0", "drones=20", "difficulty=4", "orbit-feel=2", or "bots-fight",
## after "--".

## The most bots, and the most drones, that a game can have.
const MOST_BOTS := 4
const MOST_DRONES := 30

## How many bots fly in the game.
static var bots := 1
## How many drones float in the game. -1 means the level's own number, with fewer as players join.
static var drones := -1

## How hard the bots are, from 0 to the last of DIFFICULTIES. See skill().
static var difficulty := 0
const DIFFICULTIES: Array[String] = ["Easiest", "Easy", "Medium", "Hard", "Hardest"]
## When this is true, bots attack the nearest ship, other bots too. Otherwise they attack only players.
static var bots_fight := false
## How ships coast in the black hole level, for trying each in play. See Game._set_frame() and Ship._move().
## - Hold still: a ship that coasts slows to a stop, as everywhere else.
## - Rocks carry you: near a big rock, a ship that coasts slows to the rock's speed, and the hole does not pull it.
## - Space flows: a ship that coasts slows to the speed of an orbit at its place, so all of space flows round the
##   hole, except near the hole itself.
## - Real inertia: a ship keeps its speed when it coasts. Thrust adds speed, up to top speed in its own direction.
static var orbit_feel := 0
const ORBIT_FEELS: Array[String] = ["Hold still", "Rocks carry you", "Space flows round the hole", "Real inertia"]
const HOLD_STILL := 0
const ROCKS_CARRY := 1
const SPACE_FLOWS := 2
const REAL_INERTIA := 3

static var _read := false


## Reads the command line, once.
static func read_command_line() -> void:
	if _read:
		return
	_read = true
	for arg in OS.get_cmdline_user_args():
		if arg == "bots-fight":
			bots_fight = true
		if arg.begins_with("bots="):
			bots = clampi(arg.trim_prefix("bots=").to_int(), 0, MOST_BOTS)
		elif arg.begins_with("difficulty="):
			difficulty = clampi(arg.trim_prefix("difficulty=").to_int(), 0, DIFFICULTIES.size() - 1)
		elif arg.begins_with("orbit-feel="):
			orbit_feel = clampi(arg.trim_prefix("orbit-feel=").to_int(), 0, ORBIT_FEELS.size() - 1)
		elif arg.begins_with("drones="):
			drones = clampi(arg.trim_prefix("drones=").to_int(), 0, MOST_DRONES)


## How many drones fly with this many players, in a level that has level_drones of its own.
static func drone_count(level_drones: int, player_count: int) -> int:
	if drones >= 0:
		return drones
	return roundi(level_drones * (Screens.MOST_PLAYERS + 1 - clampi(player_count, 1, Screens.MOST_PLAYERS)) / float(Screens.MOST_PLAYERS))


## How skilled the bots are, from 0 to 1. At 1, a bot's ship can do all that a player's ship can.
static func skill() -> float:
	return difficulty / float(DIFFICULTIES.size() - 1)


## The text for the drones setting.
static func drones_text() -> String:
	return "Drones: the level's own" if drones < 0 else "Drones: %d" % drones


## Steps the drones setting: from the level's own, to 0, 1, 2, and on up to MOST_DRONES.
static func step_drones(direction: int) -> void:
	drones = clampi(drones + direction, -1, MOST_DRONES)
