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
## Devices: each player plays on one device, the keyboard and mouse or one controller. At first, player 1 has no
## device, and their first press decides it. After that, a press on a device that no player has joins a new player: any
## button, any key, a click, a stick pushed far, or a trigger pulled far. A press goes first to a player who waits for a
## device: see next_seat(). The press that joins does nothing else. See DevicePresses for what counts as a press, and
## for the ghost devices of Steam Input.
##
## Change device: a player chooses it on their card, and then the next press on a free device becomes theirs. Their old
## device is free then. Until that press comes, nothing changes. Any press on their own device cancels.
##
## A player whose controller disconnects keeps their place, and is not ready. Their card says so. The next press on a
## free device takes their place, so it does not join a new player.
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
##
## Online: Host online hosts over Steam, or on this network when Steam does not start. A again stops hosting. Join
## online finds the games on this network and the games that the player's Steam friends host, and last it offers a
## typed address. Left and right pick one, and A joins it. A again leaves. The host's Start starts every machine. See
## LobbyLink, which links the lobbies of every machine, and NetworkGames.

## How long a note shows, and how long a press of Quit or Drop out waits for the second press, in seconds.
const NOTE_TIME := 3.0
const QUIT_TIME := 3.0
## How often Join online asks Steam again for the friends' games, and how often the online cards show the link again,
## in seconds.
const FIND_AGAIN := 2.0
const SHOW_LINK_AGAIN := 0.25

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
## The online link, while this machine hosts or joins. See LobbyLink.
var link: LobbyLink
## False in a test: the screen then only notes that the world would open.
var opens_world := true
var opened_world := false
## Starts Steam, and returns it, or null when Steam does not start. A test gives a fake Steam.
var start_steam: Callable = func() -> Object: return SteamApp.steam()
## Steam, once a player hosted or looked for friends' games. Null until then, and while Steam does not start.
var _steam: Object
## The games that the player's Steam friends host. See SteamFriends.
var friend_games: Array[Dictionary] = []
## Makes the finder of the games on this network, and a host's announcer. A test gives its own, on this computer alone.
## See NetworkGames.
var find_network_games: Callable = func() -> NetworkGames.Finder: return NetworkGames.Finder.new()
var announce_game: Callable = func(port: int) -> NetworkGames.Announcer: return NetworkGames.Announcer.new(port)
## False in a test: a host on this network then asks no router to open its port.
var opens_ports := true
var _finder: NetworkGames.Finder
## The time for the finder, in milliseconds. A test sets its own clock.
var finder_clock: Callable = func() -> float: return Time.get_ticks_usec() / 1000.0
## What Join online lists: the games on this network, the Steam friends' games, and last, a typed address. Each is
## {"kind": "network", "address", "port", "players", "build", "id"}, {"kind": "steam", "lobby", "name"}, or
## {"kind": "address"}. The one that A joins is _pick.
var join_games: Array[Dictionary] = [{"kind": "address"}]
var _pick := 0
## The address that the player with the keyboard types on Join online, such as "192.168.1.20" or "192.168.1.20:41970".
var typed_address := ""
## True after a player pressed Join online: it then listens for games on this network, and asks Steam again now and
## then.
var _finding := false
var _found_at := -INF
var _link_shown_at := -INF
## The game that this machine joins, for the card: "Friend 8's game" or "the game at 192.168.1.20".
var _joining := ""
## Why the last try to host or join failed, and on which online card: "host" or "join".
var _online_error := ""
var _error_place := ""
## The presses on devices that no player has, and the ghosts of Steam Input. See DevicePresses.
var _presses := DevicePresses.new()
## The players who wait in Change device, by id, in the order that they started to wait.
var _changing: Array[int] = []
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
	Input.joy_connection_changed.connect(_on_controller_connection)
	refresh()
	if Online.invited_lobby() != 0:
		# Steam started the game to join a friend's lobby.
		join_steam_lobby.call_deferred(Online.invited_lobby())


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
	if _steam != null and (link == null or not link.connection is SteamConnection):
		# Steam says here when the player accepts an invite. A Steam link runs these itself.
		_steam.run_callbacks()
	_poll_link()
	if _finding and link == null and (now - _found_at >= FIND_AGAIN or _finder.poll(finder_clock.call())):
		_find_games()
	take_presses()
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
	if _type_address(player, event):
		refresh()
		return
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


