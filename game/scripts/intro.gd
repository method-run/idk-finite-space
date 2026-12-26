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
## online finds the games that the player's Steam friends host. Left and right pick one, and A joins it. A again
## leaves. The host's Start starts every machine. See LobbyLink, which links the lobbies of every machine.
##
## A build without Steam, such as a build from GitHub, plays by address: Host online hosts on this computer's address,
## and shows it. On Join online, A opens the address for typing. Every key then types into it, but up, down, and Tab,
## which stop the typing and move. Enter or A joins the host at that address, and Esc or B stops the typing.
##
## A host by address can list its game on this network: left and right on Host online turn it on and off. It is off
## until a player turns it on. In every build, Join online lists the games that hosts on this network announce, once a
## player reaches it. Left and right pick one, and A joins it. Without Steam, the typed address comes after them. See
## NetworkGames.
##
## A host by address asks the router to open the game's port, so that friends on the internet can join, and the card
## says how that went. The game asks the router on a thread of its own, so the screen goes on. See PortOpener.

## How long a note shows, and how long a press of Quit or Drop out waits for the second press, in seconds.
const NOTE_TIME := 3.0
const QUIT_TIME := 3.0
## How often Join online asks Steam again for the friends' games, and how often the online cards show the link again,
## in seconds.
const FIND_AGAIN := 2.0
const SHOW_LINK_AGAIN := 0.25
## How long a join by address waits for the host to answer, in seconds. A wrong address gets no answer at all.
const ANSWER_TIME := 10.0
## The most characters of an address that the button of Join online shows.
const ADDRESS_SHOWN := 24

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
## True when this build has Steam. Without Steam, Host online and Join online go by address, and the online cards say
## nothing of Steam. A test sets it.
var steam_in_build := SteamApp.in_build()
## Starts Steam, and returns it, or null when Steam does not start. A test gives a fake Steam.
var start_steam: Callable = func() -> Object: return SteamApp.steam()
## The port that a host by address listens on: port=N on the command line, or EnetConnection.PORT. A test gives its
## own.
var host_port := Online.port()
## The router that a host by address asks to open the port. Null asks the real router, by UPnP. A test gives a fake
## one, so that no test asks a real router. With upnp=off on the command line, Host online asks no router.
var router: PortOpener.Gateway
var asks_router := not "upnp=off" in Online.command_line()
## The STUN servers that a host by address asks for its address on the internet, when its player chooses Check from
## the internet. A test gives a server of its own. See StunCheck.
var stun_servers: Array = StunCheck.SERVERS
## The STUN check of this machine's host by address, or null while its player did not choose it.
var _stun: StunCheck
## The port openers of hosts that stopped before the router answered. Each one closes the port once the router answers,
## so the screen does not wait for the router.
var _closing_ports: Array[PortOpener] = []
## Without Steam: the host's address that Join online joins, and the player who types it, or 0 while no one types.
var address := AddressField.new()
var _typist := 0
## When this machine started to join by address, by the clock of _now(), and the address, for the card.
var _joined_at := -INF
var _join_address := ""
## Finds the games on this network, and announces this machine's game when it hosts by address. A test gives its own,
## on ports of its own. See NetworkGames.
var find_network_games: Callable = func() -> NetworkGames.Finder: return NetworkGames.Finder.new()
var announce_game: Callable = func(port: int) -> NetworkGames.Announcer: return NetworkGames.Announcer.new(port)
## The time in milliseconds, for the games on this network. A test gives its own clock.
var finder_clock: Callable = func() -> float: return Time.get_ticks_usec() / 1000.0
## True when a host by address lists its game on this network. It is off until a player turns it on, and lasts while
## the game runs.
var lists_game := false
## Listens for the games on this network from when a player first reaches Join online, until this machine hosts or
## joins.
var _finder: NetworkGames.Finder
## Steam, once a player hosted or looked for friends' games. Null until then, and while Steam does not start.
var _steam: Object
## The games that the player's Steam friends host. See SteamFriends.
var friend_games: Array[Dictionary] = []
## The pick of Join online, in join_picks().
var _pick := 0
## In a Steam build: true after a player pressed A on Join online with no game to pick. The typed address then comes
## after the games, for a host whose Steam did not start.
var _looked := false
## True while Steam's own keyboard floats over the game. See _show_steam_keyboard().
var _steam_keyboard := false
## True after a player looked for friends' games: Join online then asks Steam again now and then.
var _finding := false
var _found_at := -INF
var _link_shown_at := -INF
## The game that this machine joins, for the Join online card: a friend's game, or the game at an address.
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


