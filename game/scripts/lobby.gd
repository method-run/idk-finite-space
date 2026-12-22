class_name Lobby
extends RefCounted
## The start screen's state, in one plain object: the players, what each one chose, and the settings for everyone.
##
## The start screen only reads the lobby. It changes it only through set_choice(), vote(), set_ready(), set_shared(),
## add_player(), and remove_player(). Each change sends changed. to_dict() and from_dict() turn the lobby into plain
## data and back, so that online play can send it to other machines.
##
## A player on this machine has a seat: their controller, their keyboard, and their layouts. See Seat. The lobby keeps
## each seat's colour, ship, handicap, controller, keyboard, and starter layout the same as its player's choices, and
## Seat.all in player order. local_seats() gives the seats to the world.
##
## At most one player on this machine has the keyboard. Any player can be that player, not only player 1. The others
## play on controllers.
##
## A player who is ready and changes one of their own choices is not ready any more: set_choice() and vote() see to it.
##
## The settings for everyone are the mode, how a match ends, the bots, and the hazards. Every player on this machine
## can change them: see can_change_shared(). When the match starts, start_match() writes them into Setup.

signal changed

## The lobby that lasts while the game runs, so that the players and their choices stay when a match ends.
static var current: Lobby

const MODES: Array[String] = ["free_for_all", "team_match", "story_mode"]
const MODE_NAMES := {"free_for_all": "Free for all", "team_match": "Team match", "story_mode": "Story mode"}
## The modes that work now. The others show as coming soon, and no one can choose them.
const PLAYABLE_MODES: Array[String] = ["free_for_all"]

## How a match ends: never, when a ship reaches a number of kills, or when only one ship has lives left. The world
## reads the rule from Setup.win_rule and Setup.win_count, and does the counting.
const RULES: Array[String] = ["none", "kills", "lives"]
## The count that each rule starts with, as in Setup's own, and the most that it can be. "none" has no count.
const RULE_COUNTS := {"none": 0, "kills": 10, "lives": 3}
const MOST_COUNTS := {"none": 0, "kills": 50, "lives": 10}
## The counts that the start screen steps through, for each rule.
const COUNT_STEPS := {"kills": [1, 2, 3, 5, 10, 15, 20, 25, 30, 40, 50], "lives": [1, 2, 3, 4, 5, 7, 10]}

## The hazard levels, from none to the most. For now each level sets the number of drones. Later it can set asteroids
## too.
const HAZARDS: Array[String] = ["None", "Few", "Normal", "Many", "Most"]
## The drones of each hazard level, as Setup.drones takes them: -1 is the level's own number, fewer as players join.
const HAZARD_DRONES: Array[int] = [0, 3, -1, 20, 30]
const NORMAL_HAZARDS := 2

## The ways that a player can play, for the Controller row of their card: the keyboard alone, the keyboard with a
## controller, or a controller alone. Left and right on the row go in this order.
const INPUTS: Array[String] = ["keyboard", "both", "controller"]

var players: Array[LobbyPlayer] = []
var mode := "free_for_all"
var rule := "none"
var rule_count := 0
## Each bot's difficulty, in bot order, as a place in Setup.DIFFICULTIES. The number of bots is its size.
var bots: Array[int] = [0]
var hazards := NORMAL_HAZARDS
## "" for a game on this machine, "host" while it hosts, or "join:ADDRESS" while it joins. Nothing sets it yet.
var online := ""

## What a player on this machine keeps when the host's lobby comes: their own controller, keyboard and layout. The
## host keeps a copy only as plain data.
const OWN_HARDWARE := ["device", "keyboard", "layout"]

## True on a machine that joins: the host owns the settings for everyone, so no player here changes them. The online
## link sets it. See can_change_shared().
var shared_by_host := false

## The number of the next player who joins.
var _next_id := 1
## The seat of each player on this machine, by player id. Seats stay on their machine, so to_dict() leaves them out.
var _seats := {}
## The controls of each player on this machine at their last change, by player id: see Seat.controls(). A change to
## them is a change of the player's choices, as a new ship is.
var _controls := {}


## The lobby of this machine. The first time, it has player 1 on the keyboard. Each time the start screen opens, the
## lobby takes in the players who joined or left during the match, and the settings that the menu changed, and every
## player is not ready again.
static func this_machine() -> Lobby:
	if current == null:
		current = Lobby.new()
	Seat.ensure_first()
	current.take_setup()
	current.take_seats()
	return current


