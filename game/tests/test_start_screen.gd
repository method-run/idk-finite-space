extends SceneTree
## Checks the start screen: the lobby and its changes, its plain data, the keyboard player, who changes the settings for
## everyone, what makes a player not ready, the level vote, what Start writes into Setup, the order of each player's
## places, the motes, the level's lines, the layout of the cards for 1 to 4 players, sizes that stay the same in
## windows of other sizes and after a press, joining on a controller and on the keyboard, Customize, Drop out, Ready
## and Start, Select and Start as menu buttons, the card of a player on another machine, the cursor on the full screen,
## and the keyboard in the match. test_menu_cursor.gd checks the cursor in more detail, and test_devices.gd each
## player's one device.
## Run from the repository root: npm test

var _failures := 0
var _frame := 0
var _intro: Intro
## The viewport that the start screen draws in, as the window would.
var _screen: SubViewport
## The sizes on the start screen at 1280 by 720: see _sizes_now().
var _sizes_720 := {}
## The players of the start screen, as they join: player 1 on controller 0, the keyboard player, and a player on
## controller 1.
var _first: LobbyPlayer
var _typist: LobbyPlayer
var _third: LobbyPlayer


func _init() -> void:
	Controls.register()
	_check_lobby()
	_check_keyboard()
	_check_plain_data()
	_check_online_lobby()
	_check_two_players_join()
	_check_shared()
	_check_ready_rules()
	_check_votes()
	_check_start_match()
	_check_focus()
	_check_motes()
	_check_level_lines()
	_check_layout()
	_check_join_hint()
	Seat.all.clear()
	Lobby.current = null
	Levels.current = 0
	Setup.bots = 1
	Setup.bot_difficulties.clear()
	Setup.difficulty = 0
	Setup.drones = -1
	Setup.win_rule = &"none"
	# Without a window, the window's size is not the game's. So the start screen opens in a viewport of 1280 by 720.
	_screen = SubViewport.new()
	_screen.size = Vector2i(1280, 720)
	root.add_child(_screen)
	_intro = load("res://intro.tscn").instantiate()
	_screen.add_child(_intro)


func _process(_delta: float) -> bool:
	_frame += 1
	match _frame:
		3:
			_check(_intro.lobby != null and _intro.lobby.players.size() == 1, "the start screen opens with player 1")
			_check(_intro.size == Vector2(1280.0, 720.0), "the start screen fills the screen")
			var first := _intro.lobby.players[0]
			_check(first.device == -1 and not first.keyboard, "player 1 has no device until their first press")
			var vote := first.level_vote
			_key(KEY_ENTER)
			_check(first.keyboard and first.device == LobbyPlayer.KEYBOARD and Seat.all[0].with_keyboard and first.level_vote == vote and _intro.focus_of(first.id) == "vote", "player 1's first press, a key, makes the keyboard and mouse theirs, and does nothing else")
			# Three more players, on controllers, so that the cards are small, and their words only as big as fit.
			for device in [5, 6, 7]:
				_intro.lobby.join_here(device)
			_intro.refresh()
			_sizes_720 = _sizes_now()
			_check_presses_keep_sizes("at 1280 by 720")
			# A window of 1920 by 1080, as the game's stretch makes it: the same layout units, drawn half as big again.
			_screen.size = Vector2i(1920, 1080)
			_screen.size_2d_override = Vector2i(1280, 720)
			_screen.size_2d_override_stretch = true
		5:
			_check(_intro.size == Vector2(1280.0, 720.0) and _sizes_now() == _sizes_720, "in a window of 1920 by 1080, the start screen has the same layout and sizes, and the stretch draws them half as big again")
			_check_presses_keep_sizes("at 1920 by 1080")
			# A window of another shape: taller for its width.
			_screen.size_2d_override = Vector2i.ZERO
			_screen.size = Vector2i(1280, 960)
		7:
			_check(_intro.size == Vector2(1280.0, 960.0) and _sizes_now() != _sizes_720, "a window of another shape gets a layout of its own")
			_check_presses_keep_sizes("at 1280 by 960")
			_screen.size = Vector2i(1280, 720)
		9:
			_check(_sizes_now() == _sizes_720, "back at 1280 by 720, every size is as it was")
			for player in _intro.lobby.players.slice(1):
				_intro.lobby.remove_player(player.id)
			_intro.refresh()
			_check_joining()
		10:
			_check_moving()
		11:
			_check_customize()
		12:
			_check_remote_card()
		13:
			_check_cursor()
		14:
			_check_cards_fit()
		15:
			_check_drop_out()
		16:
			_check_ready_and_start()
		28:
			_check_keyboard_in_the_match()
			return _finish()
	return false


## Every size on the start screen: the screen, each card's rect and size of words, each part of the board, and the
## lines of the level.
func _sizes_now() -> Dictionary:
	var out := {"screen": _intro.size, "board": _intro._board.layout.duplicate(), "level": _intro._board.level_lines().size()}
	for id: int in _intro._cards:
		var card: StartCard = _intro._cards[id]
		out[id] = [card.get_rect(), card.font_size()]
	return out


## A press never changes a size: not a move, and not a value that gets shorter or longer. Player 1 goes down to their
## Colour row, steps the colour back and on again, and goes back up.
func _check_presses_keep_sizes(where: String) -> void:
	var before := _sizes_now()
	var first := _intro.lobby.players[0]
	var sizes: Array[Dictionary] = []
	var hues: Array[int] = []
	for key: Key in [KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_UP]:
		_key(key)
		sizes.append(_sizes_now())
		hues.append(first.hue)
	_check(hues[2] != hues[1] and hues[3] == hues[1], "%s, left and right on the Colour row change player 1's colour, and back" % where)
	_check(sizes.all(func(after: Dictionary) -> bool: return after == before), "%s, a press changes no size: not a move, and not a shorter or longer value" % where)
	_check(_intro.focus_of(first.id) == "vote" and first.keyboard, "%s, player 1 is back on their first row, on the keyboard" % where)


func _finish() -> bool:
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)
	return true


