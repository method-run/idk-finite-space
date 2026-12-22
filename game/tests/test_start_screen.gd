extends SceneTree
## Checks the start screen: the lobby and its changes, its plain data, who changes the settings for everyone, the level
## vote, what Start writes into Setup, the order of each player's places, the layout of the cards for 1 to 4 players,
## joining, Customize, Ready and Start, and the card of a player on another machine.
## Run from the repository root: npm test

var _failures := 0
var _frame := 0
var _intro: Intro


func _init() -> void:
	Controls.register()
	_check_lobby()
	_check_plain_data()
	_check_shared()
	_check_votes()
	_check_start_match()
	_check_focus()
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
	var screen := SubViewport.new()
	screen.size = Vector2i(1280, 720)
	root.add_child(screen)
	_intro = load("res://intro.tscn").instantiate()
	screen.add_child(_intro)


func _process(_delta: float) -> bool:
	_frame += 1
	match _frame:
		3:
			_check(_intro.lobby != null and _intro.lobby.players.size() == 1, "the start screen opens with player 1")
			_check(_intro.size == Vector2(1280.0, 720.0), "the start screen fills the screen")
			_check_joining()
		4:
			_check_moving()
		5:
			_check_customize()
		6:
			_check_remote_card()
		8:
			_check_cards_fit()
		9:
			_check_ready_and_start()
		20:
			_check(current_scene is World, "one more press of A on Start starts the match")
			_check(Seat.all.size() == 2, "the world gets both players' seats")
			_check(Setup.win_rule == &"kills" and Setup.win_count == 15, "the game length goes to Setup when the match starts")
			return _finish()
	return false


func _finish() -> bool:
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)
	return true


func _check_lobby() -> void:
	Seat.all.clear()
	var lobby := Lobby.new()
	var changes := [0]
	lobby.changed.connect(func() -> void: changes[0] += 1)
	var first := lobby.join_here(-1, true)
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
	_check(lobby.set_choice(first.id, "device", LobbyPlayer.KEYBOARD_ONLY) and Seat.all[0].device == -1, "the keyboard player can play on the keyboard alone")
	_check(not lobby.set_choice(second.id, "device", -1), "a controller player keeps a controller")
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


func _check_plain_data() -> void:
	Seat.all.clear()
	var lobby := Lobby.new()
	var here := lobby.join_here(-1, true)
	var away := LobbyPlayer.new()
	away.on_this_machine = false
	away.machine = "Den"
	away.ship_kind = ShipKinds.TRI_HUMP
	away.handicap = 1
	away.level_vote = 2
	away.ready = true
	lobby.add_player(away)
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


func _check_shared() -> void:
	Seat.all.clear()
	var lobby := Lobby.new()
	var first := lobby.join_here(-1, true)
	var second := lobby.join_here(2)
	_check(lobby.can_change_shared(first.id) and not lobby.can_change_shared(second.id), "offline, only player 1 changes the settings for everyone")
	_check(not lobby.set_shared(second.id, "hazards", 0) and lobby.hazards == Lobby.NORMAL_HAZARDS, "player 2 cannot change the hazards")
	_check(not lobby.set_shared(first.id, "mode", "team_match") and lobby.mode == "free_for_all", "a mode that is coming soon is refused")
	_check(lobby.set_shared(first.id, "rule", "lives") and lobby.rule_count == 3, "a new rule starts at its own count")
	_check(lobby.set_shared(first.id, "rule_count", 99) and lobby.rule_count == Lobby.MOST_COUNTS["lives"], "the count stops at the most")
	lobby.set_shared(first.id, "rule", "none")
	_check(not lobby.set_shared(first.id, "rule_count", 5), "No limit has no count")
	_check(not lobby.set_shared(first.id, "bots", [0, 0, 0, 0, 0]), "five bots are too many")
	_check(lobby.set_shared(first.id, "bots", [9, -1]) and Array(lobby.bots) == [4, 0], "each bot's difficulty stays in the list of difficulties")
	_check(Lobby.step_count("kills", 10, 1) == 15 and Lobby.step_count("kills", 50, 1) == 50, "the kills count steps up, and stops at the most")
	_check(Lobby.step_count("lives", 3, -1) == 2 and Lobby.step_count("lives", 1, -1) == 1, "the lives count steps down, and stops at 1")
	lobby.online = "join:192.168.1.20"
	_check(not lobby.can_change_shared(first.id), "a machine that joins does not change them: the host owns them")
	lobby.online = "host"
	_check(lobby.can_change_shared(first.id), "the host's player 1 changes them")


