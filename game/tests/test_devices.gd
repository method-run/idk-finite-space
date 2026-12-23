extends SceneTree
## Checks that each player plays on one device: the keyboard and mouse, or one controller. Player 1's first press
## decides their device. A press on a device that no player has joins a new player, but stick drift, a trigger that
## rests half pressed, and the mouse's motion do not. The same press from two devices in the same few frames, as Steam
## Input's ghost devices send it, makes one player. Change device waits for a press on a new device, and a press on the
## player's own device cancels it. A player whose controller disconnects keeps their place for the next press on a free
## device. In the match, a keyboard player never takes a controller. The words on the screen name no button by its
## letters. Run from the repository root: npm test
##
## The controllers here are numbers from 20 up, which no real controller has, so a controller on this machine does
## not join.

var _failures := 0
var _frame := 0
## The viewport that the start screen draws in, as the window would.
var _screen: SubViewport
var _intro: Intro
var _world: World


func _init() -> void:
	Controls.register()
	_check_presses()
	_check_ghost_presses()
	_check_join_hints()
	_check_help_words()
	_reset()
	_screen = SubViewport.new()
	_screen.size = Vector2i(1280, 720)
	root.add_child(_screen)
	_intro = load("res://intro.tscn").instantiate()
	_screen.add_child(_intro)


## The game's choices as they are when it starts, so that this test does not depend on the others.
func _reset() -> void:
	Seat.all.clear()
	Lobby.current = null
	Levels.current = 0
	Setup.bots = 1
	Setup.bot_difficulties.clear()
	Setup.difficulty = 0
	Setup.drones = -1
	Setup.win_rule = &"none"


func _process(_delta: float) -> bool:
	_frame += 1
	match _frame:
		3:
			_check_first_press()
			_check_joining()
			_check_ghost_players()
		4:
			_check_change_device()
			_check_disconnect()
			_check_the_trap()
			_check_card_words()
			_screen.queue_free()
			_intro = null
		6:
			_reset()
			# Player 1 has no device yet, player 2 plays on controller 40, and player 3 has no device yet.
			Seat.ensure_first()
			Seat.join(40)
			Seat.join(-1)
			_world = load("res://world.tscn").instantiate()
			root.add_child(_world)
		9:
			_check_the_match()
		11:
			_check_match_words()
			return _finish()
	return false


func _finish() -> bool:
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)
	return true


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


## What counts as a press, and what does not.
func _check_presses() -> void:
	var presses := DevicePresses.new()
	_check(presses.press_of(_key_event(KEY_ESCAPE)) == "key", "a key that goes down is a press, Esc too")
	var echo := _key_event(KEY_A)
	echo.echo = true
	_check(presses.press_of(echo) == "", "a key that repeats while it is held is no new press")
	_check(presses.press_of(_key_event(KEY_SHIFT)) == "", "Shift alone is no press")
	var up := _key_event(KEY_A)
	up.pressed = false
	_check(presses.press_of(up) == "", "a key that comes up is no press")
	_check(presses.press_of(_click_event(MOUSE_BUTTON_LEFT)) == "key", "a click is a press")
	_check(presses.press_of(_click_event(MOUSE_BUTTON_WHEEL_UP)) == "", "the wheel is no press")
	_check(presses.press_of(InputEventMouseMotion.new()) == "", "the mouse's motion is no press")
	_check(DevicePresses.device_of(_click_event(MOUSE_BUTTON_LEFT)) == LobbyPlayer.KEYBOARD and DevicePresses.device_of(_key_event(KEY_A)) == LobbyPlayer.KEYBOARD, "the keyboard and the mouse are one device")
	_check(presses.press_of(_button_event(20, JOY_BUTTON_X)) == "button %d" % JOY_BUTTON_X, "a button that goes down is a press")
	_check(presses.press_of(_axis_event(20, JOY_AXIS_LEFT_X, 0.4)) == "", "a stick that drifts a little is no press")
	_check(presses.press_of(_axis_event(20, JOY_AXIS_LEFT_X, 0.7)) == "axis %d +" % JOY_AXIS_LEFT_X, "a stick pushed well past its dead zone is a press")
	_check(presses.press_of(_axis_event(20, JOY_AXIS_LEFT_X, 0.9)) == "", "a stick that stays pushed is one press")
	presses.press_of(_axis_event(20, JOY_AXIS_LEFT_X, 0.1))
	_check(presses.press_of(_axis_event(20, JOY_AXIS_LEFT_X, -0.8)) == "axis %d -" % JOY_AXIS_LEFT_X, "after the stick comes back, a push the other way is a new press")
	_check(presses.press_of(_axis_event(20, JOY_AXIS_TRIGGER_RIGHT, 0.6)) == "", "a trigger that rests half pressed is no press")
	_check(presses.press_of(_axis_event(20, JOY_AXIS_TRIGGER_RIGHT, 0.9)) != "", "a trigger pulled far is a press")