func _check_lobby() -> void:
	Seat.all.clear()
	var lobby := Lobby.new()
	var changes := [0]
	lobby.changed.connect(func() -> void: changes[0] += 1)
	var first := lobby.join_here(LobbyPlayer.KEYBOARD)
	var second := lobby.join_here(3)
	_check(lobby.players.size() == 2 and Seat.all.size() == 2, "two players join, each with a seat")
	_check(lobby.number_of(second.id) == 2 and lobby.local_seats() == Seat.all, "the seats are in player order")
	_check(second.hue != first.hue, "a new player takes a free colour")
	_check(not lobby.set_choice(second.id, "hue", first.hue), "a colour that another player has is refused")
	_check(lobby.set_choice(second.id, "hue", 4) and lobby.seat_of(second.id).colour == 4, "a free colour goes to the player's seat")
	_check(lobby.set_choice(first.id, "ship_kind", ShipKinds.CUBES) and Seat.all[0].ship_kind == ShipKinds.CUBES, "the ship goes to the seat")
	_check(not lobby.set_choice(first.id, "ship_kind", "rowboat"), "a ship that does not exist is refused")
	_check(lobby.set_choice(first.id, "handicap", 9) and Seat.all[0].handicap == ShipStats.MOST_HANDICAP, "the handicap stops at the most")
	_check(not lobby.set_choice(first.id, "device", 3), "a controller that another player has is refused")
	_check(lobby.set_choice(first.id, "device", 9) and Seat.all[0].device == 9 and not Seat.all[0].with_keyboard and not first.keyboard, "a player moves to a free controller, and gives the keyboard up")
	_check(lobby.set_choice(first.id, "device", LobbyPlayer.KEYBOARD) and Seat.all[0].device == -1 and Seat.all[0].with_keyboard and first.keyboard, "and back to the free keyboard, with no controller")
	_check(not lobby.set_choice(second.id, "device", -1) and not lobby.set_choice(second.id, "device", LobbyPlayer.KEYBOARD), "a player keeps a device: no device is refused, and so is the keyboard of another player")
	_check(lobby.set_choice(first.id, "layout", "Stick moves") and Seat.all[0].pad.preset == "Stick moves", "the starter layout goes to the seat")
	_check(not lobby.set_choice(first.id, "layout", "Upside down"), "a layout that does not exist is refused")
	_check(not lobby.set_choice(99, "ship_kind", ShipKinds.WEDGE), "a player who is not there changes nothing")
	var before: int = changes[0]
	lobby.set_ready(first.id, true)
	_check(changes[0] == before + 1, "each change sends changed")
	_check(not lobby.all_ready() and lobby.not_ready().size() == 1 and lobby.not_ready()[0] == second, "the lobby waits for player 2")
	lobby.set_ready(second.id, true)
	_check(lobby.all_ready(), "every player is ready")
	lobby.join_here(5)
	lobby.join_here(6)
	_check(lobby.join_here(7) == null and lobby.players.size() == Screens.MOST_PLAYERS, "a fifth player finds no room")
	_check(lobby.remove_player(second.id) and Seat.all.size() == 3 and lobby.find(second.id) == null, "a player who leaves takes their seat")
	# The menu changes seats during a match. Back on the start screen, the lobby takes the changes in.
	Seat.all[0].colour = 5
	Seat.all.remove_at(2)
	Seat.join(8)
	lobby.take_seats()
	_check(lobby.players.size() == 3 and lobby.players[0].hue == 5 and lobby.players[2].device == 8, "the lobby follows the seats that changed during the match")
	_check(lobby.not_ready().size() == 3, "back on the start screen, no one is ready")


## The keyboard and mouse are one device. Like a controller, they are any player's, but one player's at a time, and a
## player plays on one device. Change device moves a player to a free device: see test_devices.gd.
func _check_keyboard() -> void:
	Seat.all.clear()
	var lobby := Lobby.new()
	var first := lobby.join_here(0)
	_check(lobby.keyboard_player() == null and not first.keyboard and not Seat.all[0].with_keyboard, "a player who joins on a controller has no keyboard")
	var places := StartFocus.places(lobby, first.id)
	_check(not "device" in places and "change_device" in places, "the device row only names the device, and Change device under it is a place")
	var typist := lobby.join_here(LobbyPlayer.KEYBOARD)
	_check(typist != null and lobby.number_of(typist.id) == 2 and lobby.keyboard_player() == typist, "the keyboard joins as player 2")
	_check(Seat.all[1].with_keyboard and Seat.all[1].keys != null and Seat.all[1].device == -1 and not Seat.all[0].with_keyboard, "player 2's seat has the keyboard and their keys, and no controller")
	_check(lobby.join_here(LobbyPlayer.KEYBOARD) == null and lobby.join_here(0) == null and lobby.players.size() == 2, "a second player on the keyboard, or on player 1's controller, is refused")
	_check(not lobby.set_choice(first.id, "device", LobbyPlayer.KEYBOARD) and not lobby.set_choice(typist.id, "device", 0), "no player takes another player's device")
	_check(lobby.set_choice(typist.id, "device", 5) and typist.device == 5 and not typist.keyboard and not Seat.all[1].with_keyboard and lobby.keyboard_player() == null, "player 2 moves to a free controller, and the keyboard is free")
	_check(lobby.set_choice(first.id, "device", LobbyPlayer.KEYBOARD) and first.keyboard and Seat.all[0].with_keyboard and Seat.all[0].device == -1, "then player 1 moves to the keyboard, and has no controller")
	_check(lobby.player_of_device(0) == null and lobby.player_of_device(5) == typist and lobby.player_of_device(LobbyPlayer.KEYBOARD) == first, "each device has one player at most, and player 1's controller is free")


func _check_plain_data() -> void:
	Seat.all.clear()
	var lobby := Lobby.new()
	var here := lobby.join_here(LobbyPlayer.KEYBOARD)
	var away := LobbyPlayer.new()
	away.on_this_machine = false
	away.machine = "Den"
	away.ship_kind = ShipKinds.TRI_HUMP
	away.handicap = 1
	away.level_vote = 2
	away.ready = true
	away.keyboard = true
	_check(lobby.add_player(away) != null, "a player on another machine can play on their own keyboard")
	lobby.set_shared(here.id, "rule", "kills")
	lobby.set_shared(here.id, "rule_count", 20)
	lobby.set_shared(here.id, "bots", [1, 4])
	lobby.set_shared(here.id, "hazards", 3)
	var data := lobby.to_dict()
	_check(Lobby.from_dict(data).to_dict() == data, "a lobby goes to plain data and back the same")
	_check(Lobby.from_dict(JSON.parse_string(JSON.stringify(data))).to_dict() == data, "and through JSON, which gives every number as a float")
	var copy := Lobby.from_dict(data)
	_check(copy.find(away.id).machine == "Den" and not copy.find(away.id).on_this_machine, "the player on another machine stays on it")
	_check(Seat.all.size() == 1 and away.seat == -1, "a player on another machine has no seat here")


