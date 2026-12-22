class_name Intro
extends Control
## The start screen. Each player who has joined on this machine has a card. Every player sets up their own card the same
## way, says that they are ready, and then any player starts the match. See Lobby for what the screen keeps, StartLayout
## for where things go, StartFocus for the order of the places, StartCard for a card, and StartBoard for the rest.
##
## Each player has their own focus: the place that they are on. Up and down go through their places, and left and
## right change the value of a place. Select on a controller, or Tab on the keyboard, moves down too. A, Start, Enter,
## or Space chooses. B, Backspace, and Esc do nothing on the main screen: they go back only in Customize and in the
## credits. Every player also changes the settings for everyone: the game mode, the game length, the bots, and the
## hazards.
##
## Joining: at first, player 1 has the keyboard. Any button on a controller that no one has joins a new player. While
## the keyboard player waits for a controller ("Keyboard + any controller"), the first controller goes to them. When no
## player has the keyboard, Enter or Space joins a new player on the keyboard. The press that joins does nothing else.
## At most one player has the keyboard. The Controller row moves the keyboard from player to player.
##
## Dropping out: every player but player 1 has Drop out on their card. It takes two presses within a few seconds, as
## Quit does.
##
## Ready: one press on the Ready bar says that a player is ready, and one more says that they are not. A change to one
## of their own choices also makes them not ready. When every player is ready, everyone's focus goes to Start, and one
## more press starts the match. Start does nothing until every player is ready.
##
## The cursor: each player's left stick moves a cursor of their own, a ring in their colour. The mouse moves the cursor
## of the player who has the keyboard. The place under a cursor becomes its player's focus, and A, Start, or a click
## acts on it. Over an arrow of a value, the press steps the value that way. A player's cursor finds only the places
## that they can use: over another player's card, it is dim, and their focus stays where it was. The D-pad, Select, the
## arrow keys, and Tab hide the cursor, and then they move from the focus as always. See MenuCursor.

## How long a note shows, and how long a press of Quit or Drop out waits for the second press, in seconds.
const NOTE_TIME := 3.0
const QUIT_TIME := 3.0

## The lobby of this machine. It lasts while the game runs: see Lobby.this_machine().
var lobby: Lobby
var _board := StartBoard.new()
var _credits := CreditsPage.new()
## The card of each player, by player id.
var _cards := {}
## The place that each player on this machine is on, by player id.
var _focus := {}
## The cursor of each player on this machine, by player id. See MenuCursor.
var _cursors := {}
## Notes by place, each [text, the time when it goes].
var _notes := {}
## Until this time, a press of Quit quits.
var _quit_until := -1.0
## Until these times, by player id, a press of Drop out drops that player out.
var _drop_until := {}
var _random := RandomNumberGenerator.new()
var _dirty := true


func _ready() -> void:
	Controls.register()
	Seat.ensure_first()
	if Benchmark.wanted():
		Benchmark.start.call_deferred(get_tree())
		return
	if Online.wanted():
		get_tree().change_scene_to_file.call_deferred("res://world.tscn")
		return
	_random.randomize()
	lobby = Lobby.this_machine()
	lobby.changed.connect(_on_lobby_changed)
	var shade := ColorRect.new()
	shade.color = StartDraw.BACKGROUND
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	_board.lobby = lobby
	add_child(_board)
	add_child(_credits)
	resized.connect(_on_lobby_changed)
	refresh()


func _exit_tree() -> void:
	if lobby != null and lobby.changed.is_connected(_on_lobby_changed):
		lobby.changed.disconnect(_on_lobby_changed)


func _on_lobby_changed() -> void:
	_dirty = true


func _process(delta: float) -> void:
	if lobby == null:
		return
	var now := _now()
	for place: String in _notes.keys():
		if _notes[place][1] < now:
			_notes.erase(place)
			_dirty = true
	steer_cursors(delta)
	if _dirty:
		refresh()


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _unhandled_input(event: InputEvent) -> void:
	if lobby == null:
		return
	if event is InputEventMouseMotion:
		_point_mouse(event)
		return
	var player := _player_of_event(event)
	if player == null:
		return
	get_viewport().set_input_as_handled()
	var card: StartCard = _cards.get(player.id)
	if not (card != null and card.is_picking()) and _cursor_event(player.id, event):
		return
	if _credits.visible:
		if _credits.handle(event) or event.is_action_pressed("menu_up") or event.is_action_pressed("menu_down"):
			Sounds.play("click")
		return
	if card != null and card.customizing:
		var done := card.handle_customize(event)
		if done != "":
			Sounds.play("click")
			close_customize(player.id, done == "confirm")
		return
	handle(player.id, event)
	refresh()