## When the game quits while this machine hosts, the game asks the router to close the port. That waits for the
## router's answer, as at the end of a game from the command line. When the match starts, link is already null here,
## and the link keeps the port open through the match.
func _exit_tree() -> void:
	_stop_finding()
	_hide_steam_keyboard()
	_stop_stun()
	if lobby != null and lobby.changed.is_connected(_on_lobby_changed):
		lobby.changed.disconnect(_on_lobby_changed)
	if link != null and link.port_opener != null:
		_closing_ports.append(link.port_opener)
		link.port_opener = null
	for opener in _closing_ports:
		opener.close()
	_closing_ports.clear()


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
	_close_ports()
	if _finding and link == null and now - _found_at >= FIND_AGAIN:
		_find_games()
	_find_network_games()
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
	if _typist != 0 and event is InputEventKey and type_key(event):
		get_viewport().set_input_as_handled()
		refresh()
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
## keyboard, moves down, and Start chooses, as A does. B, Backspace, and Esc do nothing here, but B stops the typing of
## an address.
func handle(id: int, event: InputEvent) -> void:
	if lobby.find(id) == null:
		return
	if id == _typist and event.is_action_pressed("menu_back"):
		stop_typing()
		Sounds.play("click")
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
			used = _press_host() if direction == 0 else _turn_list(not lists_game)
		"join":
			used = _press_join(id, direction)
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
## that hosted or joined says why. A join by address that no host answers in ANSWER_TIME ends.
func _poll_link() -> void:
	if link == null:
		return
	link.poll()
	if not link.is_host and link.connection is EnetConnection and link.state == LobbyLink.State.LINKING \
			and _now() - _joined_at >= ANSWER_TIME:
		_leave_online()
		_fail("join", "No game answered at %s." % _join_address)
		return
	if link.state == LobbyLink.State.ENDED:
		_fail(_error_place if _error_place != "" else ("host" if link.is_host else "join"), link.error_text)
		if LobbyLink.current == link:
			LobbyLink.current = null
		link = null
		_stop_stun()
	elif link.state == LobbyLink.State.STARTED and not link.is_host:
		_open_world()
	elif _now() - _link_shown_at >= SHOW_LINK_AGAIN:
		# Who joined, and whose connection is slow.
		_link_shown_at = _now()
		_dirty = true


## Host online: hosts over Steam, or on this network when Steam does not start or the build has no Steam. While
## hosting, stops. Returns true when it did something.
func _press_host() -> bool:
	if link != null:
		if not link.is_host:
			_fail("host", "Leave the game that you joined first.")
			return false
		_leave_online()
		return true
	_fail("", "")
	var steam := _start_steam() if steam_in_build else null
	link = LobbyLink.host_steam(lobby, steam) if steam != null else LobbyLink.host(lobby, host_port)
	if link == null:
		_fail("host", "Can not host: another program may use port %d." % host_port)
	elif steam == null and asks_router:
		# Friends on the internet join at the router's address, so the router must let them through. Over Steam, Steam's
		# relays need no open port.
		link.port_opener = PortOpener.new(host_port, router)
		link.port_opener.start()
	if link != null and steam == null and lists_game:
		link.announcer = announce_game.call(host_port)
	_error_place = "host"
	_dirty = true
	return link != null


## True when Host online shows whether it lists the game on this network: in a build without Steam, until this machine
## joins a game, and in a Steam build, while it hosts by address.
func _shows_list() -> bool:
	if link != null:
		return link.is_host and not link.connection is SteamConnection
	return not steam_in_build


## Turns the list of the game on this network on or off. While this machine hosts by address, it starts or stops
## announcing at once. Returns true when it changed.
func _turn_list(on: bool) -> bool:
	if not _shows_list() or on == lists_game:
		return false
	lists_game = on
	if link != null:
		if on:
			link.announcer = announce_game.call(host_port)
		else:
			link.stop_announcing()
	_dirty = true
	return true