## The pieces that online play uses: the host applies a change from another machine, a joiner takes the host's lobby
## in place and keeps its seats, a joiner changes no settings for everyone, and a machine that leaves takes its
## players with it.
func _check_online_lobby() -> void:
	Seat.all.clear()
	var host := Lobby.new()
	var host_player := host.join_here(LobbyPlayer.KEYBOARD)
	host_player.machine = "Host"
	var away := LobbyPlayer.new()
	away.id = 7
	away.on_this_machine = false
	away.machine = "Den"
	away.machine_number = 2
	away.seat = 0
	_check(host.add_player(away) != null and away.id == 7, "the host adds a player from another machine with the id it gives them")
	_check(host.apply_remote(7, "choice", "ship_kind", ShipKinds.CUBES) and away.ship_kind == ShipKinds.CUBES, "the host applies their choice of ship")
	_check(not host.apply_remote(7, "choice", "hue", host_player.hue), "but not a colour that another player has")
	_check(host.apply_remote(7, "vote", "", 1) and away.level_vote == 1, "the host applies their vote")
	_check(host.apply_remote(7, "ready", "", true) and away.ready, "and their Ready")
	_check(not host.apply_remote(7, "shared", "hazards", 0), "a setting for everyone never comes from another machine")
	var data: Dictionary = JSON.parse_string(JSON.stringify(host.to_dict()))
	# The joiner: its own player 7, with a seat, and the host's lobby coming in.
	Seat.all.clear()
	var joiner := Lobby.new()
	joiner.shared_by_host = true
	var mine := LobbyPlayer.new()
	mine.machine_number = 2
	joiner.add_player(mine)
	_check(mine.id != 7, "before the host answers, the joiner's player has an id of its own")
	joiner.set_choice(mine.id, "device", 4)
	var seat := Seat.all[0]
	var signals := [0]
	joiner.changed.connect(func() -> void: signals[0] += 1)
	joiner.apply_dict(data, 2)
	_check(signals[0] == 1, "the joiner takes the host's lobby with one change signal")
	_check(joiner.players.size() == 2 and joiner.find(7) == mine, "the joiner keeps its own player object, with the host's id, and gets the host's player")
	_check(mine.on_this_machine and mine.ship_kind == ShipKinds.CUBES and mine.ready and Seat.all[0] == seat and seat.ship_kind == ShipKinds.CUBES, "its player stays on this machine, in their seat, with the host's copy of their choices")
	_check(host.find(7).seat == 0, "the host keeps the seat that the player's machine gave them")
	_check(mine.device == 4 and seat.device == 4 and mine.keyboard == false, "its player keeps their own controller, not the host's copy")
	_check(not joiner.find(host_player.id).on_this_machine and joiner.find(host_player.id).seat == -1, "the host's player is on another machine here")
	_check(not joiner.can_change_shared(mine.id), "on a joiner, no player changes the settings for everyone")
	data["players"] = data["players"].filter(func(entry: Dictionary) -> bool: return entry["id"] != 7)
	joiner.apply_dict(data, 2)
	_check(joiner.players.size() == 1 and Seat.all.is_empty(), "when the host drops this machine's player, their seat goes too")
	_check(host.remove_machine(2) == 1 and host.find(7) == null and host.players.size() == 1, "when a machine leaves, the host takes its players out")


## A joiner with two players. The host gives them ids that the joiner's own players had, in another order, so the
## joiner must find each player by their seat, not by their id.
func _check_two_players_join() -> void:
	Seat.all.clear()
	var joiner := Lobby.new()
	var first := joiner.join_here(LobbyPlayer.KEYBOARD)
	var second := joiner.join_here(2)
	var data := {"players": [
		{"id": 1, "seat": 0, "machine_number": 0, "machine": "Host", "hue": 5},
		{"id": 2, "seat": 0, "machine_number": 1, "hue": first.hue},
		{"id": 3, "seat": 1, "machine_number": 1, "hue": second.hue},
	]}
	joiner.apply_dict(data, 1)
	_check(joiner.players.size() == 3, "a joiner with two players keeps both, and gets the host's player (%d players)" % joiner.players.size())
	_check(first.id == 2 and second.id == 3 and joiner.seat_of(2) == Seat.all[0] and joiner.seat_of(3) == Seat.all[1], "each player here takes the host's id, and keeps their seat")
	_check(not joiner.find(1).on_this_machine and joiner.find(1).seat == -1, "the host's player is on another machine here")


func _check_shared() -> void:
	Seat.all.clear()
	var lobby := Lobby.new()
	var first := lobby.join_here(LobbyPlayer.KEYBOARD)
	var second := lobby.join_here(2)
	var third := lobby.join_here(3)
	_check(lobby.can_change_shared(first.id) and lobby.can_change_shared(second.id) and lobby.can_change_shared(third.id), "offline, every player here changes the settings for everyone")
	_check(lobby.set_shared(second.id, "hazards", 0) and lobby.hazards == 0, "player 2 changes the hazards")
	_check(lobby.set_shared(third.id, "bots", [2, 2]) and lobby.bots.size() == 2, "player 3 changes the bots")
	lobby.set_ready(first.id, true)
	lobby.set_shared(second.id, "hazards", 1)
	_check(first.ready, "a change to a setting for everyone leaves the players who are ready ready")
	_check(not lobby.set_shared(first.id, "mode", "team_match") and lobby.mode == "free_for_all", "a mode that is coming soon is refused")
	_check(lobby.set_shared(first.id, "rule", "lives") and lobby.rule_count == 3, "a new rule starts at its own count")
	_check(lobby.set_shared(first.id, "rule_count", 99) and lobby.rule_count == Lobby.MOST_COUNTS["lives"], "the count stops at the most")
	lobby.set_shared(first.id, "rule", "none")
	_check(not lobby.set_shared(first.id, "rule_count", 5), "No limit has no count")
	_check(not lobby.set_shared(first.id, "bots", [0, 0, 0, 0, 0]), "five bots are too many")
	_check(lobby.set_shared(first.id, "bots", [9, -1]) and Array(lobby.bots) == [4, 0], "each bot's difficulty stays in the list of difficulties")
	_check(Lobby.step_count("kills", 10, 1) == 15 and Lobby.step_count("kills", 50, 1) == 50, "the kills count steps up, and stops at the most")
	_check(Lobby.step_count("lives", 3, -1) == 2 and Lobby.step_count("lives", 1, -1) == 1, "the lives count steps down, and stops at 1")
	var away := LobbyPlayer.new()
	away.on_this_machine = false
	lobby.add_player(away)
	_check(not lobby.can_change_shared(away.id) and not lobby.set_shared(away.id, "hazards", 4), "a player on another machine does not change them here")
	lobby.online = "join:192.168.1.20"
	_check(not lobby.can_change_shared(first.id) and not lobby.can_change_shared(second.id), "a machine that joins does not change them: the host owns them")
	lobby.online = "host"
	_check(lobby.can_change_shared(first.id) and lobby.can_change_shared(third.id), "every player on the host's machine changes them")