## The player on this machine that an input belongs to: the player who has its device. The keyboard and the mouse are
## one device. A press on a device that no player has goes to a player who waits for one, or joins a new player: see
## _free_press(). A press on the device of a player who waits in Change device cancels it. Returns null when the input
## is no one's, or when it only joined or cancelled.
func _player_of_event(event: InputEvent) -> LobbyPlayer:
	var device := DevicePresses.device_of(event)
	var press := _presses.press_of(event)
	var owner := lobby.player_of_device(device)
	if owner == null:
		if press != "":
			get_viewport().set_input_as_handled()
			if device == LobbyPlayer.KEYBOARD:
				# The keyboard has no ghosts, so a key counts at once.
				_free_press(device)
			elif device >= 0:
				_presses.hold(device, press)
		return null
	if press != "" and device >= 0:
		_presses.note(device, press)
	if press != "" and owner.id in _changing:
		get_viewport().set_input_as_handled()
		cancel_change_device(owner.id)
		return null
	if event is InputEventJoypadMotion:
		# A stick or a trigger counts only for a player who is choosing a new button.
		return owner if _cards.has(owner.id) and _cards[owner.id].is_picking() else null
	return owner if event.is_pressed() else null


## The player on this machine who has the keyboard, or null.
func keyboard_player() -> LobbyPlayer:
	return lobby.keyboard_player()


## The player on this machine who has a device, a controller or LobbyPlayer.KEYBOARD, or null.
func player_of_device(device: int) -> LobbyPlayer:
	return lobby.player_of_device(device)


## Once a frame: each press on a free controller that waited for its ghosts, and is no ghost's, counts. See
## DevicePresses.
func take_presses() -> void:
	for device in _presses.step():
		if lobby.player_of_device(device) == null:
			_free_press(device)


## A press on a device that no player has. It goes to next_seat(), or else it joins a new player. The press does
## nothing else. A stick that is still pushed does not move the player's cursor: it waits for the stick to come back.
func _free_press(device: int) -> void:
	var player := next_seat()
	if player == null:
		var joined := lobby.join_here(device)
		if joined == null:
			return
		_focus[joined.id] = StartFocus.first(lobby, joined.id)
		player = joined
	else:
		_changing.erase(player.id)
		lobby.set_choice(player.id, "device", device)
	Sounds.play("join")
	_keep_cursors()
	var cursor := cursor_of(player.id)
	if cursor != null:
		cursor.wait_for_centre()
	refresh()


## The player who gets the next press on a free device, or null when that press joins a new player. First a player with
## no device yet, such as player 1 at first. Then the first player who waits in Change device. Then a player whose
## controller disconnected.
func next_seat() -> LobbyPlayer:
	for player in lobby.local_players():
		if player.device == -1:
			return player
	for id in _changing:
		var waiting := lobby.find(id)
		if waiting != null:
			return waiting
	for player in lobby.local_players():
		if is_disconnected(player.id):
			return player
	return null


## True when a player's controller disconnected, so their place waits for a press on a free device.
func is_disconnected(id: int) -> bool:
	var player := lobby.find(id)
	var seat := lobby.seat_of(id)
	return player != null and player.device >= 0 and seat != null and seat.disconnected


## Change device: the player waits for a press on a free device, as they wait for a new button in Customize. Nothing
## changes until it comes. Their cursor waits too.
func start_change_device(id: int) -> void:
	if not id in _changing:
		_changing.append(id)
	var cursor := cursor_of(id)
	if cursor != null:
		cursor.wait_for_centre()
	refresh()