## Matches the players on this machine to Seat.all. A player whose seat is gone leaves, and a seat with no player joins.
## Each player takes the colour, ship, handicap, controller, and layout of their seat, which the menu can change during
## a match. Every player is not ready again.
func take_seats() -> void:
	for player in local_players():
		if not _seats.get(player.id) in Seat.all:
			players.erase(player)
			_seats.erase(player.id)
	for seat in Seat.all:
		if not seat in _seats.values() and players.size() < Screens.MOST_PLAYERS:
			var player := LobbyPlayer.new()
			player.level_vote = Levels.current
			players.append(player)
			player.id = _next_id
			_next_id += 1
			_seats[player.id] = seat
	for player in players:
		player.ready = false
		var seat := seat_of(player.id)
		if seat == null:
			continue
		player.hue = seat.colour
		player.ship_kind = seat.ship_kind
		player.handicap = seat.handicap
		player.keyboard = seat.with_keyboard
		if seat.device >= 0 or player.device >= 0:
			player.device = seat.device
		player.layout = seat.pad.preset
		_controls[player.id] = seat.controls()
	_index_seats()
	changed.emit()


## Takes the bots, the hazards, and how a match ends from Setup, which the command line and the menu set.
func take_setup() -> void:
	Setup.read_command_line()
	bots.clear()
	for i in Setup.bots:
		bots.append(Setup.difficulty_of(i))
	hazards = hazards_of(Setup.drones)
	var setup_rule := String(Setup.win_rule)
	if setup_rule in RULES:
		rule = setup_rule
		rule_count = clampi(Setup.win_count, 1, MOST_COUNTS[rule]) if rule != "none" else 0
	changed.emit()


## The count after count, one step up (direction 1) or down (-1) in COUNT_STEPS, for a rule. It stops at the ends.
static func step_count(for_rule: String, count: int, direction: int) -> int:
	var steps: Array = COUNT_STEPS.get(for_rule, [])
	if steps.is_empty():
		return count
	if direction > 0:
		for step: int in steps:
			if step > count:
				return step
		return steps[-1]
	for i in range(steps.size() - 1, -1, -1):
		if steps[i] < count:
			return steps[i]
	return steps[0]


## The hazard level for a number of drones: the level's own number is Normal, and another number takes the nearest level.
static func hazards_of(drones: int) -> int:
	if drones < 0:
		return NORMAL_HAZARDS
	var nearest := 0
	for i in HAZARD_DRONES.size():
		if HAZARD_DRONES[i] >= 0 and absi(HAZARD_DRONES[i] - drones) < absi(HAZARD_DRONES[nearest] - drones):
			nearest = i
	return nearest


## Adds a player on this machine, on a controller or on the keyboard, with the first free colour. Returns the player, or
## null when the lobby is full, or when the player wants the keyboard and another player here has it.
func join_here(device: int, keyboard := false) -> LobbyPlayer:
	var player := LobbyPlayer.new()
	player.device = device
	player.keyboard = keyboard
	player.hue = next_free_hue(-1, 1, 0)
	player.level_vote = Levels.current
	return add_player(player)


## Adds a player, if there is room: up to Screens.MOST_PLAYERS on every machine. A player who comes with an id that no
## other player has keeps it, so the host can give each player their id, and set their machine_number first. A player on this machine gets a seat:
## for_seat, or a new seat in Seat.all with their controller and keyboard. A new controller brings the layout saved for
## its kind. A colour that another player has changes to a free one. Returns the player, or null when there is no room,
## or when the player wants the keyboard and another player on this machine has it.
func add_player(player: LobbyPlayer, for_seat: Seat = null) -> LobbyPlayer:
	if players.size() >= Screens.MOST_PLAYERS or player in players:
		return null
	if player.on_this_machine and player.keyboard and keyboard_player() != null:
		return null
	if player.id <= 0 or find(player.id) != null:
		player.id = _next_id
	_next_id = maxi(_next_id, player.id + 1)
	if not is_hue_free(player.hue, player.id):
		player.hue = next_free_hue(player.hue, 1, player.id)
	players.append(player)
	if player.on_this_machine:
		var seat := for_seat
		if seat == null:
			# The seat takes the keyboard in _put_in_seat(), once it has its place, so that it gets the keys saved for
			# its player number.
			seat = Seat.new(maxi(player.device, -1), false, player.hue)
			Seat.all.append(seat)
			player.layout = seat.pad.preset
		_seats[player.id] = seat
		_put_in_seat(player)
	_index_seats()
	changed.emit()
	return player