## A player who is ready and changes one of their own choices is not ready any more. Moving does not count, and nor
## does the same value again, or another player's change.
func _check_ready_rules() -> void:
	Seat.all.clear()
	var lobby := Lobby.new()
	var first := lobby.join_here(LobbyPlayer.KEYBOARD)
	var second := lobby.join_here(2)
	_check(_unreadies(lobby, second, func() -> void: lobby.vote(second.id, posmod(second.level_vote + 1, Levels.ALL.size()))), "a new level vote makes a ready player not ready")
	_check(_unreadies(lobby, second, func() -> void: lobby.set_choice(second.id, "ship_kind", ShipKinds.step(second.ship_kind, 1))), "a new ship makes a ready player not ready")
	_check(_unreadies(lobby, second, func() -> void: lobby.set_choice(second.id, "hue", lobby.next_free_hue(second.hue, 1, second.id))), "a new colour makes a ready player not ready")
	_check(_unreadies(lobby, second, func() -> void: lobby.set_choice(second.id, "handicap", second.handicap + 1)), "a new handicap makes a ready player not ready")
	_check(_unreadies(lobby, second, func() -> void: lobby.set_choice(second.id, "layout", "No bumpers")), "a new layout makes a ready player not ready")
	_check(_unreadies(lobby, first, func() -> void: lobby.set_choice(first.id, "device", 9)), "a new device makes a ready player not ready")
	var seat := lobby.seat_of(second.id)
	var invert := func() -> void:
		seat.pad.invert_y = not seat.pad.invert_y
		lobby.set_choice(second.id, "controls", seat.controls())
	_check(_unreadies(lobby, second, invert), "new controls from Customize make a ready player not ready")
	_check(not _unreadies(lobby, second, func() -> void: lobby.set_choice(second.id, "controls", seat.controls())), "the same controls leave the player ready")
	_check(not _unreadies(lobby, second, func() -> void: lobby.set_choice(second.id, "ship_kind", second.ship_kind)), "the same ship again leaves the player ready")
	_check(not _unreadies(lobby, second, func() -> void: lobby.vote(second.id, second.level_vote)), "the same vote again leaves the player ready")
	_check(not _unreadies(lobby, second, func() -> void: lobby.set_choice(first.id, "handicap", first.handicap + 1)), "another player's change leaves the player ready")


## True when a change makes a player who is ready not ready.
func _unreadies(lobby: Lobby, player: LobbyPlayer, change: Callable) -> bool:
	lobby.set_ready(player.id, true)
	change.call()
	return not player.ready


func _check_votes() -> void:
	Seat.all.clear()
	var lobby := Lobby.new()
	var players: Array[LobbyPlayer] = [lobby.join_here(LobbyPlayer.KEYBOARD), lobby.join_here(1), lobby.join_here(2), lobby.join_here(3)]
	for i in players.size():
		lobby.vote(players[i].id, [1, 1, 2, 0][i])
	_check(Array(lobby.leading_levels()) == [1], "the level with the most votes leads")
	lobby.vote(players[3].id, 2)
	_check(Array(lobby.leading_levels()) == [1, 2], "two levels tie")
	_check(not lobby.vote(players[0].id, Levels.ALL.size()), "a level that does not exist is refused")
	var picked := {}
	var random := RandomNumberGenerator.new()
	for seed in 40:
		random.seed = seed
		picked[lobby.pick_level(random)] = true
	var keys := picked.keys()
	keys.sort()
	_check(keys == [1, 2], "Start picks at random among the levels that tie, and only them")


func _check_start_match() -> void:
	Seat.all.clear()
	var lobby := Lobby.new()
	var first := lobby.join_here(LobbyPlayer.KEYBOARD)
	var second := lobby.join_here(4)
	lobby.vote(first.id, 2)
	lobby.vote(second.id, 2)
	lobby.set_shared(first.id, "bots", [3, 1, 0])
	lobby.set_shared(first.id, "rule", "kills")
	lobby.set_shared(first.id, "rule_count", 15)
	lobby.set_shared(first.id, "hazards", 4)
	var level := lobby.start_match(RandomNumberGenerator.new())
	_check(level == 2 and Levels.current == 2, "the match is on the level with the most votes")
	_check(Setup.bots == 3 and Setup.difficulty_of(0) == 3 and Setup.difficulty_of(2) == 0 and Setup.difficulty == 3, "each bot's difficulty goes to Setup")
	_check(is_equal_approx(Setup.skill_of(1), 0.25) and Setup.difficulty_of(5) == Setup.difficulty, "a bot past the list takes the difficulty for every bot")
	_check(Setup.drones == 30, "Most hazards is 30 drones")
	_check(Setup.win_rule == &"kills" and Setup.win_count == 15, "the rule and its count go to Setup")
	_check(Seat.all == lobby.local_seats(), "the world gets the seats in player order")
	Setup.drones = 10
	lobby.take_setup()
	_check(lobby.hazards == 1, "10 drones from the menu show as the nearest level, Few")
	lobby.start_match(RandomNumberGenerator.new())
	_check(Setup.drones == 10, "the menu's number of drones stays while no one moves the slider")
	lobby.set_shared(first.id, "rule", "none")
	lobby.start_match(RandomNumberGenerator.new())
	_check(Setup.win_rule == &"none" and Setup.win_count >= 1, "No limit goes to Setup")