## Stops a player's wait for a new device. They keep their device. Any press on their own device cancels the wait: the
## new device is another device, so a press on this one can only mean no. And a player who does not know their
## controller's buttons can still cancel.
func cancel_change_device(id: int) -> void:
	if id in _changing:
		_changing.erase(id)
		Sounds.play("click")
		refresh()


## True while a player waits in Change device.
func is_changing_device(id: int) -> bool:
	return id in _changing


## A controller connects or disconnects. A player whose controller disconnects is not ready, since they can not play.
## Their card says so: see StartCard.
func _on_controller_connection(device: int, connected: bool) -> void:
	if lobby == null:
		return
	var player := lobby.player_of_device(device)
	if player != null:
		# The seat hears this signal too, but maybe later. The card shows the seat's state now.
		var seat := lobby.seat_of(player.id)
		if seat != null:
			seat.disconnected = not connected
		if not connected and player.ready:
			lobby.set_ready(player.id, false)
	refresh()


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
		"snake":
			# Classic or Snake: left, right, and A each change it to the other.
			used = lobby.set_shared(id, "snake", not lobby.snake)
			if used and lobby.snake:
				_note("snake", "Snake plays in the top-down levels")
			elif used:
				_notes.erase("snake")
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
		"change_device":
			used = direction == 0
			if used:
				start_change_device(id)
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
		"host":
			used = direction == 0 and _press_host()
		"join":
			used = _press_join(direction)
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
				var host_starts := link != null and not link.is_host
				_note("start", "The host starts the match" if host_starts else "Start waits until every player is ready")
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


## Drop out takes two presses within a few seconds, as Quit does, so that one press by mistake does not drop a player
## out.
func _press_drop_out(id: int) -> void:
	if _now() < _drop_until.get(id, -1.0):
		drop_out(id)
		return
	_drop_until[id] = _now() + QUIT_TIME
	_note(_drop_note_place(id), "Press again to drop out")
	Sounds.play("click")


## Takes a player out of the game. Their card goes, and the other cards fill the room. Their device is free to join
## again.
func drop_out(id: int) -> void:
	if not lobby.can_drop_out(id) or not lobby.remove_player(id):
		return
	_focus.erase(id)
	_drop_until.erase(id)
	_changing.erase(id)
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
## Online, the host's link starts every machine.
func begin() -> void:
	if link != null:
		link.start(_random)
	else:
		lobby.start_match(_random)
	_open_world()


## The world plays the match. An online world takes the link's connection: see World._start_online().
func _open_world() -> void:
	Sounds.play("begin")
	link = null
	opened_world = true
	if opens_world:
		get_tree().change_scene_to_file("res://world.tscn")


## True when Start works: every player is ready. Online, only the host starts.
func can_start() -> bool:
	return lobby.all_ready() and (link == null or (link.is_host and link.state == LobbyLink.State.IN_LOBBY))


## Each frame: the link reads and sends. When the host starts, a joiner starts too. When the link ends, the card
## that hosted or joined says why.
func _poll_link() -> void:
	if link == null:
		return
	link.poll()
	if link.state == LobbyLink.State.ENDED:
		_fail(_error_place if _error_place != "" else ("host" if link.is_host else "join"), link.error_text)
		if LobbyLink.current == link:
			LobbyLink.current = null
		link = null
	elif link.state == LobbyLink.State.STARTED and not link.is_host:
		_open_world()
	elif _now() - _link_shown_at >= SHOW_LINK_AGAIN:
		# Who joined, and whose connection is slow.
		_link_shown_at = _now()
		_dirty = true


## Host online: hosts over Steam, or on this network when Steam does not start. While hosting, stops. Returns true
## when it did something.
func _press_host() -> bool:
	if link != null:
		if not link.is_host:
			_fail("host", "Leave the game that you joined first.")
			return false
		_leave_online()
		return true
	_fail("", "")
	var steam := _start_steam()
	link = LobbyLink.host_steam(lobby, steam) if steam != null else LobbyLink.host(lobby)
	if link == null:
		_fail("host", "Can not host: another program may use port %d." % EnetConnection.PORT)
	elif steam == null:
		# On this network: Join online on the other machines finds the game, and players on the internet join at the
		# router's address once it opens the port.
		link.announcer = announce_game.call(EnetConnection.PORT)
		if opens_ports:
			link.port_opener = PortOpener.new(EnetConnection.PORT)
			link.port_opener.start()
	_error_place = "host"
	_dirty = true
	return link != null