## The player on this machine that an input belongs to. The keyboard and the mouse are the keyboard player's. When no
## player has them, Enter or Space joins a new player on the keyboard: see join_keyboard(). A controller is its
## player's. A button on a controller that no one has joins it: see join_controller(). Returns null when the input is
## no one's, or when it only joined.
func _player_of_event(event: InputEvent) -> LobbyPlayer:
	if event is InputEventKey or event is InputEventMouseButton:
		if not event.is_pressed():
			return null
		var typist := keyboard_player()
		if typist == null and not _credits.visible and event is InputEventKey and event.is_action_pressed("menu_accept"):
			join_keyboard()
		return typist
	if event is InputEventJoypadMotion:
		# A stick or a trigger counts only for a player who is choosing a new button.
		var picking := player_of_device(event.device)
		return picking if picking != null and _cards.has(picking.id) and _cards[picking.id].is_picking() else null
	if not event is InputEventJoypadButton or not event.pressed:
		return null
	var owner := player_of_device(event.device)
	if owner != null:
		return owner
	join_controller(event.device)
	return null


## The player on this machine who has the keyboard, or null.
func keyboard_player() -> LobbyPlayer:
	return lobby.keyboard_player()


## The player on this machine who has a controller, or null.
func player_of_device(device: int) -> LobbyPlayer:
	for player in lobby.local_players():
		if player.device == device and device >= 0:
			return player
	return null


## A controller that no one has: it goes to the keyboard player if they wait for one, or else it joins a new player.
func join_controller(device: int) -> void:
	var typist := keyboard_player()
	if typist != null and typist.device == -1:
		lobby.set_choice(typist.id, "device", device)
		Sounds.play("join")
		return
	var joined := lobby.join_here(device)
	if joined != null:
		Sounds.play("join")
		_focus[joined.id] = StartFocus.first(lobby, joined.id)


## Enter or Space, when no player has the keyboard: a new player joins on the keyboard alone. So the next controller
## that someone presses joins another player. The Controller row can add a controller.
func join_keyboard() -> void:
	var joined := lobby.join_here(LobbyPlayer.KEYBOARD_ONLY, true)
	if joined != null:
		Sounds.play("join")
		_focus[joined.id] = StartFocus.first(lobby, joined.id)


## Handles one input of a player on the main screen: moving, changing values, and choosing. Select, or Tab on the
## keyboard, moves down, and Start chooses, as A does. B, Backspace, and Esc do nothing here.
func handle(id: int, event: InputEvent) -> void:
	if lobby.find(id) == null:
		return
	var at := StartFocus.fix(lobby, id, _focus.get(id, ""))
	_focus[id] = at
	var down := event.is_action_pressed("menu_down") or StartFocus.is_select(event)
	if event.is_action_pressed("menu_up") or down:
		_focus[id] = StartFocus.move(lobby, id, at, 1 if down else -1)
		Sounds.play("click")
	elif event.is_action_pressed("menu_left") or event.is_action_pressed("menu_right"):
		var direction := -1 if event.is_action_pressed("menu_left") else 1
		if StartFocus.is_in_wide_row(at):
			_focus[id] = StartFocus.along(lobby, id, at, direction)
			Sounds.play("click")
		else:
			act(id, at, direction)
	elif event.is_action_pressed("menu_accept") or StartFocus.is_start(event):
		act(id, at, 0)