## Every player goes through their own card, then the shared places in the order of the screen. No player goes into
## another player's card.
func _check_focus() -> void:
	Seat.all.clear()
	var lobby := Lobby.new()
	var players: Array[LobbyPlayer] = [lobby.join_here(LobbyPlayer.KEYBOARD), lobby.join_here(1), lobby.join_here(2), lobby.join_here(3)]
	var shared := ["join_here", "host", "join", "bot_0", "bots_add", "bots_remove", "hazards", "quit", "credits", "start", "mode", "snake", "rule"]
	var expected := ["vote", "ship", "colour", "change_device", "layout", "customize", "handicap", "ready"] + shared
	_check(Array(StartFocus.places(lobby, players[0].id)) == expected, "player 1 goes through their own card, the side cards, Quit, Credits, and Start, then the game mode and length")
	expected = ["vote", "ship", "colour", "change_device", "layout", "customize", "handicap", "drop_out", "ready"] + shared
	for i in range(1, players.size()):
		_check(Array(StartFocus.places(lobby, players[i].id)) == expected, "player %d goes through their own card, with Drop out, and then every shared place, but no other player's card" % (i + 1))
	_check(shared.all(func(place: String) -> bool: return StartFocus.is_shared(place)) and not StartFocus.is_shared("vote"), "the places outside the cards are shared")
	_check(StartFocus.move(lobby, players[1].id, "vote", -1) == "rule" and StartFocus.move(lobby, players[1].id, "rule", 1) == "vote", "up from the top of a card goes to the game length, and down from it comes back")
	_check(StartFocus.move(lobby, players[2].id, "ready", 1) == "join_here" and StartFocus.move(lobby, players[2].id, "join", 1) == "bot_0", "down from Ready goes to the side cards, a column at a time")
	_check(StartFocus.move(lobby, players[3].id, "hazards", 1) == "quit" and StartFocus.move(lobby, players[3].id, "start", 1) == "mode", "after the side cards come Quit, Credits, and Start, and then the top")
	_check(StartFocus.move(lobby, players[0].id, "bots_remove", 1) == "hazards" and StartFocus.move(lobby, players[0].id, "bots_add", -1) == "bot_0", "+ and - are one row")
	_check(StartFocus.along(lobby, players[0].id, "quit", 1) == "credits" and StartFocus.along(lobby, players[0].id, "start", 1) == "start", "left and right go along the bottom row, and stop at its ends")
	lobby.set_shared(players[2].id, "rule", "kills")
	var places := StartFocus.places(lobby, players[1].id)
	_check(places.find("count") == places.find("rule") + 1 and StartFocus.move(lobby, players[1].id, "vote", -1) == "count", "with a count, the count comes after the rule, just above the cards")
	lobby.set_shared(players[2].id, "rule", "none")
	_check(StartFocus.fix(lobby, players[0].id, "count") == "rule", "when the count goes, its player goes to the rule")
	lobby.set_shared(players[3].id, "bots", [])
	_check(StartFocus.fix(lobby, players[1].id, "bot_0") == "bots_add", "when the last bot goes, its player goes to +")
	var away := LobbyPlayer.new()
	away.on_this_machine = false
	lobby.remove_player(players[3].id)
	lobby.add_player(away)
	_check(StartFocus.rows(lobby, away.id).is_empty(), "a player on another machine has no places here")
	lobby.online = "join:10.0.0.2"
	places = StartFocus.places(lobby, players[1].id)
	_check(not "mode" in places and not "hazards" in places and not "join_here" in places and places[0] == "vote" and "start" in places, "on a machine that joins, a player has only their own card and the bottom row")


## Every player on a shared place has a mote, alone too. No player has a mote on their own card.
func _check_motes() -> void:
	Seat.all.clear()
	var lobby := Lobby.new()
	var players: Array[LobbyPlayer] = [lobby.join_here(LobbyPlayer.KEYBOARD), lobby.join_here(1), lobby.join_here(2), lobby.join_here(3)]
	var board := StartBoard.new()
	board.lobby = lobby
	board.focus = {players[0].id: "hazards", players[1].id: "bot_0", players[2].id: "bot_0", players[3].id: "vote"}
	_check(board.motes_on("hazards") == [players[0]], "a player alone on a shared place has a mote")
	_check(board.motes_on("bot_0") == [players[1], players[2]], "two players on Bot 1 have a mote each")
	board.focus[players[0].id] = "vote"
	_check(board.motes_on("vote").is_empty() and board.players_on("vote").size() == 2, "players on their own cards have no motes, on the same row too")
	_check(board.orbit_of(players[1].id) != board.orbit_of(players[2].id), "each player's mote has an orbit of its own")
	_check(board.orbit_of(players[1].id) == board.orbit_of(players[1].id), "and keeps it")
	board.free()


## The level at the top right keeps its size. Levels that tie and do not fit on one line go on to the next line.
func _check_level_lines() -> void:
	Seat.all.clear()
	var lobby := Lobby.new()
	var players: Array[LobbyPlayer] = [lobby.join_here(LobbyPlayer.KEYBOARD), lobby.join_here(1), lobby.join_here(2)]
	var board := StartBoard.new()
	board.lobby = lobby
	board.layout = StartLayout.of(Vector2(1280.0, 720.0), players.size())
	for player in players:
		lobby.vote(player.id, 0)
	_check(board.level_lines() == [Levels.ALL[0]["name"]], "the level that leads shows on one line")
	for i in players.size():
		lobby.vote(players[i].id, i)
	var lines := board.level_lines()
	var width: float = board.layout["level"].size.x
	var names := " ".join(lines).split(" / ")
	_check(lines.size() == 2 and lines.all(func(line: String) -> bool: return StartDraw.text_width(board, line, StartBoard.LEVEL_SIZE) <= width), "three levels that tie go on two lines, and each line fits at the same size")
	_check(Array(names) == [Levels.ALL[0]["name"], Levels.ALL[1]["name"], Levels.ALL[2]["name"]], "the lines name every level that ties, in order")
	board.free()


func _check_layout() -> void:
	var names: Array[String] = ["title", "mode", "length", "level", "join_here", "host", "join", "bots", "hazards", "quit", "credits", "start"]
	for height: float in [720.0, 800.0]:
		var screen := Rect2(0.0, 0.0, 1280.0, height)
		for count in range(1, Screens.MOST_PLAYERS + 1):
			var layout := StartLayout.of(screen.size, count)
			var cards: Array[Rect2] = layout["cards"]
			var parts: Array[Rect2] = cards.duplicate()
			for name in names:
				parts.append(layout[name])
			_check(cards.size() == count and _apart(screen, parts), "%d players fit at 1280 x %d, and nothing overlaps" % [count, height])
			_check(cards.all(func(card: Rect2) -> bool: return card.size.x >= 340.0 and card.size.y >= 260.0), "each card of %d players has room at 1280 x %d" % [count, height])
	var customizing := StartLayout.of(Vector2(1280.0, 720.0), 4, [false, false, false, true])
	var cards: Array[Rect2] = customizing["cards"]
	_check(_apart(Rect2(0.0, 0.0, 1280.0, 720.0), cards) and cards[3].size.y > 500.0 and StartLayout.is_strip(cards[1]), "a card that customizes takes its column, and the other card of the column is a strip")


## True when every rect is on the screen, and no two overlap.
func _apart(screen: Rect2, rects: Array[Rect2]) -> bool:
	for i in rects.size():
		if not screen.encloses(rects[i]):
			return false
		for j in range(i + 1, rects.size()):
			if rects[i].intersects(rects[j]):
				return false
	return true