## Takes a player out. A player on this machine leaves their seat, so their controller or the keyboard is free to join
## again. Returns false when there is no such player.
func remove_player(id: int) -> bool:
	var player := find(id)
	if player == null:
		return false
	_forget(player)
	_index_seats()
	changed.emit()
	return true


## Changes one of a player's own choices: "ship_kind", "hue", "handicap", "device", "input" (one of INPUTS), "layout",
## or "controls" (their controller layout and keys, as Seat.controls() gives them). A choice that does not fit is
## refused, such as a colour that another player has, or a controller that another player has. A player who is ready
## and changes a choice is not ready any more. The same value again changes nothing. Returns true when the choice is
## taken.
func set_choice(id: int, key: String, value: Variant) -> bool:
	var player := find(id)
	if player == null:
		return false
	var before := _choices_of(player)
	match key:
		"ship_kind":
			if not value in ShipKinds.ORDER:
				return false
			player.ship_kind = value
		"hue":
			if not (value is int and value >= 0 and value < Palette.COLOURS.size() and is_hue_free(value, id)):
				return false
			player.hue = value
		"handicap":
			if not value is int:
				return false
			player.handicap = clampi(value, 0, ShipStats.MOST_HANDICAP)
		"device":
			if not _fits_device(player, value):
				return false
			_use_device(player, value)
		"input":
			if not value in inputs_of(id):
				return false
			player.keyboard = value != "controller"
			if value == "keyboard":
				_use_device(player, LobbyPlayer.KEYBOARD_ONLY)
			elif player.device < 0:
				# The keyboard with a controller, before the player has one: the next free controller goes to them.
				_use_device(player, -1)
		"layout":
			if not value in PadLayout.PRESET_ORDER:
				return false
			player.layout = value
		"controls":
			# Customize changes the seat's controls as the player goes, so they are often the same already.
			var seat := seat_of(id)
			if not value is Dictionary or seat == null:
				return false
			if seat.controls() != value:
				seat.use_controls(value)
			# The controls bring their own starter layout.
			player.layout = seat.pad.preset
		_:
			return false
	_put_in_seat(player)
	if _choices_of(player) != before:
		player.ready = false
		changed.emit()
	return true


## Everything that a player chose for themselves, to see whether a choice changed it.
func _choices_of(player: LobbyPlayer) -> Array:
	return [player.ship_kind, player.hue, player.handicap, player.device, player.keyboard, player.layout, player.level_vote,
			_controls.get(player.id, {})]


## Gives a player a controller, or none: -1 for none yet, or KEYBOARD_ONLY. A new controller brings the layout saved
## for its kind.
func _use_device(player: LobbyPlayer, device: int) -> void:
	player.device = device
	var seat := seat_of(player.id)
	if seat != null:
		seat.device = maxi(device, -1)
		player.layout = seat.pad.preset


## The player on this machine who has the keyboard, or null.
func keyboard_player() -> LobbyPlayer:
	for player in local_players():
		if player.keyboard:
			return player
	return null


## The ways that a player on this machine can play now, in the order of INPUTS. The keyboard, alone or with a
## controller, needs that no other player has it. A controller alone needs that the player has one. A player who plays
## on another machine has none here.
func inputs_of(id: int) -> Array[String]:
	var out: Array[String] = []
	var player := find(id)
	if player == null or not player.on_this_machine:
		return out
	var typist := keyboard_player()
	if typist == null or typist == player:
		out.append("keyboard")
		out.append("both")
	if player.device >= 0:
		out.append("controller")
	return out


## The way that a player plays now: one of INPUTS, or "" when there is no such player.
func input_of(id: int) -> String:
	var player := find(id)
	if player == null:
		return ""
	if not player.keyboard:
		return "controller"
	return "keyboard" if player.device == LobbyPlayer.KEYBOARD_ONLY else "both"