## Does what a place does: left (direction -1) and right (1) change its value, and A or Enter (0) chooses it.
func act(id: int, at: String, direction: int) -> void:
	var player := lobby.find(id)
	if player == null:
		return
	var step := direction if direction != 0 else 1
	var used := true
	match at:
		"mode":
			_note("mode", "Team match and Story mode are coming soon")
			used = false
		"rule":
			used = lobby.set_shared(id, "rule", Lobby.RULES[posmod(Lobby.RULES.find(lobby.rule) + step, Lobby.RULES.size())])
		"count":
			used = lobby.set_shared(id, "rule_count", Lobby.step_count(lobby.rule, lobby.rule_count, step))
		"vote":
			used = lobby.vote(id, posmod(player.level_vote + step, Levels.ALL.size()))
		"ship":
			used = lobby.set_choice(id, "ship_kind", ShipKinds.step(player.ship_kind, step))
		"colour":
			used = lobby.set_choice(id, "hue", lobby.next_free_hue(player.hue, step, id))
		"device":
			used = _change_input(id, direction)
		"layout":
			var presets := PadLayout.PRESET_ORDER
			used = lobby.set_choice(id, "layout", presets[posmod(presets.find(player.layout) + step, presets.size())])
		"customize":
			used = direction == 0
			if used:
				open_customize(id)
		"handicap":
			# Left and right stop at the ends, and A goes round.
			var handicap := posmod(player.handicap + 1, ShipStats.MOST_HANDICAP + 1) if direction == 0 else player.handicap + direction
			used = handicap >= 0 and handicap <= ShipStats.MOST_HANDICAP and lobby.set_choice(id, "handicap", handicap)
		"drop_out":
			# It plays its own sound.
			used = false
			if direction == 0:
				_press_drop_out(id)
		"ready":
			# One press: a player who is not ready is ready, and a player who is ready is not.
			used = direction == 0
			if used:
				set_ready(id, not player.ready)
		"join_here":
			# The card only shows how to join.
			used = false
		"host", "join":
			_note(at, "Coming soon")
			used = false
		"bots_add", "bots_remove":
			used = direction == 0 and _change_bots(id, at == "bots_add")
		"hazards":
			var level := posmod(lobby.hazards + 1, Lobby.HAZARDS.size()) if direction == 0 else lobby.hazards + direction
			used = level >= 0 and level < Lobby.HAZARDS.size() and lobby.set_shared(id, "hazards", level)
		"quit":
			used = direction == 0
			if used:
				_press_quit()
		"credits":
			used = direction == 0
			if used:
				_credits.open(credits_text())
		"start":
			# Start does nothing until every player is ready.
			used = direction == 0 and can_start()
			if used:
				begin()
			elif direction == 0:
				_note("start", "Start waits until every player is ready")
		_:
			if at.begins_with("bot_"):
				used = _change_bot(id, at.trim_prefix("bot_").to_int(), direction)
	if used:
		Sounds.play("click")


## Adds a bot, with the difficulty of the last bot, or takes the last bot away.
func _change_bots(id: int, add: bool) -> bool:
	var bots: Array[int] = lobby.bots.duplicate()
	if add and bots.size() < Setup.MOST_BOTS:
		bots.append(bots[-1] if not bots.is_empty() else Setup.difficulty)
	elif not add and not bots.is_empty():
		bots.pop_back()
	else:
		return false
	return lobby.set_shared(id, "bots", bots)


## Changes one bot's difficulty: left and right stop at the ends, and A goes round.
func _change_bot(id: int, bot: int, direction: int) -> bool:
	if bot < 0 or bot >= lobby.bots.size():
		return false
	var most := Setup.DIFFICULTIES.size() - 1
	var difficulty := posmod(lobby.bots[bot] + 1, most + 1) if direction == 0 else lobby.bots[bot] + direction
	if difficulty < 0 or difficulty > most:
		return false
	var bots: Array[int] = lobby.bots.duplicate()
	bots[bot] = difficulty
	return lobby.set_shared(id, "bots", bots)


## Changes how a player plays: the keyboard alone, the keyboard with a controller, or a controller alone. Left and right
## stop at the ends, and A goes round. Only the ways that the player can take now are there: see Lobby.inputs_of().
func _change_input(id: int, direction: int) -> bool:
	var ways := lobby.inputs_of(id)
	if ways.size() < 2:
		return false
	var at := ways.find(lobby.input_of(id))
	var next := posmod(at + 1, ways.size()) if direction == 0 else at + direction
	return next >= 0 and next < ways.size() and next != at and lobby.set_choice(id, "input", ways[next])


## Drop out takes two presses within a few seconds, as Quit does, so that one press by mistake does not drop a player
## out.
func _press_drop_out(id: int) -> void:
	if _now() < _drop_until.get(id, -1.0):
		drop_out(id)
		return
	_drop_until[id] = _now() + QUIT_TIME
	_note(_drop_note_place(id), "Press again to drop out")
	Sounds.play("click")


## Takes a player out of the game. Their card goes, and the other cards fill the room. Their controller, or the
## keyboard, is free to join again.
func drop_out(id: int) -> void:
	if not lobby.can_drop_out(id) or not lobby.remove_player(id):
		return
	_focus.erase(id)
	_drop_until.erase(id)
	_notes.erase(_drop_note_place(id))
	Sounds.play("click")