## Join online: A joins the game picked, and while joined, leaves. Left and right pick a game. With no game to pick,
## A looks for friends' games over Steam. Without Steam, the last pick is the host's address: A types it, and joins
## it, see _press_address(). Returns true when it did something.
func _press_join(id: int, direction: int) -> bool:
	var picks := join_picks()
	if direction != 0:
		if link != null or is_typing() or picks.size() < 2:
			return false
		_pick = posmod(_pick + direction, picks.size())
		_dirty = true
		return true
	if link != null:
		if link.is_host and link.connection is SteamConnection:
			return _invite()
		if link.is_host:
			return _check_internet()
		if link.is_host:
			_fail("join", "Stop hosting first.")
			return false
		_leave_online()
		return true
	_fail("", "")
	var picked: Dictionary = picks[_pick] if _pick < picks.size() else {}
	match picked.get("kind", ""):
		"network":
			return _join_network(picked)
		"address":
			return _press_address(id)
	if picked.is_empty():
		# The typed address comes now, after any games that Steam finds.
		_looked = true
		_repick("")
		if _start_steam() == null:
			_fail("join", SteamApp.error if SteamApp.error != "" else "Steam did not start.")
			return false
		_finding = true
		_find_games()
		return true
	link = LobbyLink.join_steam(lobby, picked["lobby"], _steam)
	_joining = "%s's game" % picked["name"]
	_error_place = "join"
	_dirty = true
	return link != null


## Join online without Steam: the first press opens the address for typing, and the next joins the host there. Every
## player on this machine types into the same address.
func _press_address(id: int) -> bool:
	if _typist == 0:
		_typist = id
		_show_steam_keyboard(id)
		_dirty = true
		return true
	if not address.is_complete():
		var why := "Type the host's address first."
		if address.address() != "":
			why = "The port after the colon must be a number from 1 to 65535."
		_fail("join", why)
		return false
	stop_typing()
	link = LobbyLink.join(lobby, address.address(), address.port())
	if link == null:
		_fail("join", "Can not join \"%s\"." % address.text)
		return false
	_joining = "the game at %s" % address.text
	_joined_at = _now()
	_join_address = address.text
	_error_place = "join"
	return true


## Joins a game on this network, which a host announced. See NetworkGames.
func _join_network(game: Dictionary) -> bool:
	stop_typing()
	var where: String = "%s:%d" % [game["address"], game["port"]] if game["port"] != EnetConnection.PORT else game["address"]
	link = LobbyLink.join(lobby, game["address"], game["port"])
	if link == null:
		_fail("join", "Can not join the game at %s." % where)
		return false
	_joining = "the game at %s" % where
	_joined_at = _now()
	_join_address = where
	_error_place = "join"
	_dirty = true
	return true


## What Join online can pick, in order: the games on this network, the games of Steam friends after a player looked for
## them, and without Steam, the typed address. Each pick has a "kind": "network", "steam", or "address".
func join_picks() -> Array[Dictionary]:
	var picks: Array[Dictionary] = []
	if _finder != null:
		for game in _finder.games:
			var pick := game.duplicate()
			pick["kind"] = "network"
			picks.append(pick)
	if _finding:
		for game in friend_games:
			var pick := game.duplicate()
			pick["kind"] = "steam"
			picks.append(pick)
	if not steam_in_build or _looked:
		picks.append({"kind": "address"})
	return picks


## A name of a pick that stays the same while the list changes.
static func _pick_key(pick: Dictionary) -> String:
	match pick.get("kind", ""):
		"network":
			return "network:%d" % pick["id"]
		"steam":
			return "steam:%d" % pick["lobby"]
	return pick.get("kind", "")


## The key of the pick now, before the list changes. See _repick().
func _picked_key() -> String:
	var picks := join_picks()
	return _pick_key(picks[_pick]) if _pick < picks.size() else ""


## Keeps the pick on the same game when the list changed. An empty address that no one types gives way to the first
## game, so a game that comes is picked.
func _repick(key: String) -> void:
	var picks := join_picks()
	_pick = 0
	if key == "address" and address.text == "" and not is_typing():
		return
	for i in picks.size():
		if _pick_key(picks[i]) == key:
			_pick = i
	_dirty = true


## Starts to listen for the games on this network once a player reaches Join online, and stops when this machine hosts
## or joins. Each frame takes what the hosts announced.
func _find_network_games() -> void:
	if link != null:
		_stop_finding()
		return
	if _finder == null:
		if not _focus.values().has("join"):
			return
		_finder = find_network_games.call()
		_dirty = true
	var key := _picked_key()
	if _finder.poll(finder_clock.call()):
		_repick(key)


