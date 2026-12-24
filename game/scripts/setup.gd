class_name Setup
extends RefCounted
## Settings for the whole game, which any player can change in their menu. They last until the game quits.
##
## For tests, the command line sets them too: "bots=0", "drones=20", "difficulty=4", "bots-fight", "real-inertia",
## "win=kills:10", "win=lives:3", or "snake", after "--".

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
## Each bot's own difficulty, by bot number, from the start screen. A bot past the end of the list takes difficulty.
## The menu's difficulty is for every bot, so it empties the list. See difficulty_of().
static var bot_difficulties: Array[int] = []
## When this is true, bots attack the nearest ship, other bots too. Otherwise they attack only players.
static var bots_fight := false
## When this is true, ships in the black hole level keep their speed when they coast, and the hole's pull adds to it.
## Thrust adds speed, up to top speed in its own direction. It is hard to fly, so only the command line sets it, for
## testing. Bots do not fly well with it. See Game.set_frame() and ShipState._move_with_inertia().
static var real_inertia := false
## The mode: true for Snake, false for Classic. Snake plays only in the top-down levels. The other levels play Classic.
## See Snake.
static var snake := false

## How the game is won. See Match. One of WIN_RULES: none, kills (first to win_count kills), or lives (win_count
## lives each; the last ship that flies wins).
static var win_rule := &"none"
static var win_count := 10
const WIN_RULES: Array[StringName] = [&"none", &"kills", &"lives"]
## The count that each rule starts with.
const WIN_COUNTS := {&"none": 0, &"kills": 10, &"lives": 3}

static var _read := false


## Reads the command line, once.
static func read_command_line() -> void:
	if _read:
		return
	_read = true
	for arg in OS.get_cmdline_user_args():
		if arg == "bots-fight":
			bots_fight = true
		if arg == "real-inertia":
			real_inertia = true
		if arg == "snake":
			snake = true
		if arg.begins_with("bots="):
			bots = clampi(arg.trim_prefix("bots=").to_int(), 0, MOST_BOTS)
		elif arg.begins_with("difficulty="):
			difficulty = clampi(arg.trim_prefix("difficulty=").to_int(), 0, DIFFICULTIES.size() - 1)
		elif arg.begins_with("win="):
			var parts := arg.trim_prefix("win=").split(":")
			if StringName(parts[0]) in WIN_RULES:
				win_rule = StringName(parts[0])
				win_count = maxi(parts[1].to_int(), 1) if parts.size() > 1 else WIN_COUNTS[win_rule]
		elif arg.begins_with("drones="):
			drones = clampi(arg.trim_prefix("drones=").to_int(), 0, MOST_DRONES)


## How many drones fly with this many players, in a level that has level_drones of its own. Snake has none: drones are
## there to be shot.
static func drone_count(level_drones: int, player_count: int) -> int:
	if Snake.active():
		return 0
	if drones >= 0:
		return drones
	return roundi(level_drones * (Screens.MOST_PLAYERS + 1 - clampi(player_count, 1, Screens.MOST_PLAYERS)) / float(Screens.MOST_PLAYERS))


## How skilled the bots are, from 0 to 1. At 1, a bot's ship can do all that a player's ship can.
static func skill() -> float:
	return difficulty / float(DIFFICULTIES.size() - 1)


## The ways to win that the menu steps through, as [rule, count].
const WIN_CHOICES := [[&"none", 0], [&"kills", 5], [&"kills", 10], [&"kills", 20], [&"lives", 1], [&"lives", 3], [&"lives", 5]]


## Steps the win setting through WIN_CHOICES.
static func step_win(direction: int) -> void:
	var at := WIN_CHOICES.find([win_rule, win_count if win_rule != &"none" else 0])
	if at < 0:
		# The start screen has more counts than the menu. Step from the nearest choice of the same rule.
		at = WIN_CHOICES.find_custom(func(choice: Array) -> bool: return choice[0] == win_rule and choice[1] >= win_count)
		if at < 0:
			at = WIN_CHOICES.find_custom(func(choice: Array) -> bool: return choice[0] == win_rule)
		if direction > 0 and WIN_CHOICES[at][1] > win_count:
			at -= 1
	var next: Array = WIN_CHOICES[posmod(at + direction, WIN_CHOICES.size())]
	win_rule = next[0]
	win_count = maxi(next[1], 1)


## The value of the win setting, as the menu's Game length shows it. With lives, the last ship standing wins.
static func win_text() -> String:
	match win_rule:
		&"kills":
			return "First to %d kills" % win_count
		&"lives":
			return "%d %s each" % [win_count, "life" if win_count == 1 else "lives"]
	return "No limit"


## The value of the drones setting, as the menu shows it.
static func drones_text() -> String:
	return "The level's own" if drones < 0 else str(drones)


## Steps the drones setting: from the level's own, to 0, 1, 2, and on up to MOST_DRONES.
static func step_drones(direction: int) -> void:
	drones = clampi(drones + direction, -1, MOST_DRONES)


## The difficulty of one bot, by its number: its own from the start screen, or else the difficulty for every bot.
static func difficulty_of(bot: int) -> int:
	return bot_difficulties[bot] if bot >= 0 and bot < bot_difficulties.size() else difficulty


## How skilled one bot is, from 0 to 1. See skill().
static func skill_of(bot: int) -> float:
	return difficulty_of(bot) / float(DIFFICULTIES.size() - 1)