## Where the note of a player's Drop out is kept, among the notes.
static func _drop_note_place(id: int) -> String:
	return "drop_out_%d" % id


## Says that a player is ready, or not. When every player is ready, everyone on this machine goes to Start, and every
## cursor hides, so that the next press of A starts the match.
func set_ready(id: int, is_ready: bool) -> void:
	lobby.set_ready(id, is_ready)
	if is_ready and lobby.all_ready():
		for player in lobby.local_players():
			_focus[player.id] = "start"
			_hide_cursor(player.id)
	elif not is_ready:
		_focus[id] = "ready"


## Quit takes two presses, so that one press by mistake does not end everyone's game.
func _press_quit() -> void:
	if _now() < _quit_until:
		get_tree().quit()
		return
	_quit_until = _now() + QUIT_TIME
	_note("quit", "Press again to quit")


func _note(place: String, words: String) -> void:
	_notes[place] = [words, _now() + NOTE_TIME]
	_dirty = true


## Starts the match: the lobby writes the settings into Setup and picks the level, and the world opens.
func begin() -> void:
	Sounds.play("begin")
	lobby.start_match(_random)
	get_tree().change_scene_to_file("res://world.tscn")


## True when Start works: every player is ready.
func can_start() -> bool:
	return lobby.all_ready()


## The place that a player is on.
func focus_of(id: int) -> String:
	return _focus.get(id, "")


## The card of a player, or null.
func card_of(id: int) -> StartCard:
	return _cards.get(id)


func open_customize(id: int) -> void:
	var card := card_of(id)
	if card != null:
		card.open_customize()


## Closes a player's Customize. With keep false, their controls go back to how they were. The layout row then shows
## the starter layout that the page chose. Controls that changed are a change of the player's choices, so a player who
## is ready is not ready any more.
func close_customize(id: int, keep: bool) -> void:
	var card := card_of(id)
	if card == null:
		return
	card.close_customize(keep)
	var seat := lobby.seat_of(id)
	if seat != null:
		lobby.set_choice(id, "controls", seat.controls())
	refresh()


## Opens the Credits & licences page.
func open_credits() -> void:
	_credits.open(credits_text())


## The cursor of a player on this machine, or null.
func cursor_of(id: int) -> MenuCursor:
	return _cursors.get(id)


## Gives each player on this machine a cursor, and takes away the cursors of players who left. The cursors go on top
## of everything, the credits too.
func _keep_cursors() -> void:
	for id: int in _cursors.keys():
		var player := lobby.find(id)
		if player == null or not player.on_this_machine:
			_cursors[id].queue_free()
			_cursors.erase(id)
			_board.pointing.erase(id)
	for player in lobby.local_players():
		if not _cursors.has(player.id):
			var cursor := MenuCursor.new()
			add_child(cursor)
			_cursors[player.id] = cursor


## What a player's cursor can point at: their own card, and the shared places that they can use. While they
## customize, the places of their controls page, with Back and Confirm. While the credits show, Back.
func targets_of(id: int) -> Array:
	if _credits.visible:
		return _credits.targets()
	var card := card_of(id)
	if card == null:
		return []
	if card.customizing:
		return card.customize_targets()
	var places := StartFocus.places(lobby, id)
	var out: Array = []
	for each: Dictionary in card.targets() + _board.targets():
		if each["place"] in places:
			out.append(each)
	return out


## Where a player is: their focus, or while they customize, their place on the page. While the credits show, Back.
func _place_of(id: int) -> String:
	if _credits.visible:
		return "back"
	var card := card_of(id)
	if card != null and card.customizing:
		return card.customize_place()
	return _focus.get(id, "")


## Once a frame: each player's left stick moves their cursor, and each player goes to the place under their cursor.
## While a player customizes, their cursor stays on their card. While they choose a new button, it waits.
func steer_cursors(delta: float) -> void:
	for player in lobby.local_players():
		var cursor := cursor_of(player.id)
		var card := card_of(player.id)
		if cursor == null or card == null:
			continue
		cursor.colour = card.colour()
		cursor.area = card.get_global_rect() if card.customizing and not _credits.visible else Rect2()
		if card.is_picking():
			cursor.wait_for_centre()
			continue
		var id := player.id
		_hover(id, cursor.update(MenuCursor.stick_of(player.device), delta, func() -> Array: return targets_of(id), _place_of(id)))
		cursor.scroll_edges(_credits.scroller() if _credits.visible else card.scroller(), delta)