func _check_votes() -> void:
	Seat.all.clear()
	var lobby := Lobby.new()
	var players: Array[LobbyPlayer] = [lobby.join_here(-1, true), lobby.join_here(1), lobby.join_here(2), lobby.join_here(3)]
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
	var first := lobby.join_here(-1, true)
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


func _check_focus() -> void:
	Seat.all.clear()
	var lobby := Lobby.new()
	var first := lobby.join_here(-1, true)
	var second := lobby.join_here(1)
	var expected := ["mode", "rule", "vote", "ship", "colour", "device", "layout", "customize", "handicap", "ready", "bot_0", "bots_add", "bots_remove", "hazards", "quit", "credits", "start"]
	_check(Array(StartFocus.places(lobby, first.id)) == expected, "player 1 goes through the game mode and length, their card, the side cards, then Quit, Credits, and Start")
	expected = ["vote", "ship", "colour", "layout", "customize", "handicap", "ready", "quit", "credits", "start"]
	_check(Array(StartFocus.places(lobby, second.id)) == expected, "player 2 goes through their own card, then Quit, Credits, and Start")
	lobby.set_shared(first.id, "rule", "kills")
	var places := StartFocus.places(lobby, first.id)
	_check(places.find("count") == places.find("rule") + 1, "with a count, the count comes after the rule")
	_check(StartFocus.move(lobby, first.id, "start", 1) == "mode" and StartFocus.move(lobby, first.id, "mode", -1) == "quit", "up and down go round")
	_check(StartFocus.move(lobby, first.id, "hazards", 1) == "quit" and StartFocus.move(lobby, second.id, "ready", 1) == "quit", "after the last row of the cards come Quit, Credits, and Start")
	_check(StartFocus.move(lobby, first.id, "bots_remove", 1) == "hazards" and StartFocus.move(lobby, first.id, "bots_add", -1) == "bot_0", "+ and - are one row")
	_check(StartFocus.along(lobby, first.id, "quit", 1) == "credits" and StartFocus.along(lobby, first.id, "start", 1) == "start", "left and right go along the bottom row, and stop at its ends")
	lobby.set_shared(first.id, "rule", "none")
	_check(StartFocus.fix(lobby, first.id, "count") == "rule", "when the count goes, its player goes to the rule")
	lobby.set_shared(first.id, "bots", [])
	_check(StartFocus.fix(lobby, first.id, "bot_0") == "bots_add", "when the last bot goes, its player goes to +")
	var away := LobbyPlayer.new()
	away.on_this_machine = false
	lobby.add_player(away)
	_check(StartFocus.rows(lobby, away.id).is_empty(), "a player on another machine has no places here")
	lobby.online = "join:10.0.0.2"
	places = StartFocus.places(lobby, first.id)
	_check(not "mode" in places and not "hazards" in places and places[0] == "vote", "on a machine that joins, player 1 has only their own card and the bottom row")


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


func _check_join_hint() -> void:
	_check(Intro.join_hint(4, 2, false).contains("full"), "a full game says so")
	_check(Intro.join_hint(1, 0, true) == "Connect a controller to join.", "with no free controller, connect one")
	_check(Intro.join_hint(1, 1, true).contains("first goes to player 1"), "while player 1 waits, the first controller goes to them")
	_check(Intro.join_hint(2, 1, false) == "Press any button on a controller to join.", "with a free controller, press any button")


## A press of a button on a controller.
func _press(device: int, button: JoyButton) -> void:
	var press := InputEventJoypadButton.new()
	press.device = device
	press.button_index = button
	press.pressed = true
	_intro._unhandled_input(press)


func _key(key: Key) -> void:
	var press := InputEventKey.new()
	press.physical_keycode = key
	press.pressed = true
	_intro._unhandled_input(press)


func _check_joining() -> void:
	var lobby := _intro.lobby
	var first := lobby.players[0]
	_check(first.keyboard and _intro.focus_of(first.id) == "vote", "player 1 has the keyboard, and starts on their card")
	_press(0, JOY_BUTTON_X)
	_check(lobby.players.size() == 1 and first.device == 0 and Seat.all[0].device == 0, "the first controller goes to player 1, who waits for one")
	_press(1, JOY_BUTTON_Y)
	_check(lobby.players.size() == 2 and lobby.players[1].device == 1, "any button on another controller joins player 2")
	var second := lobby.players[1]
	_check(_intro.focus_of(second.id) == "vote" and second.level_vote == Levels.current, "the press that joins does nothing else")
	_press(1, JOY_BUTTON_A)
	_check(second.level_vote == posmod(Levels.current + 1, Levels.ALL.size()), "after that, player 2's A changes their own vote")