## True when a player can have this device: a controller that no other player has, or for a keyboard player, no
## controller yet or none at all.
func _fits_device(player: LobbyPlayer, value: Variant) -> bool:
	if not value is int or value < LobbyPlayer.KEYBOARD_ONLY:
		return false
	if value < 0:
		return player.keyboard
	for other in players:
		if other != player and other.on_this_machine and other.device == value:
			return false
	return true


## A player votes for the level that they want to play. A player who is ready and changes their vote is not ready any
## more. Returns false for a level that does not exist.
func vote(id: int, level: int) -> bool:
	var player := find(id)
	if player == null or level < 0 or level >= Levels.ALL.size():
		return false
	if player.level_vote != level:
		player.level_vote = level
		player.ready = false
		changed.emit()
	return true


func set_ready(id: int, is_ready: bool) -> bool:
	var player := find(id)
	if player == null:
		return false
	player.ready = is_ready
	changed.emit()
	return true


## Changes a setting for everyone: "mode", "rule", "rule_count", "bots" (each bot's difficulty, in a list), or
## "hazards". Only a player who can_change_shared() can. A mode that is coming soon is refused. A new rule starts at its
## own count. Players who are ready stay ready. Returns true when the setting is taken.
func set_shared(id: int, key: String, value: Variant) -> bool:
	if not can_change_shared(id):
		return false
	match key:
		"mode":
			if not value in PLAYABLE_MODES:
				return false
			mode = value
		"rule":
			if not value in RULES:
				return false
			if value != rule:
				rule = value
				rule_count = RULE_COUNTS[rule]
		"rule_count":
			if not value is int or rule == "none":
				return false
			rule_count = clampi(value, 1, MOST_COUNTS[rule])
		"bots":
			if not value is Array or value.size() > Setup.MOST_BOTS:
				return false
			var list: Array[int] = []
			for difficulty: Variant in value:
				if not difficulty is int:
					return false
				list.append(clampi(difficulty, 0, Setup.DIFFICULTIES.size() - 1))
			bots = list
		"hazards":
			if not value is int:
				return false
			hazards = clampi(value, 0, HAZARDS.size() - 1)
		_:
			return false
	changed.emit()
	return true


## True when this player may change the settings for everyone: every player on this machine, offline and on the host.
## A machine that joins does not: the host owns the settings. Online, the host's machine decides who can.
func can_change_shared(id: int) -> bool:
	if shared_by_host or online.begins_with("join:"):
		return false
	var player := find(id)
	return player != null and player.on_this_machine


## True when a player can drop out: every player on this machine but its player 1, so that the start screen always
## has a player.
func can_drop_out(id: int) -> bool:
	var player := find(id)
	return player != null and player.on_this_machine and player != first_local()


## The player with this id, or null.
func find(id: int) -> LobbyPlayer:
	for player in players:
		if player.id == id:
			return player
	return null


## The player's number, from 1, in the order of every player on every machine. 0 when there is no such player.
func number_of(id: int) -> int:
	var player := find(id)
	return players.find(player) + 1 if player != null else 0


## The players on this machine, in order.
func local_players() -> Array[LobbyPlayer]:
	var out: Array[LobbyPlayer] = []
	for player in players:
		if player.on_this_machine:
			out.append(player)
	return out


## This machine's player 1, or null.
func first_local() -> LobbyPlayer:
	var here := local_players()
	return here[0] if not here.is_empty() else null


## The seat of a player on this machine, or null.
func seat_of(id: int) -> Seat:
	if _seats.has(id):
		return _seats[id]
	var player := find(id)
	if player != null and player.on_this_machine and player.seat >= 0 and player.seat < Seat.all.size():
		return Seat.all[player.seat]
	return null


## This machine's seats, in player order, for the world.
func local_seats() -> Array[Seat]:
	var out: Array[Seat] = []
	for player in local_players():
		var seat := seat_of(player.id)
		if seat != null:
			out.append(seat)
	return out


## True when there are players, and every one of them is ready.
func all_ready() -> bool:
	return not players.is_empty() and players.all(func(player: LobbyPlayer) -> bool: return player.ready)


## The players who are not ready yet, in order.
func not_ready() -> Array[LobbyPlayer]:
	var out: Array[LobbyPlayer] = []
	for player in players:
		if not player.ready:
			out.append(player)
	return out