## Join online: A looks for games, then joins the one picked, and while joined, leaves. Left and right pick a game.
## Returns true when it did something.
func _press_join(direction: int) -> bool:
	if direction != 0:
		if link != null or not _finding or join_games.size() < 2:
			return false
		_pick = posmod(_pick + direction, join_games.size())
		_dirty = true
		return true
	if link != null:
		if link.is_host and link.connection is SteamConnection:
			return _invite()
		if link.is_host:
			_fail("join", "Stop hosting first.")
			return false
		_leave_online()
		return true
	_fail("", "")
	if not _finding:
		_finding = true
		_finder = find_network_games.call()
		# Steam starts only now, so offline play never starts it. Without Steam, the other games still show.
		_start_steam()
		# A new list starts at its first game, and asks Steam at once.
		join_games.clear()
		_found_at = -INF
		_find_games()
		return true
	var game: Dictionary = join_games[_pick]
	match game["kind"]:
		"network":
			link = LobbyLink.join(lobby, game["address"], game["port"])
			_joining = "the game at %s" % game["address"]
		"steam":
			link = LobbyLink.join_steam(lobby, game["lobby"], _steam)
			_joining = "%s's game" % game["name"]
		_:
			var address := NetworkGames.parse_address(typed_address)
			if address.is_empty():
				_fail("join", "Type the host's address, such as 192.168.1.20." if typed_address == ""
						else "%s is not an address. Type one such as 192.168.1.20." % typed_address)
				return false
			link = LobbyLink.join(lobby, address[0], address[1])
			_joining = "the game at %s" % typed_address
	if link == null:
		_fail("join", "Could not join %s." % _joining)
		return false
	_stop_finding()
	_error_place = "join"
	_dirty = true
	return true


## While hosting over Steam: opens Steam's list of friends to invite to the lobby.
func _invite() -> bool:
	var lobby_id := link.steam_lobby()
	if lobby_id == 0:
		_fail("join", "Steam is still making the lobby.")
		return false
	_steam.activateGameOverlayInviteDialog(lobby_id)
	return true


## Joins the Steam lobby with that number: a friend's lobby that the player accepted an invite to, from Steam. Leaves
## the game that this machine joined first. Does nothing while this machine hosts.
func join_steam_lobby(lobby_id: int) -> void:
	if link != null and link.is_host:
		_fail("join", "A friend invited you. Stop hosting to join them.")
		return
	if link != null:
		_leave_online()
	if _start_steam() == null:
		_fail("join", SteamApp.error if SteamApp.error != "" else "Steam did not start.")
		return
	_stop_finding()
	_fail("", "")
	link = LobbyLink.join_steam(lobby, lobby_id, _steam)
	_joining = "your friend's game"
	_error_place = "join"
	_dirty = true


func _on_join_requested(lobby_id: int, _friend_id: int) -> void:
	join_steam_lobby(lobby_id)