## The Join locally card names no button: any button or key joins. See test_devices.gd for more.
func _check_join_hint() -> void:
	_check(Intro.join_hint(4, 2, true, 0).contains("full"), "a full game says so")
	_check(Intro.join_hint(1, 0, false, 0) == "Connect a controller to join.", "with no free controller and no free keyboard, connect a controller")
	_check(Intro.join_hint(1, 1, true, 1).contains("to play as player 1"), "while player 1 has no device, the next press is theirs")
	_check(Intro.join_hint(2, 1, false, 0) == "Press any button on a controller to join.", "with a free controller, press any button")
	_check(Intro.join_hint(1, 1, true, 0).contains("any key") and Intro.join_hint(1, 0, true, 0).contains("any key"), "when no player has the keyboard, any key joins too")


## A press of a button on a controller.
func _press(device: int, button: JoyButton) -> void:
	var press := InputEventJoypadButton.new()
	press.device = device
	press.button_index = button
	press.pressed = true
	_intro._unhandled_input(press)


## A press on a controller that no player has, as the start screen takes it: the press counts a few frames later, so
## that a ghost device's copy of it does not count too. See DevicePresses.
func _free_press(device: int, button: JoyButton) -> void:
	_press(device, button)
	for i in DevicePresses.GHOST_FRAMES + 1:
		_intro.take_presses()


func _key(key: Key) -> void:
	var press := InputEventKey.new()
	press.physical_keycode = key
	press.pressed = true
	_intro._unhandled_input(press)


## Player 1 changes from the keyboard to controller 0. Then any key joins the keyboard as player 2, and any button on
## controller 1 joins player 3.
func _check_joining() -> void:
	var lobby := _intro.lobby
	_first = lobby.players[0]
	_check(_first.keyboard and _intro.focus_of(_first.id) == "vote", "player 1 has the keyboard, and starts on their card")
	for i in 3:
		_key(KEY_DOWN)
	_check(_intro.focus_of(_first.id) == "change_device", "player 1 goes down to Change device, under their device row")
	_key(KEY_ENTER)
	_check(_intro.is_changing_device(_first.id) and _first.keyboard, "Enter on it waits for a press on a new device, and nothing changes yet")
	_free_press(0, JOY_BUTTON_X)
	_check(lobby.players.size() == 1 and _first.device == 0 and not _first.keyboard and Seat.all[0].device == 0 and not Seat.all[0].with_keyboard, "a press on controller 0 makes it player 1's, and the keyboard is free")
	_check(_intro._board.join_hint.contains("any key"), "then the Join locally card says that any key joins")
	_key(KEY_LEFT)
	_typist = lobby.players[-1]
	_check(lobby.players.size() == 2 and _typist.keyboard and lobby.number_of(_typist.id) == 2 and Seat.all[1].with_keyboard, "any key joins a new player on the keyboard, as player 2")
	_check(_intro.focus_of(_typist.id) == "vote" and _typist.level_vote == Levels.current, "the press that joins does nothing else")
	_key(KEY_SPACE)
	_check(lobby.players.size() == 2 and _typist.level_vote == posmod(Levels.current + 1, Levels.ALL.size()), "after that, the keys are player 2's: Space changes their vote, and no second keyboard player joins")
	_free_press(1, JOY_BUTTON_Y)
	_third = lobby.players[-1]
	_check(lobby.players.size() == 3 and _third.device == 1 and not _third.keyboard, "any button on another controller joins player 3")
	_check(_intro.focus_of(_third.id) == "vote" and _third.level_vote == Levels.current, "the press that joins does nothing else")
	_press(1, JOY_BUTTON_A)
	_check(_third.level_vote == posmod(Levels.current + 1, Levels.ALL.size()), "after that, player 3's A changes their own vote")


## Every player reaches the settings for everyone, and changes them.
func _check_moving() -> void:
	var lobby := _intro.lobby
	_press(1, JOY_BUTTON_DPAD_UP)
	_check(_intro.focus_of(_third.id) == "rule", "up from the top of player 3's card goes to the game length")
	_press(1, JOY_BUTTON_DPAD_RIGHT)
	_check(lobby.rule == "kills" and lobby.rule_count == 10, "player 3 changes the rule to kills, from 10")
	_press(1, JOY_BUTTON_DPAD_DOWN)
	_press(1, JOY_BUTTON_DPAD_RIGHT)
	_check(_intro.focus_of(_third.id) == "count" and lobby.rule_count == 15, "the count comes next, and right steps it up")
	_press(1, JOY_BUTTON_DPAD_DOWN)
	_check(_intro.focus_of(_third.id) == "vote", "down from the game length goes back to player 3's own card")
	for i in 6:
		_key(KEY_UP)
	_check(_intro.focus_of(_typist.id) == "hazards", "player 2 goes up past the game length, Classic or Snake, the game mode, and the bottom row, to Hazards")
	_key(KEY_LEFT)
	_check(lobby.hazards == Lobby.NORMAL_HAZARDS - 1, "player 2, on the keyboard, changes the hazards")
	_key(KEY_UP)
	_key(KEY_ENTER)
	_check(_intro.focus_of(_typist.id) == "bots_add" and lobby.bots.size() == 2, "player 2 adds a bot")
	for i in 4:
		_press(0, JOY_BUTTON_DPAD_UP)
	_check(_intro.focus_of(_first.id) == "count", "player 1 has a focus of their own, and goes up to the game length")
	_check(_intro._board.motes_on("bots_add") == [_typist] and _intro._board.motes_on("count") == [_first], "each player on a shared place has a mote")
	_check(_intro._board.motes_on("vote").is_empty(), "a player on their own card has none")
	_press(0, JOY_BUTTON_DPAD_DOWN)


func _check_customize() -> void:
	var lobby := _intro.lobby
	var seat := lobby.seat_of(_third.id)
	for i in 5:
		_press(1, JOY_BUTTON_DPAD_DOWN)
	_check(_intro.focus_of(_third.id) == "customize", "player 3 goes down to Customize")
	_intro.set_ready(_third.id, true)
	_press(1, JOY_BUTTON_A)
	var card := _intro.card_of(_third.id)
	_check(card.customizing and _third.ready, "A on Customize fills the card with the controls, and the player stays ready")
	_press(1, JOY_BUTTON_DPAD_RIGHT)
	_check(seat.pad.preset == "Stick moves", "the page changes the layout at once")
	_press(1, JOY_BUTTON_B)
	_check(card.customizing and card.customize_place() == "back", "B goes to Back first")
	_press(1, JOY_BUTTON_B)
	_check(not card.customizing and seat.pad.preset == "Default" and _third.layout == "Default", "B on Back puts the controls back as they were")
	_check(_third.ready, "so nothing changed, and the player is still ready")
	_press(1, JOY_BUTTON_START)
	_check(card.customizing and card.customize_place() == card._page.places()[0], "Start on Customize opens it, as A does")
	_check(card._bar_rect.position.x == 1.0 and is_equal_approx(card._bar_rect.end.x, card.size.x - 1.0) and is_equal_approx(card._bar_rect.end.y, card.size.y - 1.0), "Back and Confirm fill the bottom of the card out to its border, as the Ready bar does")
	_press(1, JOY_BUTTON_DPAD_RIGHT)
	_press(1, JOY_BUTTON_BACK)
	_check(card.customize_place() == card._page.places()[1], "Select moves to the next place, as down does")
	var presses := 0
	while card.customize_place() != "confirm" and presses < 60:
		_press(1, JOY_BUTTON_BACK)
		presses += 1
	_check(card.customize_place() == "confirm", "Select goes on down to Confirm")
	_press(1, JOY_BUTTON_START)
	_check(not card.customizing and seat.pad.preset == "Stick moves" and _third.layout == "Stick moves", "Start on Confirm confirms, as A does, and the layout row shows the new layout")
	_check(not _third.ready, "new controls make a ready player not ready")
	_press(1, JOY_BUTTON_DPAD_UP)
	_check(_intro.focus_of(_third.id) == "layout", "after Customize, the player is still on their card")