## Two devices that send the same press in the same few frames make one press: the first device's. The same press as a
## player's own controller makes none.
func _check_ghost_presses() -> void:
	var presses := DevicePresses.new()
	presses.hold(20, "button 0")
	presses.hold(21, "button 0")
	_check(_steps(presses, DevicePresses.GHOST_FRAMES - 1).is_empty(), "a press on a free controller waits a few frames")
	_check(_steps(presses, 1) == [20] and presses.ghosts.has(21), "the same press from two devices in the same frame counts once, for the first device, and the second looks like a ghost")
	presses.hold(22, "button 1")
	_steps(presses, 2)
	presses.hold(23, "button 1")
	_check(_steps(presses, DevicePresses.GHOST_FRAMES * 2) == [22], "the ghost's copy that comes two frames later does not count either")
	presses.note(5, "button 2")
	presses.hold(24, "button 2")
	_check(_steps(presses, DevicePresses.GHOST_FRAMES * 2).is_empty() and presses.ghosts.has(24), "the same press as a player's own controller does not count, so the ghost of a player's controller joins no one")
	presses.hold(25, "button 0")
	presses.hold(26, "button 3")
	_check(_steps(presses, DevicePresses.GHOST_FRAMES) == [25, 26], "presses of two different buttons in the same frame are two presses")
	presses.hold(21, "button 4")
	_check(_steps(presses, DevicePresses.GHOST_FRAMES) == [21] and not presses.ghosts.has(21), "a press on its own, on a device that looked like a ghost, counts")


## Steps the presses some frames, and gives the devices whose presses counted.
func _steps(presses: DevicePresses, frames: int) -> Array:
	var out := []
	for i in frames:
		out.append_array(presses.step())
	return out


## The Join locally card says what the next press on a free device does, and names no button.
func _check_join_hints() -> void:
	_check(Intro.join_hint(1, 2, true, 1) == "Press any button on a controller, or any key, to play as player 1.", "while player 1 has no device, any button or key plays as player 1")
	_check(Intro.join_hint(2, 1, false, 0) == "Press any button on a controller to join.", "with a free controller, any button joins")
	_check(Intro.join_hint(2, 0, true, 0) == "Press any key to join, or connect a controller.", "with no free controller, any key joins")
	_check(Intro.join_hint(2, 0, false, 0) == "Connect a controller to join.", "with no free device, the card asks for a controller")
	_check(Intro.join_hint(4, 1, false, 0).contains("full") and Intro.join_hint(4, 1, false, 3) == "Press any button on a controller to play as player 3.", "a full game says so, but a player who waits for a device still gets the next press")
	for hint in [Intro.join_hint(1, 2, true, 1), Intro.join_hint(2, 1, true, 0), Intro.join_hint(3, 0, true, 0)]:
		_check(_letters_in(hint).is_empty(), "the join hint names no button: %s" % hint)


## The help of the menu and the controls name a controller's buttons by their icons, on every kind of controller.
func _check_help_words() -> void:
	var keyboard := Seat.new(-1, true)
	var pad := Seat.new(20)
	_check(_letters_in(PlayerMenu.help_line(keyboard)).is_empty() and PlayerMenu.help_line(keyboard).contains("Enter"), "the menu's help for the keyboard names keys")
	_check(_letters_in(PlayerMenu.help_line(pad)).is_empty() and PlayerMenu.help_line(pad).contains("{bottom}"), "the menu's help for a controller shows the icon of the button that chooses")
	for kind: String in Controls.BUTTON_NAMES:
		for preset: String in PadLayout.PRESET_ORDER:
			var help := PadLayout.new(preset).help(kind)
			_check(_letters_in(help).is_empty(), "the help of %s on a %s controller names no button by its letters: %s" % [preset, kind, _letters_in(help)])
	_check(_letters_in(TwinStickPilot.help(pad)).is_empty(), "the help of a top-down level names no button by its letters")