func _stop_finding() -> void:
	if _finder != null:
		_finder.close()
		_finder = null
		_pick = 0
		_dirty = true


## While a player types an address, every key types into it, but up, down, and Tab: they stop the typing, and then
## the keyboard's player moves as always. On a keyboard that no player has, they do nothing more, so they join no
## player. Enter joins, Esc stops the typing, Backspace deletes, and Ctrl+V or Cmd+V pastes. Returns true when the key
## does nothing more.
func type_key(event: InputEventKey) -> bool:
	if not event.pressed:
		return false
	var key := event.keycode if event.keycode != KEY_NONE else event.physical_keycode
	match key:
		KEY_UP, KEY_DOWN, KEY_TAB:
			stop_typing()
			return keyboard_player() == null
		KEY_ENTER, KEY_KP_ENTER:
			if not event.echo and _press_join(_typist, 0):
				Sounds.play("click")
		KEY_ESCAPE:
			stop_typing()
			Sounds.play("click")
		KEY_BACKSPACE:
			address.delete()
		KEY_V when event.is_command_or_control_pressed():
			address.add(DisplayServer.clipboard_get())
		_:
			if event.unicode > 0:
				address.add(char(event.unicode))
	_dirty = true
	return true


## True while a player on this machine types an address.
func is_typing() -> bool:
	return _typist != 0


## While hosting over Steam: opens Steam's list of friends to invite to the lobby.
func _invite() -> bool:
	var lobby_id := link.steam_lobby()
	if lobby_id == 0:
		_fail("join", "Steam is still making the lobby.")
		return false
	_steam.activateGameOverlayInviteDialog(lobby_id)
	return true


## Joins the Steam lobby with that number: a friend's lobby that the player accepted an invite to, from Steam. Leaves
## the game that this machine joined first. Does nothing while this machine hosts, or in a build without Steam.
func join_steam_lobby(lobby_id: int) -> void:
	if not steam_in_build:
		return
	if link != null and link.is_host:
		_fail("join", "A friend invited you. Stop hosting to join them.")
		return
	if link != null:
		_leave_online()
	if _start_steam() == null:
		_fail("join", SteamApp.error if SteamApp.error != "" else "Steam did not start.")
		return
	stop_typing()
	_fail("", "")
	link = LobbyLink.join_steam(lobby, lobby_id, _steam)
	_joining = "your friend's game"
	_error_place = "join"
	_dirty = true


func _on_join_requested(lobby_id: int, _friend_id: int) -> void:
	join_steam_lobby(lobby_id)


func stop_typing() -> void:
	_typist = 0
	_hide_steam_keyboard()
	_dirty = true


## In a Steam build, a player with a controller types on Steam's own keyboard. It floats over the game, beside Join
## online, and types as a keyboard does. Steam shows it only on a Steam Deck, or in Big Picture.
func _show_steam_keyboard(id: int) -> void:
	var player := lobby.find(id)
	if not steam_in_build or player == null or player.device == LobbyPlayer.KEYBOARD or _start_steam() == null \
			or not _steam.has_method("showFloatingGamepadTextInput"):
		return
	var card: Rect2 = _board.get_global_transform_with_canvas() * _board.layout.get("join", Rect2())
	# 0 is Steam's mode for one line of text.
	_steam_keyboard = _steam.showFloatingGamepadTextInput(0, int(card.position.x), int(card.position.y), int(card.size.x),
			int(card.size.y))


func _hide_steam_keyboard() -> void:
	if _steam_keyboard and _steam != null:
		_steam.dismissFloatingGamepadTextInput()
	_steam_keyboard = false