func _check_remote_card() -> void:
	var lobby := _intro.lobby
	var away := LobbyPlayer.new()
	away.on_this_machine = false
	away.machine = "Den"
	away.ship_kind = ShipKinds.CUBES
	lobby.add_player(away)
	_intro.refresh()
	var card := _intro.card_of(away.id)
	_check(card != null and card.is_read_only(), "a player on another machine has a card, and no one here can change it")
	_check(card != null and StartCard.ROWS.all(func(place: String) -> bool: return not card.is_changeable(place)), "none of its rows change")
	_check(_intro.focus_of(away.id) == "" and card.focus == "", "it has no focus here")
	_check(Seat.all.size() == 3 and not lobby.can_drop_out(away.id), "it has no seat here, and no one here can drop it out")
	# The card draws in the next frame. A script error there fails the test.
	card.slow = true
	card.queue_redraw()


## The cursor with 4 cards, one of them from another machine. Player 3's stick shows their cursor and moves it, and
## the row under it is their focus. The other machine's card has nothing for a cursor. Over Hazards, the cursor takes
## the place of player 3's mote. Select hides it, and moves on from Hazards. Then player 3 goes back to their Layout row.
## Controller 1 is not connected, so a real controller on this machine does not move the cursor.
func _check_cursor() -> void:
	var lobby := _intro.lobby
	var cursor := _intro.cursor_of(_third.id)
	var away := lobby.players[3]
	_check(cursor != null and not cursor.shown and _intro.cursor_of(away.id) == null, "each player on this machine has a cursor, hidden at first, and a player on another machine has none here")
	_check(_intro.card_of(away.id).targets().is_empty(), "no cursor finds anything on the card of a player on another machine")
	_stick(1, Vector2(0.0, 0.8))
	_intro.steer_cursors(1.0 / 60.0)
	_check(cursor.shown and _intro.focus_of(_third.id) == "layout", "player 3's stick shows their cursor, over their focus")
	for i in 8:
		_intro.steer_cursors(1.0 / 60.0)
	_stick(1, Vector2.ZERO)
	_intro.steer_cursors(1.0 / 60.0)
	var under: String = MenuCursor.target_at(_intro.targets_of(_third.id), cursor.point).get("place", "")
	_check(under != "layout" and under != "" and _intro.focus_of(_third.id) == under, "the stick moves the cursor down, and the row under it is player 3's focus")
	cursor.point_at(_intro.card_of(away.id).get_global_rect().get_center())
	_intro.steer_cursors(1.0 / 60.0)
	_check(cursor.hovered.is_empty() and _intro.focus_of(_third.id) == under, "over the other machine's card, the cursor is dim, and the focus stays where it was")
	var hazards: Rect2 = _intro._board.layout["hazards"]
	cursor.point_at(Vector2(hazards.get_center().x, hazards.end.y - 10.0))
	_intro.steer_cursors(1.0 / 60.0)
	_check(_intro.focus_of(_third.id) == "hazards" and not _third in _intro._board.motes_on("hazards"), "over Hazards, the cursor puts player 3 there, and takes the place of their mote")
	_press(1, JOY_BUTTON_BACK)
	var next := StartFocus.move(lobby, _third.id, "hazards", 1)
	_check(not cursor.shown and _intro.focus_of(_third.id) == next and _third in _intro._board.motes_on(next), "Select hides the cursor, moves on from Hazards, and the mote comes back")
	_intro._focus[_third.id] = "layout"
	_intro.refresh()


## Sets a controller's left stick, as the controller would.
func _stick(device: int, at: Vector2) -> void:
	for axis: Array in [[JOY_AXIS_LEFT_X, at.x], [JOY_AXIS_LEFT_Y, at.y]]:
		var motion := InputEventJoypadMotion.new()
		motion.device = device
		motion.axis = axis[0]
		motion.axis_value = axis[1]
		Input.parse_input_event(motion)
	Input.flush_buffered_events()


func _check_cards_fit() -> void:
	var lobby := _intro.lobby
	lobby.remove_player(lobby.players[3].id)
	var fourth := lobby.join_here(2)
	_intro.refresh()
	for player in lobby.players:
		var card := _intro.card_of(player.id)
		_check(card.fits() and card.font_size() >= 12, "player %d's card fits, with 4 players" % lobby.number_of(player.id))
	var sizes := lobby.players.map(func(player: LobbyPlayer) -> int: return _intro.card_of(player.id).font_size())
	_check(sizes.all(func(size: int) -> bool: return size == sizes[0]), "every card has the same size of words")
	lobby.remove_player(fourth.id)
	_intro.refresh()