## How many players vote for each level, in the order of Levels.ALL.
func votes() -> Array[int]:
	var counts: Array[int] = []
	counts.resize(Levels.ALL.size())
	counts.fill(0)
	for player in players:
		if player.level_vote >= 0 and player.level_vote < counts.size():
			counts[player.level_vote] += 1
	return counts


## The levels with the most votes, in the order of Levels.ALL: one level, or more when they tie. With no votes, the
## current level.
func leading_levels() -> Array[int]:
	var counts := votes()
	var most: int = counts.max() if not counts.is_empty() else 0
	var out: Array[int] = []
	if most == 0:
		out.append(Levels.current)
		return out
	for level in counts.size():
		if counts[level] == most:
			out.append(level)
	return out


## The level to play: the one with the most votes, or a random one of the levels that tie.
func pick_level(random: RandomNumberGenerator) -> int:
	var leading := leading_levels()
	return leading[random.randi_range(0, leading.size() - 1)]


## True when no player but the one with besides_id has this colour.
func is_hue_free(hue: int, besides_id: int) -> bool:
	for player in players:
		if player.id != besides_id and player.hue == hue:
			return false
	return true


## The next colour after from, in direction 1 or -1, that no other player has. Returns from when every colour is taken.
func next_free_hue(from: int, direction: int, besides_id: int) -> int:
	var count := Palette.COLOURS.size()
	for step in range(1, count + 1):
		var candidate := posmod(from + step * direction, count)
		if is_hue_free(candidate, besides_id):
			return candidate
	return from


## Starts the match: writes the settings for everyone into Setup, picks the level from the votes, puts the seats in
## player order, and clears the scores. The start screen then opens the world. Returns the level.
func start_match(random: RandomNumberGenerator) -> int:
	Setup.bots = bots.size()
	Setup.bot_difficulties.assign(bots)
	if not bots.is_empty():
		Setup.difficulty = bots[0]
	# The slider shows the level nearest to Setup's number of drones, which the menu can set to any number. That
	# number stays until a player moves the slider.
	if hazards != hazards_of(Setup.drones):
		Setup.drones = HAZARD_DRONES[hazards]
	Setup.win_rule = StringName(rule)
	# "none" has no count. Setup's own steps keep a count of at least 1, so this does too.
	Setup.win_count = maxi(rule_count, 1)
	Levels.current = pick_level(random)
	Seat.all.assign(local_seats())
	Seat.reset_scores()
	return Levels.current


## Online, on the host: applies a change that a player on another machine made, as their own machine would: action
## "choice" calls set_choice(), "vote" calls vote() (value is the level), and "ready" calls set_ready() (key is not
## used). Every check of those functions holds, so the host takes nothing that a player could not do on their own
## machine. Settings for everyone never come from another machine: only the host changes them. Returns true when the
## change is taken.
func apply_remote(id: int, action: String, key: String, value: Variant) -> bool:
	var player := find(id)
	if player == null:
		return false
	match action:
		"choice":
			return set_choice(id, key, value)
		"vote":
			return value is int and vote(id, value)
		"ready":
			return value is bool and set_ready(id, value)
	return false


## Online, on a machine that joins: takes the lobby that the host sent, in place, so the start screen keeps its lobby.
## A player whose machine_number is this_machine is on this machine. They keep their own controller, keyboard and
## layout: see OWN_HARDWARE. The host gives the ids, so a player here is found by
## their seat, the place in Seat.all that the host keeps for them, and takes the host's id. Players here keep their
## seats, and take the host's copy of their choices. Players that the host no longer has leave. Then changed() comes
## once.
func apply_dict(data: Dictionary, this_machine: int) -> void:
	var sent := Lobby.from_dict(data)
	var result: Array[LobbyPlayer] = []
	var seats := {}
	var controls := {}
	# The loop gives players new ids as it goes, so it finds them by what they had before it.
	var by_seat := {}
	var by_id := {}
	for player in players:
		by_id[player.id] = player
		if _seats.has(player.id):
			by_seat[Seat.all.find(_seats[player.id])] = player
	var old_seats := _seats.duplicate()
	for incoming in sent.players:
		incoming.on_this_machine = incoming.machine_number == this_machine
		var player: LobbyPlayer = by_seat.get(incoming.seat) if incoming.on_this_machine else by_id.get(incoming.id)
		if player == null or player in result or (not incoming.on_this_machine and player.on_this_machine):
			if incoming.on_this_machine:
				# The host has a player for a seat that this machine does not have. It can not play here.
				continue
			player = LobbyPlayer.new()
		var old_id := player.id
		for key: String in incoming.to_dict():
			if not (incoming.on_this_machine and key in OWN_HARDWARE):
				player.set(key, incoming.get(key))
		if player.on_this_machine:
			seats[player.id] = old_seats[old_id]
		else:
			player.seat = -1
			if _controls.has(old_id):
				controls[player.id] = _controls[old_id]
		result.append(player)
	for id: int in _seats:
		if not _seats[id] in seats.values():
			Seat.all.erase(_seats[id])
	players = result
	_seats = seats
	_controls = controls
	_index_seats()
	for player in local_players():
		_put_in_seat(player)
	mode = sent.mode
	rule = sent.rule
	rule_count = sent.rule_count
	bots = sent.bots
	hazards = sent.hazards
	_next_id = maxi(_next_id, sent._next_id)
	changed.emit()