## What Host online says about friends on the internet, while this machine hosts by address: what the router did with
## the port, and the address that a STUN server saw. Friends on this network can join in every case. The lines are
## short, so that they fit the card. See PortOpener and StunCheck.
func _router_lines() -> Array[String]:
	var opener := link.port_opener
	if opener == null and _stun == null:
		return []
	if opener != null:
		opener.poll()
	if _stun != null:
		_stun.poll()
	if opener != null and opener.state == PortOpener.State.ASKING:
		return ["Checking the router…"]
	if _stun != null and _stun.state == StunCheck.State.ASKING:
		return ["Checking the internet…"]
	var port_number := opener.port if opener != null else host_port
	var port := "" if port_number == EnetConnection.PORT else ":%d" % port_number
	var seen := _stun.address if _stun != null else ""
	# Without an open port, friends on the internet can join only when the player opens it in the router's settings.
	var forward := "For the internet, forward UDP port %d to this computer." % port_number
	var then := ["Forward UDP port %d to this computer. Then friends join at:" % port_number, seen + port]
	if opener == null:
		return then if seen != "" else []
	match opener.state:
		PortOpener.State.FAILED:
			return ["The router kept the port shut."] + (then if seen != "" else [forward])
		PortOpener.State.NO_ROUTER:
			return ["Could not check the router."] + (then if seen != "" else [forward])
	# The router's address is private, or the internet sees another one: an internet provider or another router shares
	# it, and no one on the internet can reach this computer by it.
	if opener.is_shared() or (seen != "" and opener.external != "" and seen != opener.external):
		return ["Friends on the internet can not join: a provider or a second router shares this address.",
				"Play over Steam instead." if steam_in_build else "Another friend can host instead."]
	var where := opener.external if opener.external != "" else seen
	if where == "":
		return ["The router opened the port, but did not give its address."]
	return ["Friends on the internet join at:", where + port]


## Stops hosting, or leaves the game that this machine joined. The players of other machines go. The link asks the
## router to close the port. When the router has not answered yet, the screen does not wait: see _close_ports().
func _leave_online() -> void:
	if link.port_opener != null and not link.port_opener.poll():
		_closing_ports.append(link.port_opener)
		link.port_opener = null
	_stop_stun()
	link.close()
	link = null
	_dirty = true


## While hosting by address: asks a STUN server which address this computer has on the internet. Only the player's
## choice sends it, since the server sees the address. Host online shows the answer. See _router_lines().
func _check_internet() -> bool:
	if _stun != null and _stun.state == StunCheck.State.ASKING:
		return false
	_stop_stun()
	_stun = StunCheck.new(stun_servers)
	_stun.start()
	_dirty = true
	return true


func _stop_stun() -> void:
	if _stun != null:
		_stun.close()
		_stun = null


## Closes the port of each host that stopped before the router answered, once the router answers.
func _close_ports() -> void:
	for opener in _closing_ports.duplicate():
		if opener.poll():
			opener.close()
			_closing_ports.erase(opener)


## Steam, started once. A press tries again while it does not start, so a player can start Steam and press again.
func _start_steam() -> Object:
	if _steam == null:
		_steam = start_steam.call()
		if _steam != null and _steam.has_signal("join_requested") and not _steam.is_connected("join_requested", _on_join_requested):
			_steam.connect("join_requested", _on_join_requested)
	return _steam


## Asks Steam for the friends' games, and keeps the pick on the same game when it is still there.
func _find_games() -> void:
	_found_at = _now()
	var key := _picked_key()
	friend_games = SteamFriends.games(_steam)
	_repick(key)


func _fail(place: String, why: String) -> void:
	_error_place = place
	_online_error = why
	_dirty = true