## The names of buttons by their letters in some words, such as "A", "Cross", or "RT". Names in braces are icons, and
## do not count. A name with a space, such as "left stick", says where a part is, so it does not count. "View" and
## "Menu" are words of the game too, such as "View: cockpit", so they do not count either.
func _letters_in(words: String) -> Array:
	var plain := RegEx.create_from_string("\\{[a-z_0-9]+\\}").sub(words, " ", true)
	var found := []
	for kind: String in Controls.BUTTON_NAMES:
		for name: String in Controls.BUTTON_NAMES[kind].values():
			if " " in name or name in ["View", "Menu"] or name in found:
				continue
			if RegEx.create_from_string("\\b%s\\b" % name).search(plain) != null:
				found.append(name)
	return found


## Player 1 has no device until their first press. Small moves of a free controller do not count, and the first press
## that counts makes the controller theirs.
func _check_first_press() -> void:
	var lobby := _intro.lobby
	var first := lobby.players[0]
	_intro.refresh()
	_check(lobby.players.size() == 1 and first.device == -1 and not first.keyboard, "the start screen opens with player 1, who has no device yet")
	_check(_message(first.id) == "Press any button to play", "player 1's card asks for a press")
	_check(_intro._board.join_hint.contains("to play as player 1"), "the Join locally card says that the next press plays as player 1")
	_motion(20, JOY_AXIS_LEFT_X, 0.4)
	_motion(20, JOY_AXIS_TRIGGER_LEFT, 0.6)
	var mouse := InputEventMouseMotion.new()
	mouse.position = Vector2(400.0, 300.0)
	_intro._unhandled_input(mouse)
	_settle()
	_check(first.device == -1 and not first.keyboard and lobby.players.size() == 1, "stick drift, a trigger that rests half pressed, and the mouse's motion are no press")
	var vote := first.level_vote
	_press(20, JOY_BUTTON_X)
	_check(first.device == -1, "a press on a free controller waits a few frames, in case a ghost device sends it too")
	_settle()
	_check(lobby.players.size() == 1 and first.device == 20 and not first.keyboard and Seat.all[0].device == 20, "player 1's first press, on a controller, makes that controller theirs")
	_check(_intro.focus_of(first.id) == "vote" and first.level_vote == vote, "the press that decides does nothing else")
	_check(_intro.card_of(first.id).message().is_empty() and _intro.card_of(first.id).device_text() == "Controller", "then player 1's card shows its rows, and names their controller")


## Any press on a free device joins: Esc, a stick pushed far, a trigger pulled far. A new player's cursor waits for their
## stick to come back to the middle, so the push that joins does not move it.
func _check_joining() -> void:
	var lobby := _intro.lobby
	_key(KEY_ESCAPE)
	var typist := lobby.players[-1]
	_check(lobby.players.size() == 2 and typist.keyboard and typist.device == LobbyPlayer.KEYBOARD, "Esc, a key that the start screen uses, joins a player on the free keyboard, at once")
	_check(_intro.focus_of(typist.id) == "vote" and not _intro._credits.visible, "the key that joins does nothing else")
	_key(KEY_A)
	_click(Vector2(5.0, 5.0))
	_check(lobby.players.size() == 2, "after that, the keys and the mouse are player 2's: they join no one")
	_stick(21, Vector2(0.0, 0.9))
	_motion(21, JOY_AXIS_LEFT_Y, 0.9)
	_settle()
	var pusher := lobby.players[-1]
	_check(lobby.players.size() == 3 and pusher.device == 21, "a stick pushed far on a free controller joins a new player")
	var cursor := _intro.cursor_of(pusher.id)
	for i in 10:
		_intro.steer_cursors(1.0 / 60.0)
	_check(cursor != null and not cursor.shown, "the push that joins does not show or move their cursor")
	_stick(21, Vector2.ZERO)
	_intro.steer_cursors(1.0 / 60.0)
	_stick(21, Vector2(0.0, 0.9))
	_intro.steer_cursors(1.0 / 60.0)
	_check(cursor != null and cursor.shown, "once the stick came back to the middle, a new push shows the cursor")
	_stick(21, Vector2.ZERO)
	_motion(21, JOY_AXIS_LEFT_Y, 0.0)
	_motion(22, JOY_AXIS_TRIGGER_RIGHT, 0.95)
	_settle()
	_check(lobby.players.size() == 4 and lobby.players[-1].device == 22, "a trigger pulled far on a free controller joins a new player")
	_free_press(23, JOY_BUTTON_A)
	_check(lobby.players.size() == 4 and lobby.player_of_device(23) == null, "a fifth player finds no room")
	_intro.drop_out(lobby.players[3].id)
	_intro.drop_out(lobby.players[2].id)
	_check(lobby.players.size() == 2, "players 3 and 4 drop out")