## A player's cursor is over a target, or over nothing ({}). Over a target, the player goes to its place, as a press
## of the D-pad would take them: it is gold, and their mote goes there. Their cursor takes the place of their mote. Over
## nothing, they stay where they were.
func _hover(id: int, target: Dictionary) -> void:
	var place: String = target.get("place", "")
	var card := card_of(id)
	if place == "" or card == null or _credits.visible:
		_board.pointing.erase(id)
		return
	if card.customizing:
		_board.pointing.erase(id)
		if card.hover_customize(place):
			Sounds.play("click")
		return
	_board.pointing[id] = place
	if _focus.get(id, "") != place:
		_focus[id] = place
		Sounds.play("click")
		_dirty = true


## The cursor's part of a player's input. A press that cycles, such as the D-pad, hides the cursor, and then does what
## it always did, from the place that the cursor was on. So does B in Customize, which goes to Back. A, Start, or a
## click acts on the target under the cursor: see _press(). Returns true when the cursor used the input.
func _cursor_event(id: int, event: InputEvent) -> bool:
	var cursor := cursor_of(id)
	if cursor == null:
		return false
	var card := card_of(id)
	var back := event.is_action_pressed("menu_back") or (event is InputEventKey and event.is_action_pressed("menu"))
	if MenuCursor.is_cycling(event) or (back and card != null and card.customizing and not _credits.visible):
		_hide_cursor(id)
		return false
	if MenuCursor.is_click(event):
		cursor.point_at(event.position)
		_hover(id, cursor.hover(targets_of(id)))
	elif not cursor.shown or not (MenuCursor.is_press(event) or StartFocus.is_start(event)):
		return false
	_press(id, cursor.hovered)
	return true


## A, Start, or a click with the cursor: it acts on the target under the cursor. An arrow steps its value that way,
## and the rest of a place does what A does there: a value steps on, and goes round. Over nothing, it does nothing.
func _press(id: int, target: Dictionary) -> void:
	if target.is_empty():
		return
	if _credits.visible:
		_credits.close()
		Sounds.play("click")
		return
	var card := card_of(id)
	if card != null and card.customizing:
		var done := card.press_customize(target)
		if done != "":
			Sounds.play("click")
			close_customize(id, done == "confirm")
		return
	var place: String = target["place"]
	_focus[id] = place
	act(id, place, target["way"])
	refresh()


func _hide_cursor(id: int) -> void:
	var cursor := cursor_of(id)
	if cursor != null:
		cursor.disappear()
	_board.pointing.erase(id)


## The mouse moves the cursor of the player who has the keyboard, but not while they choose a new key.
func _point_mouse(event: InputEventMouseMotion) -> void:
	var typist := keyboard_player()
	if typist == null:
		return
	var card := card_of(typist.id)
	var cursor := cursor_of(typist.id)
	if cursor != null and not (card != null and card.is_picking()):
		cursor.point_at(event.position)


## Shows the lobby: a card for each player, in the layout for their number, and the board around them.
func refresh() -> void:
	_dirty = false
	if lobby == null:
		return
	for id: int in _cards.keys():
		if lobby.find(id) == null:
			_cards[id].queue_free()
			_cards.erase(id)
			_focus.erase(id)
	for player in lobby.players:
		if not _cards.has(player.id):
			var card := StartCard.new()
			card.lobby = lobby
			card.player = player
			add_child(card)
			move_child(card, _credits.get_index())
			_cards[player.id] = card
		if player.on_this_machine:
			_focus[player.id] = StartFocus.fix(lobby, player.id, _focus.get(player.id, StartFocus.first(lobby, player.id)))
	_keep_cursors()
	var customizing := lobby.players.map(func(player: LobbyPlayer) -> bool: return _cards[player.id].customizing)
	var layout := StartLayout.of(size, lobby.players.size(), customizing)
	var rects: Array[Rect2] = layout["cards"]
	# Every card's rows have the same size of words: the largest that fits the room of every card. It depends on the
	# layout only, so a press that changes a value does not change it.
	var font := 20
	for pass_number in 2:
		for i in lobby.players.size():
			var player := lobby.players[i]
			var card: StartCard = _cards[player.id]
			card.player = player
			card.number = i + 1
			card.focus = _focus.get(player.id, "")
			card.drop_note = _notes.get(_drop_note_place(player.id), [""])[0]
			card.compact = StartLayout.is_strip(rects[i])
			card.font_limit = 20 if pass_number == 0 else font
			card.position = rects[i].position
			card.size = rects[i].size
			card.refresh()
			if not card.compact and not card.customizing:
				font = mini(font, card.font_size())
	_board.layout = layout
	_board.focus = _focus
	var shown := {}
	for place: String in _notes:
		shown[place] = _notes[place][0]
	_board.notes = shown
	var typist := keyboard_player()
	var waiting := lobby.number_of(typist.id) if typist != null and typist.device == -1 else 0
	_board.join_hint = join_hint(lobby.players.size(), _free_controllers().size(), waiting, typist == null)
	_board.queue_redraw()