func _check_moving() -> void:
	var lobby := _intro.lobby
	var first := lobby.players[0]
	_key(KEY_UP)
	_check(_intro.focus_of(first.id) == "rule", "up from player 1's card goes to the game length")
	_key(KEY_RIGHT)
	_check(lobby.rule == "kills" and lobby.rule_count == 10, "right changes the rule to kills, from 10")
	_key(KEY_DOWN)
	_key(KEY_RIGHT)
	_check(_intro.focus_of(first.id) == "count" and lobby.rule_count == 15, "the count comes next, and right steps it up")
	var second := lobby.players[1]
	_press(1, JOY_BUTTON_DPAD_UP)
	_check(_intro.focus_of(second.id) == "quit", "up from player 2's first row goes round to the bottom row")
	_press(1, JOY_BUTTON_DPAD_RIGHT)
	_check(_intro.focus_of(second.id) == "credits" and _intro.focus_of(first.id) == "count", "each player has a focus of their own")
	_press(1, JOY_BUTTON_DPAD_DOWN)
	_check(_intro.focus_of(second.id) == "vote", "down from the bottom row goes round to the card")


func _check_customize() -> void:
	var lobby := _intro.lobby
	var second := lobby.players[1]
	var seat := lobby.seat_of(second.id)
	for i in 4:
		_press(1, JOY_BUTTON_DPAD_DOWN)
	_check(_intro.focus_of(second.id) == "customize", "player 2 goes down to Customize")
	_press(1, JOY_BUTTON_A)
	var card := _intro.card_of(second.id)
	_check(card.customizing, "A on Customize fills the card with the controls")
	_press(1, JOY_BUTTON_DPAD_RIGHT)
	_check(seat.pad.preset == "Stick moves", "the page changes the layout at once")
	_press(1, JOY_BUTTON_B)
	_check(card.customizing and card.customize_place() == "back", "B goes to Back first")
	_press(1, JOY_BUTTON_B)
	_check(not card.customizing and seat.pad.preset == "Default" and second.layout == "Default", "B on Back puts the controls back as they were")
	_press(1, JOY_BUTTON_A)
	_press(1, JOY_BUTTON_DPAD_RIGHT)
	_press(1, JOY_BUTTON_START)
	_check(not card.customizing and seat.pad.preset == "Stick moves" and second.layout == "Stick moves", "Start confirms, and the layout row shows the new layout")
	_press(1, JOY_BUTTON_DPAD_UP)
	_check(_intro.focus_of(second.id) == "layout", "after Customize, the player is still on their card")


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
	_check(Seat.all.size() == 2, "it has no seat here")
	# The card draws in the next frame. A script error there fails the test.
	card.slow = true
	card.queue_redraw()


func _check_cards_fit() -> void:
	var lobby := _intro.lobby
	var away := lobby.players[2]
	lobby.remove_player(away.id)
	lobby.join_here(2)
	lobby.join_here(3)
	_intro.refresh()
	for player in lobby.players:
		var card := _intro.card_of(player.id)
		_check(card.fits() and card.font_size() >= 12, "player %d's card fits, with 4 players" % lobby.number_of(player.id))
	var sizes := lobby.players.map(func(player: LobbyPlayer) -> int: return _intro.card_of(player.id).font_size())
	_check(sizes.all(func(size: int) -> bool: return size == sizes[0]), "every card has the same size of words")
	lobby.remove_player(lobby.players[3].id)
	lobby.remove_player(lobby.players[2].id)
	_intro.refresh()


func _check_ready_and_start() -> void:
	var lobby := _intro.lobby
	var first := lobby.players[0]
	var second := lobby.players[1]
	_check(not _intro.can_start(), "Start does nothing while players are not ready")
	_intro.act(first.id, "start", 0)
	# Starting writes the game length into Setup, so Setup still has its own rule when nothing started.
	_check(Setup.win_rule == &"none" and not first.ready, "A on Start before everyone is ready does nothing")
	_press(1, JOY_BUTTON_START)
	_check(second.ready and not _intro.can_start(), "Start on a controller says that its player is ready")
	_press(1, JOY_BUTTON_B)
	_check(not second.ready and _intro.focus_of(second.id) == "ready", "B says that the player is not ready, on their Ready bar")
	_press(1, JOY_BUTTON_A)
	_check(second.ready, "A on the Ready bar says that the player is ready")
	_intro.act(first.id, "ready", 0)
	_check(_intro.can_start() and _intro.focus_of(first.id) == "start" and _intro.focus_of(second.id) == "start", "when every player is ready, everyone goes to Start")
	_key(KEY_ENTER)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)