## Online, on the host: takes out every player of a machine that left. Returns how many players left.
func remove_machine(machine_number: int) -> int:
	var leaving := players.filter(func(player: LobbyPlayer) -> bool: return player.machine_number == machine_number)
	for player: LobbyPlayer in leaving:
		_forget(player)
	if not leaving.is_empty():
		_index_seats()
		changed.emit()
	return leaving.size()


## Takes a player out, and frees their seat if they have one here, with no signal.
func _forget(player: LobbyPlayer) -> void:
	players.erase(player)
	if _seats.has(player.id):
		Seat.all.erase(_seats[player.id])
		_seats.erase(player.id)
	_controls.erase(player.id)


## The lobby as plain data, for another machine. Seats stay on this machine.
func to_dict() -> Dictionary:
	var list: Array = []
	for player in players:
		list.append(player.to_dict())
	return {
		"players": list, "mode": mode, "rule": rule, "rule_count": rule_count, "bots": Array(bots), "hazards": hazards,
		"online": online, "next_id": _next_id,
	}


## A lobby from what to_dict() gave. A value that is missing, or of the wrong type, keeps its default.
static func from_dict(data: Dictionary) -> Lobby:
	var lobby := Lobby.new()
	for entry: Variant in data.get("players", []):
		if entry is Dictionary:
			lobby.players.append(LobbyPlayer.from_dict(entry))
	var text := func(key: String, fallback: String) -> String:
		return data[key] if data.get(key) is String else fallback
	var number := func(key: String, fallback: int) -> int:
		return int(data[key]) if data.get(key) is int or data.get(key) is float else fallback
	lobby.mode = text.call("mode", lobby.mode)
	lobby.rule = text.call("rule", lobby.rule)
	lobby.rule_count = number.call("rule_count", lobby.rule_count)
	lobby.hazards = number.call("hazards", lobby.hazards)
	lobby.online = text.call("online", lobby.online)
	lobby._next_id = number.call("next_id", lobby._next_id)
	if data.get("bots") is Array:
		lobby.bots.clear()
		for difficulty: Variant in data["bots"]:
			if difficulty is int or difficulty is float:
				lobby.bots.append(int(difficulty))
	return lobby


## Gives a player's choices to their seat, for the world: the colour, the ship, the handicap, the keyboard, Keyboard
## only, and the starter layout. A layout that the player already has stays as it is, with any buttons that they
## changed. Then the lobby notes the seat's controls, to see the next change.
func _put_in_seat(player: LobbyPlayer) -> void:
	var seat := seat_of(player.id)
	if seat == null:
		return
	seat.colour = player.hue
	seat.ship_kind = player.ship_kind
	seat.handicap = player.handicap
	if seat.with_keyboard != player.keyboard:
		seat.use_keyboard(player.keyboard)
	# A player on Keyboard only keeps to it during the match too: see World._player_of_event().
	seat.keyboard_only = player.device == LobbyPlayer.KEYBOARD_ONLY
	if seat.pad.preset != player.layout:
		seat.pad.use_preset(player.layout)
		seat.save_pad()
	_controls[player.id] = seat.controls()


## Gives each player on this machine their place in Seat.all. A player on another machine keeps the seat that their
## machine gave: on the host, it says which player is which when the lobby goes back to their machine.
func _index_seats() -> void:
	for player in players:
		if _seats.has(player.id):
			player.seat = Seat.all.find(_seats[player.id])