## The controllers that are connected and that no player on this machine has.
func _free_controllers() -> Array[int]:
	var out: Array[int] = []
	for device in Input.get_connected_joypads():
		if player_of_device(device) == null:
			out.append(device)
	return out


## What the Join locally card says: how to join, for the controllers that are free, and with the keyboard when no
## player has it. waiting is the number of the keyboard player who waits for a controller, or 0.
static func join_hint(players: int, free_controllers: int, waiting: int, keyboard_free: bool) -> String:
	if players >= Screens.MOST_PLAYERS:
		return "4 players: the game is full."
	if keyboard_free:
		if free_controllers == 0:
			return "Connect a controller to join, or press Enter or Space on the keyboard."
		return "Press any button on a controller to join, or Enter or Space on the keyboard."
	if free_controllers == 0:
		return "Connect a controller to join."
	if waiting > 0:
		return "Press any button on a controller. The first goes to player %d. The next ones join." % waiting
	return "Press any button on a controller to join."


## The credits: who made the game, its licences, Godot's licence notice, and the licences of the libraries inside
## Godot. Godot's licence asks every game made with it to include its notice. Godot gives the text itself.
static func credits_text() -> String:
	var lines: Array[String] = [
		"FINITE SPACE",
		"",
		"Made by Pixelbandito and the Finite Space contributors.",
		"Copyright (C) 2026 Pixelbandito and the Finite Space contributors.",
		"",
		"Finite Space is free and open source. You can play it, study it, change it, and share it, on two conditions:",
		"- Give credit. Keep the copyright notices, and say that your work is based on Finite Space.",
		"- Share alike. If you share a changed version, share it on the same terms, with its source.",
		"",
		"The code (scripts, shaders, tests, and project settings) is under the GNU Affero General Public License, version 3 or any later version (AGPL-3.0-or-later), with an extra permission for platform libraries.",
		"The art, sound, music, levels, and docs are under Creative Commons Attribution-ShareAlike 4.0 International (CC BY-SA 4.0).",
		"A file that says otherwise in its own header follows its header.",
		"See LICENSING.md, LICENSE, and LICENSE-ASSETS.txt with the source code.",
		"",
		"Extra permission for platform libraries, under section 7 of the GNU AGPL version 3:",
		"If you modify this Program, or any covered work, by linking or combining it with a platform library (or a modified version of that library), containing parts covered by the terms of that library's own license, the licensors of this Program grant you additional permission to convey the resulting work.",
		"A \"platform library\" is a library or software development kit that a game store or a game console provides, so that games can run on that platform or use its services. Examples are the Steamworks SDK and the SDKs of console makers.",
		"This permission does not change the license of the platform library, and it does not remove any duty to provide the Corresponding Source of the covered work itself.",
		"",
		"The sounds of shots, explosions, Begin, and the menu clicks are made in jsfxr. The game's own tools make the join sounds and the engine hums.",
		"",
		"This game uses Godot Engine, available under the following license:",
		"",
		Engine.get_license_text(),
		"",
		"Godot Engine includes these libraries, under these licenses:",
		"",
	]
	if SteamApp.in_build():
		# The desktop builds play over Steam with GodotSteam, under the MIT licence.
		lines.append_array(["This game uses GodotSteam, available under the following license:", "",
				FileAccess.get_file_as_string("res://addons/godotsteam/license.md"),
				"GodotSteam brings the Steamworks SDK's library, under Valve's Steamworks SDK license.", ""])
	for component: Dictionary in Engine.get_copyright_info():
		for part: Dictionary in component["parts"]:
			lines.append("%s: %s. %s" % [component["name"], part["license"], " ".join(part["copyright"])])
	lines.append("")
	lines.append("The full texts of those licenses:")
	var licenses := Engine.get_license_info()
	for name: String in licenses:
		lines.append("")
		lines.append(name)
		lines.append(licenses[name])
	return "\n".join(lines)