## Steam Input can show one controller as two devices. One press on it makes one player, not two.
func _check_ghost_players() -> void:
	var lobby := _intro.lobby
	_wait()
	_press(28, JOY_BUTTON_A)
	_press(29, JOY_BUTTON_A)
	_settle()
	_check(lobby.players.size() == 3 and lobby.players[-1].device == 28 and lobby.player_of_device(29) == null, "the same press on two devices in the same frame makes one player")
	_press(28, JOY_BUTTON_Y)
	_press(29, JOY_BUTTON_Y)
	_settle()
	_check(lobby.players.size() == 3 and lobby.player_of_device(29) == null, "the ghost's copies of that player's presses join no one")
	_wait()
	_press(30, JOY_BUTTON_B)
	_intro.take_presses()
	_intro.take_presses()
	_press(31, JOY_BUTTON_B)
	_settle()
	_check(lobby.players.size() == 4 and lobby.player_of_device(30) != null and lobby.player_of_device(31) == null, "a copy that comes two frames later joins no one either")
	_intro.drop_out(lobby.players[3].id)
	_intro.drop_out(lobby.players[2].id)


## Change device waits for a press on a free device. A press on the player's own device cancels. The new device is
## theirs, their old one is free, and the change makes them not ready.
func _check_change_device() -> void:
	var lobby := _intro.lobby
	var first := lobby.players[0]
	var typist := lobby.players[1]
	_intro._focus[first.id] = "change_device"
	_intro.set_ready(first.id, true)
	_press(20, JOY_BUTTON_DPAD_RIGHT)
	_press(20, JOY_BUTTON_DPAD_LEFT)
	_check(not _intro.is_changing_device(first.id) and first.device == 20 and first.ready, "left and right on Change device change nothing")
	_press(20, JOY_BUTTON_A)
	_check(_intro.is_changing_device(first.id) and _intro.card_of(first.id).waiting and first.device == 20 and first.ready, "A on Change device waits for a press on a new device, and nothing changes yet")
	_check(_message(first.id) == "Press any button on the new device", "the card asks for a press on the new device")
	_check(_intro._board.join_hint.contains("to play as player 1"), "the Join locally card says that the next press goes to player 1")
	_press(20, JOY_BUTTON_B)
	_check(not _intro.is_changing_device(first.id) and first.device == 20 and first.ready and _intro.focus_of(first.id) == "change_device", "a press on their own controller cancels, and does nothing else")
	_press(20, JOY_BUTTON_A)
	_free_press(24, JOY_BUTTON_Y)
	_check(first.device == 24 and lobby.player_of_device(20) == null and lobby.players.size() == 2 and Seat.all[0].device == 24, "the next press on a free controller makes it theirs, and their old controller is free")
	_check(not first.ready, "a new device makes a ready player not ready")
	_free_press(20, JOY_BUTTON_A)
	_check(lobby.players.size() == 3 and lobby.players[-1].device == 20, "their old controller can join a new player")
	_intro.drop_out(lobby.players[2].id)
	_intro._focus[typist.id] = "change_device"
	_key(KEY_ENTER)
	_check(_intro.is_changing_device(typist.id), "the keyboard player waits for a new device too")
	_key(KEY_SPACE)
	_check(not _intro.is_changing_device(typist.id) and typist.keyboard, "any key cancels the keyboard player's wait")
	_key(KEY_ENTER)
	_free_press(25, JOY_BUTTON_X)
	_check(typist.device == 25 and not typist.keyboard and not Seat.all[1].with_keyboard and lobby.keyboard_player() == null, "the keyboard player moves to a controller, and the keyboard is free")
	_intro._focus[first.id] = "change_device"
	_press(24, JOY_BUTTON_A)
	_key(KEY_ENTER)
	_check(first.keyboard and Seat.all[0].with_keyboard and Seat.all[0].device == -1 and lobby.player_of_device(24) == null, "a player moves to the keyboard with any key, and has no controller then")
	_check(lobby.players.size() == 2, "and no new player joins")