## What the online cards show: see StartBoard.online. Without Steam, the button of Join online shows the address, and
## a mark at its end while a player types.
func online_view() -> Dictionary:
	var view := {"host_button": "Host", "host_lines": ["Friends join over Steam."], "join_button": "Find friends' games",
			"join_lines": ["Join a game that a Steam friend hosts."], "join_pick": "", "host_pick": ""}
	if _shows_list():
		view["host_pick"] = "Listed on this network" if lists_game else "Not listed on this network"
	var shown := _address_shown()
	if not steam_in_build:
		view["host_lines"] = ["Friends join at this computer's address."]
		view["join_button"] = shown if shown != "" else "Type an address"
		view["join_lines"] = ["Join a friend's game by its address."]
	if link != null and link.is_host:
		view["host_button"] = "Stop hosting"
		var players := "Players: %d of %d" % [lobby.players.size(), Screens.MOST_PLAYERS]
		if link.connection is SteamConnection:
			view["host_lines"] = ["Hosting on Steam" if link.steam_lobby() != 0 else "Making a Steam lobby…",
					"Friends join from Join online", players]
		else:
			# The router's answer comes last: it changes while the host waits, and the lines above it stay put.
			view["host_lines"] = ["Friends on this network join at:", ", ".join(Online.local_addresses()), players]
			view["host_lines"].append_array(_router_lines())
			if steam_in_build:
				# SteamApp says why Steam did not start, such as that it is not running, on its first line.
				var why := SteamApp.error.get_slice("\n", 0) if SteamApp.error != "" else "Steam did not start."
				view["host_lines"].push_front(why)
		if link.connection is SteamConnection:
			view["join_button"] = "Invite friends"
			view["join_lines"] = ["Steam shows your friends, to invite them." if link.steam_lobby() != 0 else "Making a Steam lobby…"]
		else:
			# The player chooses to ask a STUN server: it sees this computer's address.
			view["join_button"] = "Check again" if _stun != null and _stun.state != StunCheck.State.ASKING else "Check from the internet"
			view["join_lines"] = ["Checking…"] if _stun != null and _stun.state == StunCheck.State.ASKING \
					else ["Sends this computer's address to Cloudflare or Google, to learn the address that friends on the internet join at."]
	elif link != null:
		view["join_button"] = "Leave"
		var whose := _joining if _joining != "" else "the game"
		view["join_lines"] = ["Joining %s…" % whose if link.state == LobbyLink.State.LINKING else "In %s. The host starts the match." % whose]
		view["host_lines"] = ["This machine joined a game."]
	elif is_typing():
		view["join_button"] = shown + "_"
		view["join_lines"] = ["Type the address that the host's card shows.", "Enter joins. Esc stops."]
	elif not _view_pick(view) and _looked:
		# A Steam build, with no game to pick: the typed address.
		view["join_button"] = shown if shown != "" else "Type an address"
		view["join_lines"] = ["No Steam friend hosts a game now." if _finding else "", "Or join a game by its address."]
		view["join_lines"] = view["join_lines"].filter(func(line: String) -> bool: return line != "")
	if _online_error != "" and _error_place != "":
		view[_error_place + "_lines"] = [_online_error]
	return view


## The typed address, for the button of Join online. A long address shows its end, so that it fits.
func _address_shown() -> String:
	return address.text if address.text.length() <= ADDRESS_SHOWN else "…" + address.text.right(ADDRESS_SHOWN - 1)


## Shows the pick of Join online, when it is a game. Returns true when it showed one.
func _view_pick(view: Dictionary) -> bool:
	var picks := join_picks()
	var games := picks.filter(func(pick: Dictionary) -> bool: return pick["kind"] != "address")
	if _pick >= picks.size() or games.is_empty():
		return false
	var picked: Dictionary = picks[_pick]
	var count := "Game %d of %d." % [_pick + 1, games.size()] if games.size() > 1 else "1 game."
	match picked["kind"]:
		"network":
			view["join_pick"] = "Game at %s" % picked["address"]
			view["join_button"] = "Join"
			view["join_lines"] = ["%s On this network, %d of %d players." % [count, picked["players"], Screens.MOST_PLAYERS]]
			if picked["build"] != Build.id():
				view["join_lines"].append("Another build: the host must have this build.")
		"steam":
			view["join_pick"] = "%s's game" % picked["name"]
			view["join_button"] = "Join"
			view["join_lines"] = [count]
		_:
			# The typed address, after the games.
			var shown := _address_shown()
			view["join_button"] = shown if shown != "" else "Type an address"
			view["join_lines"] = ["Join a friend's game by its address.", "Left and right pick a game."]
	return true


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
	# The typing of an address stops when its player leaves Join online, or drops out, or when this machine links.
	if is_typing() and (link != null or lobby.find(_typist) == null or _focus.get(_typist, "") != "join"):
		_typist = 0
		_hide_steam_keyboard()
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
	]
	if SteamApp.in_build():
		# A Steam build plays over Steam with GodotSteam, under the MIT licence. The builds from GitHub have no Steam.
		lines.append_array(["This game uses GodotSteam, available under the following license:", "",
				FileAccess.get_file_as_string("res://addons/godotsteam/license.md"),
				"GodotSteam brings the Steamworks SDK's library, under Valve's Steamworks SDK license.", ""])
	lines.append_array(["This game uses Godot Engine, available under the following license:", "",
			Engine.get_license_text(), "", "Godot Engine includes these libraries, under these licenses:", ""])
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