## Drop out is the last row of each card but player 1's. It takes two presses, and nothing else drops a player out: not
## B, Backspace, or Esc. Then the player's controller or the keyboard can join again.
func _check_drop_out() -> void:
	var lobby := _intro.lobby
	for i in 3:
		_press(1, JOY_BUTTON_DPAD_DOWN)
	_check(_intro.focus_of(_third.id) == "drop_out" and StartFocus.move(lobby, _third.id, "drop_out", 1) == "ready", "Drop out is the last row before the Ready bar")
	_press(1, JOY_BUTTON_A)
	_check(lobby.find(_third.id) != null and _intro.card_of(_third.id).drop_note != "", "one press of Drop out does not drop the player out, and the row asks for another")
	_press(1, JOY_BUTTON_A)
	_check(lobby.find(_third.id) == null and Seat.all.size() == 2 and lobby.players.size() == 2, "a second press within a few seconds drops the player out")
	_check(_intro.card_of(_third.id) == null and _intro.card_of(_typist.id).get_rect() == StartLayout.of(_intro.size, 2)["cards"][1], "their card goes, and the other cards fill the room")
	_free_press(1, JOY_BUTTON_Y)
	_third = lobby.players[-1]
	_check(lobby.players.size() == 3 and _third.device == 1, "the controller can join again")
	_press(0, JOY_BUTTON_B)
	_check(lobby.find(_first.id) != null and not "drop_out" in StartFocus.places(lobby, _first.id), "player 1 has no Drop out, and B does not drop them out")
	_press(1, JOY_BUTTON_B)
	_check(lobby.find(_third.id) != null and _intro.focus_of(_third.id) == "vote", "B does nothing on the start screen: a player who is not ready stays")
	var typist_at := _intro.focus_of(_typist.id)
	_intro.set_ready(_typist.id, true)
	_key(KEY_BACKSPACE)
	_key(KEY_ESCAPE)
	_check(lobby.find(_typist.id) != null and _typist.ready and _intro.focus_of(_typist.id) == typist_at, "Backspace and Esc do nothing either: the keyboard player stays, and stays ready")
	_intro.set_ready(_typist.id, false)
	_key(KEY_UP)
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	_check(lobby.find(_typist.id) == null and lobby.keyboard_player() == null, "the keyboard player drops out with two presses of Enter on their Drop out row")
	_key(KEY_ENTER)
	_typist = lobby.players[-1]
	_check(lobby.players.size() == 3 and _typist.keyboard and lobby.number_of(_typist.id) == 3, "the keyboard can join again, now as player 3")


## Only the Ready bar says that a player is ready, or not, with one press each way. A change to a player's own choices
## makes them not ready too, but moving does not. Select moves down, and Start chooses, as A does.
func _check_ready_and_start() -> void:
	var lobby := _intro.lobby
	var second := lobby.players[1]
	_check(second == _third and second.device == 1, "player 2 is on controller 1 now")
	_check(not _intro.can_start(), "Start does nothing while players are not ready")
	_intro.act(_first.id, "start", 0)
	# Starting writes the game length into Setup, so Setup still has its own rule when nothing started.
	_check(Setup.win_rule == &"none" and not _first.ready, "A on Start before everyone is ready does nothing")
	var vote := second.level_vote
	_press(1, JOY_BUTTON_START)
	_check(second.level_vote == posmod(vote + 1, Levels.ALL.size()) and not second.ready, "Start does what A does: on the vote row, it changes the vote, and the player is not ready")
	_press(1, JOY_BUTTON_BACK)
	_check(_intro.focus_of(second.id) == "ship", "Select moves to the next place, as down does")
	for i in 7:
		_press(1, JOY_BUTTON_BACK)
	_check(_intro.focus_of(second.id) == "ready", "player 2 goes down to their Ready bar")
	_press(1, JOY_BUTTON_START)
	_check(second.ready and not _intro.can_start(), "on the Ready bar, Start says that the player is ready, as A does")
	_press(1, JOY_BUTTON_B)
	_check(second.ready and _intro.focus_of(second.id) == "ready", "B does not make the player not ready")
	_press(1, JOY_BUTTON_A)
	_check(not second.ready and _intro.focus_of(second.id) == "ready", "one press of A on the Ready bar says that the player is not ready, with no question")
	_press(1, JOY_BUTTON_A)
	_check(second.ready, "one more says that they are ready again")
	_press(1, JOY_BUTTON_DPAD_UP)
	_press(1, JOY_BUTTON_DPAD_UP)
	_check(second.ready and _intro.focus_of(second.id) == "handicap", "moving does not make the player not ready")
	_press(1, JOY_BUTTON_DPAD_RIGHT)
	_check(not second.ready, "a new handicap makes them not ready at once")
	_press(1, JOY_BUTTON_DPAD_DOWN)
	_press(1, JOY_BUTTON_DPAD_DOWN)
	_press(1, JOY_BUTTON_A)
	_check(second.ready, "player 2 is ready again")
	for i in 4:
		_key(KEY_TAB)
	_check(_intro.focus_of(_typist.id) == "layout", "on the keyboard, Tab moves to the next place, as down does")
	for i in 4:
		_key(KEY_DOWN)
	_check(_intro.focus_of(_typist.id) == "ready", "the keyboard player goes down to their Ready bar")
	_key(KEY_ENTER)
	_check(_typist.ready, "one press of Enter on the Ready bar says that the keyboard player is ready")
	for i in 7:
		_press(0, JOY_BUTTON_DPAD_DOWN)
	_check(_intro.focus_of(_first.id) == "ready", "player 1 goes down to their Ready bar")
	_press(0, JOY_BUTTON_START)
	_check(_intro.can_start() and lobby.players.all(func(player: LobbyPlayer) -> bool: return _intro.focus_of(player.id) == "start"), "when every player is ready, everyone goes to Start")
	_key(KEY_ENTER)


## In the match, the keyboard flies the ship of the player who has it: player 3 here. Esc opens their menu. Player 3
## has no controller in the match either.
func _check_keyboard_in_the_match() -> void:
	_check(current_scene is World, "one more press of Enter on Start starts the match")
	var world := current_scene as World
	if world == null:
		return
	_check(Seat.all.size() == 3 and Seat.all[2].with_keyboard and not Seat.all[0].with_keyboard, "the world gets the three seats, and player 3's has the keyboard")
	_check(Setup.win_rule == &"kills" and Setup.win_count == 15, "the game length goes to Setup when the match starts")
	_check(world.keyboard_player() == 2, "the keyboard is player 3's in the match")
	_hold(KEY_W, true)
	var forward: ShipCommand = world.game.players[2].pilot.read(world.game.players[2])
	var still: ShipCommand = world.game.players[0].pilot.read(world.game.players[0])
	_hold(KEY_W, false)
	_check(forward.thrust.z < 0.0 and is_zero_approx(still.thrust.z), "W flies player 3's ship forward, and not player 1's")
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	world._unhandled_input(escape)
	_check(world.views[2].menu.is_open and not world.views[0].menu.is_open, "Esc opens player 3's menu, not player 1's")
	# A press on a controller that no player has. Player 3 plays on the keyboard and mouse.
	var free := InputEventJoypadButton.new()
	free.device = 7
	free.button_index = JOY_BUTTON_X
	free.pressed = true
	_check(world._player_of_event(free) == -1 and Seat.all[2].device == -1 and Seat.all[2].with_keyboard, "a controller that no one has does not go to the keyboard player")


## Holds a key down, or lets it go, as Godot sees it.
func _hold(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)