## A player whose controller disconnects keeps their place. Their card says so, and they are not ready. The next press
## on a free device takes their place, and no new player joins.
func _check_disconnect() -> void:
	var lobby := _intro.lobby
	var second := lobby.players[1]
	_intro.set_ready(second.id, true)
	Input.joy_connection_changed.emit(25, false)
	_check(_intro.is_disconnected(second.id) and _intro.card_of(second.id).disconnected and not second.ready, "when player 2's controller disconnects, they keep their place, and are not ready")
	_check(_message(second.id) == "Controller disconnected", "their card says so")
	_check(_intro._board.join_hint.contains("to play as player 2"), "the Join locally card says that the next press plays as player 2")
	Input.joy_connection_changed.emit(25, true)
	_check(not _intro.is_disconnected(second.id) and second.device == 25, "when it connects again, it is theirs again")
	Input.joy_connection_changed.emit(25, false)
	_free_press(26, JOY_BUTTON_A)
	_check(lobby.players.size() == 2 and second.device == 26 and not _intro.is_disconnected(second.id), "the next press on a free controller takes their place, and no new player joins")
	Input.joy_connection_changed.emit(25, true)
	_check(lobby.player_of_device(25) == null and second.device == 26, "their old controller is free when it connects again")


## The trap that a player on a Steam Deck fell into: player 1 on a controller, with no keyboard, gave their controller
## up from their card, and could not get it back. Now no row on the card frees their controller. Only Change device
## does, after a press on another device.
func _check_the_trap() -> void:
	var lobby := _intro.lobby
	_intro.drop_out(lobby.players[1].id)
	var first := lobby.players[0]
	_intro._focus[first.id] = "change_device"
	_key(KEY_ENTER)
	_free_press(27, JOY_BUTTON_A)
	_check(first.device == 27 and lobby.keyboard_player() == null and lobby.players.size() == 1, "player 1 plays on controller 27, and no one has the keyboard, as on a Steam Deck")
	for place in StartFocus.places(lobby, first.id):
		if StartFocus.is_shared(place) or place == "customize":
			continue
		_intro._focus[first.id] = place
		_press(27, JOY_BUTTON_DPAD_RIGHT)
		_press(27, JOY_BUTTON_DPAD_LEFT)
	_check(first.device == 27 and lobby.players.size() == 1, "left and right on every row of their card keep player 1 on their controller")
	_intro._focus[first.id] = "change_device"
	_press(27, JOY_BUTTON_A)
	_press(27, JOY_BUTTON_A)
	_check(first.device == 27 and not _intro.is_changing_device(first.id), "Change device, cancelled with their own controller, keeps it theirs")
	_free_press(27, JOY_BUTTON_X)
	_check(lobby.players.size() == 1, "a press on their own controller never joins a new player")


## The card's words name a button by its icon for a controller player, and Enter for the keyboard player.
func _check_card_words() -> void:
	var lobby := _intro.lobby
	var first := lobby.players[0]
	var card := _intro.card_of(first.id)
	_check(card._action_words("drop_out", true).contains("{bottom}") and card._action_words("change_device", true).contains("{bottom}"), "a controller player's hints show the icon of the button that chooses")
	_key(KEY_ENTER)
	var typist := lobby.players[-1]
	_intro.refresh()
	var keys_card := _intro.card_of(typist.id)
	_check(keys_card._action_words("drop_out", true).contains("Enter") and not keys_card._action_words("drop_out", true).contains("{"), "the keyboard player's hints name Enter")
	for each: StartCard in [card, keys_card]:
		for place: String in StartCard.ACTIONS:
			_check(_letters_in(each._action_words(place, true)).is_empty(), "the hint of %s names no button by its letters" % place)
	_intro.open_customize(first.id)
	var page: ControlsPage = card._page
	page._pad.show_layout()
	_check(_letters_in(page._pad.help_words()).is_empty() and page._pad.help_words().contains("{bottom}"), "the help of the controller page shows the icons of buttons, not their letters")
	_intro.close_customize(first.id, false)
	_intro.open_customize(typist.id)
	var hint: Label = keys_card._page.get("_switch_hint")
	_check(hint != null and hint.visible and not hint.text.contains("LB") and hint.text.contains("Tab"), "the keyboard player's page says that Tab switches tabs")
	_intro.close_customize(typist.id, false)