## The player with the keyboard types the address on Join online: digits, dots, and a colon before a port. Backspace
## takes the last character away, and Ctrl+V or Command+V pastes. Returns true when the key typed.
func _type_address(player: LobbyPlayer, event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or player != keyboard_player() or link != null or not _finding:
		return false
	if _focus.get(player.id, "") != "join" or join_games[_pick]["kind"] != "address":
		return false
	var typed := typed_address
	if key.keycode == KEY_BACKSPACE:
		if typed == "":
			# Backspace goes back, as always.
			return false
		typed = typed.left(-1)
	elif key.keycode == KEY_V and (key.ctrl_pressed or key.meta_pressed):
		typed += DisplayServer.clipboard_get().strip_edges()
	elif key.unicode > 0 and char(key.unicode) in "0123456789.:":
		typed += char(key.unicode)
	else:
		return false
	var kept := ""
	for each in typed:
		if each in "0123456789.:":
			kept += each
	typed_address = kept.left(21)
	_fail("", "")
	return true


func _stop_finding() -> void:
	_finding = false
	if _finder != null:
		_finder.close()
		_finder = null


## Stops hosting, or leaves the game that this machine joined. The players of other machines go.
func _leave_online() -> void:
	link.close()
	link = null
	_dirty = true


## Steam, started once. A press tries again while it does not start, so a player can start Steam and press again.
func _start_steam() -> Object:
	if _steam == null:
		_steam = start_steam.call()
		if _steam != null and _steam.has_signal("join_requested") and not _steam.is_connected("join_requested", _on_join_requested):
			_steam.connect("join_requested", _on_join_requested)
	return _steam


## Lists the games on this network and the Steam friends' games, and keeps the pick on the same game when it is still
## there. Asks Steam again only every FIND_AGAIN seconds.
func _find_games() -> void:
	var picked := _game_key(join_games[_pick]) if _pick < join_games.size() else ""
	if picked == "address" and typed_address == "":
		# Nothing is typed yet, so a game that shows takes the pick.
		picked = ""
	if _now() - _found_at >= FIND_AGAIN:
		_found_at = _now()
		friend_games.clear()
		if _steam != null:
			friend_games = SteamFriends.games(_steam)
	join_games.clear()
	if _finder != null:
		for game in _finder.games:
			var each := game.duplicate()
			each["kind"] = "network"
			join_games.append(each)
	for game in friend_games:
		var each := game.duplicate()
		each["kind"] = "steam"
		join_games.append(each)
	join_games.append({"kind": "address"})
	_pick = 0
	for i in join_games.size():
		if _game_key(join_games[i]) == picked:
			_pick = i
	_dirty = true


static func _game_key(game: Dictionary) -> String:
	match game["kind"]:
		"network":
			return "network %d" % game["id"]
		"steam":
			return "steam %d" % game["lobby"]
	return "address"


func _fail(place: String, why: String) -> void:
	_error_place = place
	_online_error = why
	_dirty = true


## What the online cards show: see StartBoard.online.
func online_view() -> Dictionary:
	var on_steam := SteamApp.in_build() or _steam != null
	var view := {"host_button": "Host", "host_lines": ["Friends join over Steam." if on_steam else "Players on this network, or at your address, join."],
			"join_button": "Find games", "join_lines": ["Join a game on this network%s, or type an address." % (", or a Steam friend's" if on_steam else "")],
			"join_pick": ""}
	if link != null and link.is_host:
		view["host_button"] = "Stop hosting"
		var players := "Players: %d of %d" % [lobby.players.size(), Screens.MOST_PLAYERS]
		if link.connection is SteamConnection:
			view["host_lines"] = ["Hosting on Steam" if link.steam_lobby() != 0 else "Making a Steam lobby…",
					"Friends join from Join online", players]
		else:
			# SteamApp says why Steam did not start, such as that it is not running, on its first line.
			var why := SteamApp.error.get_slice("\n", 0) if SteamApp.error != "" else "Steam did not start."
			if not on_steam:
				why = "Join online finds this game on this network."
			var lines: Array[String] = [why, "Or join at: " + ", ".join(Online.local_addresses()), _internet_line(), players]
			view["host_lines"] = lines.filter(func(line: String) -> bool: return line != "")
		if link.connection is SteamConnection:
			view["join_button"] = "Invite friends"
			view["join_lines"] = ["Steam shows your friends, to invite them." if link.steam_lobby() != 0 else "Making a Steam lobby…"]
		else:
			view["join_lines"] = ["This machine hosts."]
	elif link != null:
		view["join_button"] = "Leave"
		var whose := _joining if _joining != "" else "the game"
		view["join_lines"] = ["Joining %s…" % whose if link.state == LobbyLink.State.LINKING else "In %s. The host starts the match." % whose]
		view["host_lines"] = ["This machine joined a game."]
	elif _finding:
		_view_pick(view, on_steam)
	if _online_error != "" and _error_place != "":
		view[_error_place + "_lines"] = [_online_error]
	return view


## Join online's pick, while it lists the games.
func _view_pick(view: Dictionary, on_steam: bool) -> void:
	var game: Dictionary = join_games[_pick]
	var count := "Game %d of %d. " % [_pick + 1, join_games.size() - 1] if join_games.size() > 1 else ""
	view["join_button"] = "Join"
	match game["kind"]:
		"network":
			view["join_pick"] = "Game at %s" % game["address"]
			var other := "" if game["build"] == Build.id() else " Another build: it can not join."
			view["join_lines"] = ["%sOn this network, %d of %d players.%s" % [count, game["players"], Screens.MOST_PLAYERS, other]]
		"steam":
			view["join_pick"] = "%s's game" % game["name"]
			view["join_lines"] = ["%sA Steam friend's game." % count]
		_:
			view["join_pick"] = "Address: %s_" % typed_address
			var none := "No game on this network%s now. " % (" or of a Steam friend" if on_steam and _steam != null else "")
			view["join_lines"] = [("" if join_games.size() > 1 else none) + "Type the host's address on the keyboard."]
			if on_steam and _steam == null and SteamApp.error != "":
				view["join_lines"].append(SteamApp.error.get_slice("\n", 0))


## On a host on this network: where players on the internet join, once the router answers.
func _internet_line() -> String:
	var opener := link.port_opener if link != null else null
	if opener == null:
		return ""
	opener.poll()
	match opener.state:
		PortOpener.State.OPEN:
			return "On the internet: %s" % opener.external if opener.external != "" else "The router opened the port."
		PortOpener.State.FAILED:
			return "For the internet, forward UDP port %d here." % EnetConnection.PORT
	return "Asking the router to open the port…"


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
			# A stick push can join a player. The stick moves their cursor only after it comes back to the middle.
			cursor.wait_for_centre()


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
## While a player customizes, their cursor stays on their card. While they choose a new button or wait for a new
## device, it waits.
func steer_cursors(delta: float) -> void:
	for player in lobby.local_players():
		var cursor := cursor_of(player.id)
		var card := card_of(player.id)
		if cursor == null or card == null:
			continue
		cursor.colour = card.colour()
		cursor.area = card.get_global_rect() if card.customizing and not _credits.visible else Rect2()
		if card.is_picking() or player.id in _changing:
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
	_changing = _changing.filter(func(id: int) -> bool: return lobby.find(id) != null)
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
			card.waiting = player.id in _changing
			card.disconnected = is_disconnected(player.id)
			card.slow = link != null and link.slow(player.id)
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
	var seat := next_seat()
	var taker := lobby.number_of(seat.id) if seat != null else 0
	_board.join_hint = join_hint(lobby.players.size(), _free_controllers().size(), keyboard_player() == null, taker)
	_board.online = online_view()
	_board.queue_redraw()


## The controllers that are connected, that no player on this machine has, and that are no ghosts of Steam Input.
func _free_controllers() -> Array[int]:
	var out: Array[int] = []
	for device in Input.get_connected_joypads():
		if player_of_device(device) == null and not _presses.ghosts.has(device):
			out.append(device)
	return out


## What the Join locally card says: what a press on a free device does, and on which devices. taker is the number of the
## player who gets the next press, or 0 when it joins a new player. Any button works, so the words name no button.
static func join_hint(players: int, free_controllers: int, keyboard_free: bool, taker: int) -> String:
	if players >= Screens.MOST_PLAYERS and taker == 0:
		return "4 players: the game is full."
	var goal := "to play as player %d" % taker if taker > 0 else "to join"
	if free_controllers == 0 and not keyboard_free:
		return "Connect a controller %s." % goal
	if free_controllers == 0:
		return "Press any key %s, or connect a controller." % goal
	if keyboard_free:
		return "Press any button on a controller, or any key, %s." % goal
	return "Press any button on a controller %s." % goal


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