## In the match, a key gives the keyboard to the first player who waits for a device. A free controller goes to a
## player who waits, but never to the keyboard player, and it takes the place of a player whose controller
## disconnected.
func _check_the_match() -> void:
	_check(_world.game.players.size() == 3, "three players start the match")
	_check(_player_of(_key_event(KEY_W)) == 0 and Seat.all[0].with_keyboard and Seat.all[0].device == -1, "a key gives the keyboard to player 1, who had no device yet")
	_check(_player_of(_button_event(41, JOY_BUTTON_X)) == 2 and Seat.all[2].device == 41 and not Seat.all[2].with_keyboard, "a free controller goes to player 3, who waits for a device, and not to the keyboard player")
	_check(_player_of(_button_event(42, JOY_BUTTON_X)) == -1 and Seat.all[0].device == -1, "a keyboard player stays on the keyboard: a free controller does not go to them")
	Input.joy_connection_changed.emit(40, false)
	_check(Seat.all[1].disconnected and _world.views[1].menu.is_open, "when player 2's controller disconnects, their menu opens")
	_check(_player_of(_button_event(43, JOY_BUTTON_X)) == 1 and Seat.all[1].device == 43 and not Seat.all[1].disconnected, "a free controller takes the place of the player whose controller disconnected")


## The status in each player's corner, and the help of each player's menu, name no button by its letters.
func _check_match_words() -> void:
	# The views show the game after a step of it, and a frame without a window may have no step. So they show it now.
	_world._draw_views(0.0)
	var keyboard_words: String = _world.views[0].hud._status.words
	_check(keyboard_words.contains("Esc") and keyboard_words.contains("{bottom}"), "the keyboard player's corner names Esc, and the icon of the button that joins on another controller")
	_check(_world.views[2].hud._status.words.contains("{start_button}"), "a controller player's corner shows the icon of Start")
	for i in _world.views.size():
		var view: PlayerView = _world.views[i]
		var seat: Seat = _world.game.seat_of(view.ship)
		_check(_letters_in(view.hud._status.words).is_empty(), "player %d's corner names no button by its letters: %s" % [i + 1, view.hud._status.words])
		if not view.menu.is_open:
			_world._open_menu(view)
		_world._show_menu_items(view)
		var help := view.menu.help_words()
		_check(help.ends_with(PlayerMenu.help_line(seat)), "player %d's menu help ends with how to use the menu on their device" % (i + 1))
		# The keyboard player's help names keys, such as A and D. A key has its letter on it, so that is right.
		if not seat.with_keyboard:
			_check(_letters_in(help).is_empty(), "player %d's menu help names no button by its letters: %s" % [i + 1, _letters_in(help)])
		_check(_letters_in("\n".join(view.menu._texts)).is_empty(), "player %d's menu items name no button by its letters" % (i + 1))


## The player that the match gives an event to, as World._unhandled_input() does.
func _player_of(event: InputEvent) -> int:
	return _world._player_of_event(event)


## The presses on free controllers wait a few frames for their ghosts. This lets them count. See DevicePresses.
func _settle() -> void:
	for i in DevicePresses.GHOST_FRAMES + 1:
		_intro.take_presses()


## A press on its own on a free controller. Some frames pass first, as they would between a player's presses, so that
## the press is not taken for a ghost's copy of an earlier press. See DevicePresses.
func _free_press(device: int, button: JoyButton) -> void:
	_wait()
	_press(device, button)
	_settle()


## Some frames pass with no press, so the presses before them can not make a later press a ghost's copy.
func _wait() -> void:
	for i in DevicePresses.GHOST_FRAMES * 2 + 1:
		_intro.take_presses()


## The first line of a player's card message, or "" when the card shows its rows.
func _message(id: int) -> String:
	var lines := _intro.card_of(id).message()
	return lines[0] if not lines.is_empty() else ""


func _press(device: int, button: JoyButton) -> void:
	_intro._unhandled_input(_button_event(device, button))


func _key(key: Key) -> void:
	_intro._unhandled_input(_key_event(key))


func _click(at: Vector2) -> void:
	var click := _click_event(MOUSE_BUTTON_LEFT)
	click.position = at
	_intro._unhandled_input(click)


## A stick or a trigger moves, as the start screen sees it.
func _motion(device: int, axis: JoyAxis, value: float) -> void:
	_intro._unhandled_input(_axis_event(device, axis, value))


## Sets a controller's left stick, as the controller would, so that the cursors read it.
func _stick(device: int, at: Vector2) -> void:
	for axis: Array in [[JOY_AXIS_LEFT_X, at.x], [JOY_AXIS_LEFT_Y, at.y]]:
		Input.parse_input_event(_axis_event(device, axis[0], axis[1]))
	Input.flush_buffered_events()


static func _key_event(key: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = true
	return event


static func _click_event(button: MouseButton) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	return event


static func _button_event(device: int, button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = true
	return event


static func _axis_event(device: int, axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	return event
