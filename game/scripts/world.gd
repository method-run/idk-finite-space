class_name World
extends Node3D
## The test range as the players see it: the dust, the grid of the noodle, and the black hole's picture.
## It runs the game, which is in Game, and shows it. Each player has their own view, on their own part of the screen,
## with their HUD and their menu. See PlayerView and Screens. World also sends each input to its player.

## The number of dust specks. Each player draws 9 copies of them in a noodle, so they cost a lot on a small
## computer. 1500 specks still show the motion well at full speed.
const DUST_COUNT := 1500
## How big a bot's ship is, compared with the player's ship.
## The grid takes its colours from the shader: a rainbow at rest, and the blue and red shift in flight.
const GRID_COLOUR := Color.WHITE
## Each wall is drawn twice, once by each copy of the noodle that it touches.
const GRID_STRENGTH := 0.18
## The distance between the rings of the grid, along the noodle.
const GRID_RING_SPACING := 25.0
## The length of one piece of a grid line along the noodle. Short pieces bend smoothly.
const GRID_PIECE := 10.0
## How many lines run along each wall of the noodle.
const GRID_LINES_PER_WALL := 4
## The size of the minimap when it is small.
const MINIMAP_SIZE := Vector2(300.0, 210.0)
## How far a stick must move to give the first player that controller.
const STICK_TO_TAKE := 0.5

## The game that World shows.
var game := Game.new()
## Each player's view, in player order.
var views: Array[PlayerView] = []
## 2 players are side by side when this is true, and stacked when it is false. Any player can change it in their menu.
var side_by_side: bool:
	get:
		return Seat.side_by_side
	set(value):
		Seat.side_by_side = value

var _minimap: Minimap
## In a top-down level, the one view that every player shares. Null in the other levels. See TopDownView.
var _top_down: TopDownView
var _minimap_panel := ColorRect.new()
## Everything that every view draws copies of, with how it is drawn: [source, draw distance, copy reach].
var _drawn: Array = []
var _screens := Control.new()
var _grid_material: ShaderMaterial
## The black hole at the centre, in a level that has one.
var _black_hole: BlackHole
## In the black hole level, each ship's image that lingers at the black sphere after it goes through, by ship.
var _fall_images := {}
## Online: this machine, with its own game, its connection, and its player. Null in a game on one machine.
var machine: Machine
## The words that ask for an online game: the command line, unless a test gives others. See Online.
var online_words := Online.command_line()
## Online: true once the host has welcomed this machine, and the world is set up.
var _online_ready := false
## At the start of each level, the game stands still until the frames are steady. See GettingReady. Null when the
## level does not wait.
var _getting_ready: GettingReady
var _ready_screen: CanvasLayer
var _ready_label: Label
## Whether a level waits to get ready. Null: it waits when the game runs as itself, and not when a test or a tool runs
## it, since they count their frames from the start.
static var waits_to_get_ready: Variant = null
## Online: the place of each player's ship in the machine's game, while the views draw it at now.
var _true_places: Array[Transform3D] = []
var _true_mirrors: Array[bool] = []
## Online: whether the game was paused at the last frame, to stop the engines' sound once.
var _was_paused := false
## True once the screen shows who won the match.
var _winner_shown := false
## Online: the start screen's link to the other machines. When it started the match, the world plays it online. A
## test sets it. Otherwise the world takes LobbyLink.current.
var lobby_link: LobbyLink
## Online: true when the start screen's lobby started this match, not the command line.
var _from_lobby := false
## Online: true once the screen says why the game ended.
var _end_shown := false
## Online: what the next level's world takes over from this one: the connection, and whether it hosts. The world sets
## it just before it loads the next level, and the next world takes it. See _carry_to_next_level().
static var _carried := {}
## Online: true while this world loads the next level. It keeps the connection open for the next world.
var _carrying := false
## Loads the next level. A test sets its own, because its scene tree has no current scene to load again.
var load_again := func() -> void: get_tree().reload_current_scene()
## Online, on the host: the place of each drone in the game, while the views draw it at now.
var _true_drone_places: Array[Transform3D] = []
## Online, on the host: asks the router to open the port. See PortOpener.
var _port_opener: PortOpener
## Online, on the host: where other players can join, until one does.
var _host_note := Label.new()

## Online: what the screen says while this machine joins, or why it can not.
var _online_note := Label.new()
## Offline: the time that the game stepped since the views last showed it, in seconds. See _show_steps().
var _unshown_time := 0.0


func _exit_tree() -> void:
	Sounds.stop_engines()
	if _port_opener != null:
		_port_opener.close()
	if machine != null and not _carrying:
		machine.leave()
		machine.connection.close()
		# The lobby's link ends with its match. The start screen links again to play again online.
		if _from_lobby:
			lobby_link.end_match()


func _ready() -> void:
	Controls.register()
	if lobby_link == null:
		lobby_link = LobbyLink.current
	if Online.wanted(online_words) or _lobby_started() or not _carried.is_empty():
		_start_online()
		return
	add_child(game)
	_hear(game)
	game.set_up_level()
	_set_up()


## Starts an online game from the command line: hosts, or joins a host. See Online. A joiner sets up its world when
## the host welcomes it.
func _start_online() -> void:
	Seat.ensure_first()
	_online_note.position = Vector2(40.0, 40.0)
	_online_note.add_theme_font_size_override("font_size", 28)
	add_child(_online_note)
	var refusal := online_refusal()
	if refusal != "":
		_online_note.text = refusal
		return
	var words := online_words
	# The next level keeps the connection of the level before. See _carry_to_next_level(). A match that the start
	# screen's lobby started online takes the lobby's connection. See LobbyLink.
	var carried := _carried
	_carried = {}
	var from_lobby := _lobby_started()
	_from_lobby = from_lobby
	var hosting: bool
	var link: Connection
	if not carried.is_empty():
		hosting = carried["hosting"]
		link = carried["connection"]
	elif from_lobby:
		hosting = lobby_link.is_host
		link = lobby_link.connection
	else:
		hosting = Online.hosting(words)
		link = Online.link(words)
	if link == null:
		_online_note.text = Online.failure_text(words)
		return
	# The machine makes its own game.
	game.free()
	game = null
	# A machine with more than one player shows split screen. Each player takes the next device that is pressed: a
	# controller, or the keyboard and mouse. See _player_of_event().
	# From the lobby, Seat.all has this machine's players, in order. See Lobby.start_match().
	var count := Seat.all.size() if from_lobby else Online.players(words)
	while Seat.all.size() < count:
		Seat.join(-1)
	var pilot: Array[Pilot] = []
	for seat in Seat.all.slice(0, count):
		pilot.append(PlayerPilot.new(seat))
	if hosting:
		machine = Machine.host(self, link, pilot, _now_msec(), carried.get("thrust_delay", Online.thrust_delay(words)), _hear)
		machine.took_over(carried.get("host", {}))
		_show_host_addresses(words, carried.get("port_opener"))
	else:
		machine = Machine.join(self, link, pilot, _hear)
		if not carried.is_empty():
			_online_note.text = "Joining the next level ..."
		elif from_lobby:
			_online_note.text = "Joining the host's game, with build %s ..." % machine.build
		else:
			_online_note.text = "Joining %s on port %d, with build %s ..." % [Online.address(words), Online.port(words), machine.build]
		machine.next_level_asked.connect(_follow_next_level)
	# The player sees their hit at once, on their own screen. The target's health follows from the host's game.
	machine.hit_claimed.connect(_on_hit_claimed)


## Online, on the host: shows the addresses that other players join, on the same network and over the internet. It asks
## the router to open the port, unless the words say not to.
## The next level's world takes the port opener of the level before, so that the port stays open.
func _show_host_addresses(words: PackedStringArray, carried_opener: PortOpener = null) -> void:
	_host_note.add_theme_font_size_override("font_size", 16)
	_host_note.add_theme_color_override("font_outline_color", Color.BLACK)
	_host_note.add_theme_constant_override("outline_size", 4)
	_host_note.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 24)
	_host_note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_host_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var layer := CanvasLayer.new()
	layer.layer = 5
	layer.add_child(_host_note)
	add_child(layer)
	if carried_opener != null:
		_port_opener = carried_opener
	elif Online.upnp_wanted(words):
		_port_opener = PortOpener.new(Online.port(words))
		_port_opener.start()
	_update_host_note()


## Online, on the host: the addresses to join, while no other machine has joined.
func _update_host_note() -> void:
	if machine == null or not machine.is_host():
		return
	if machine.joiners_count() > 0:
		_host_note.visible = false
		return
	_host_note.visible = true
	var lines: Array[String] = []
	var steam := machine.connection as SteamConnection
	if steam != null:
		# Over Steam, friends join through Steam. No address or port matters.
		match steam.state:
			SteamConnection.State.STARTING:
				lines.append("Making a Steam lobby ...")
			SteamConnection.State.LINKED:
				# With Steam's test app, the friends list's Join game would start Steam's test game, not this one.
				if SteamApp.APP_ID == SteamApp.TEST_APP_ID:
					lines.append("Hosting on Steam. Friends join with join=steam:%d" % steam.lobby)
				else:
					lines.append("Hosting on Steam. Friends join from the Steam friends list: Join game.")
					lines.append("Or they run the game with join=steam:%d" % steam.lobby)
			_:
				lines.append("Steam could not make a lobby.")
		lines.append("Build %s. Every player needs the same build." % machine.build)
		_host_note.text = "\n".join(lines)
		return
	var port := Online.port(online_words)
	var addresses := Online.local_addresses()
	var on_port := "" if port == EnetConnection.PORT else " port=%d" % port
	if not addresses.is_empty():
		lines.append("On this network: join=%s%s" % [addresses[0], on_port])
	if _port_opener != null:
		_port_opener.poll()
		lines.append(_port_opener.text())
	lines.append("Build %s. Every player needs the same build." % machine.build)
	_host_note.text = "\n".join(lines)


## True when the start screen's lobby started this match online. See LobbyLink.
func _lobby_started() -> bool:
	return lobby_link != null and lobby_link.state == LobbyLink.State.STARTED


## Why a level can not be played online, or "" when it can: the level in play, or another level, by its place in
## Levels.ALL. A top-down level is local only: its players share one screen. A command-line host starts in
## Levels.current, so the world checks it here, and not only the start screen. The menu's Level skips such a level
## online: see step_level().
static func online_refusal(level := Levels.current) -> String:
	return "This level is local only" if Levels.ALL[level].get("top_down", false) else ""


## What the screen says when the online game ends, by Machine.Ended.
const END_TEXT := {
	Machine.Ended.LOST: "Lost the connection.",
	Machine.Ended.TOO_SLOW: "The connection stayed too slow. The host dropped this game.",
	Machine.Ended.REFUSED: "The connection is too slow to join.",
	Machine.Ended.HOST_LEFT: "The host left the game.",
	Machine.Ended.WRONG_BUILD: "",
}


## Online: the game ended. The screen says why, and the game ends after WINNER_TIME.
func _show_end() -> void:
	# A joiner hears that the host left just after the host's match is over. The winner stays on the screen.
	if _end_shown or _winner_shown or not END_TEXT.has(machine.ended):
		return
	_end_shown = true
	Sounds.stop_engines()
	var label := Label.new()
	label.text = END_TEXT[machine.ended]
	if machine.ended == Machine.Ended.WRONG_BUILD:
		label.text = "The host runs build %s.\nThis game runs build %s.\nTo play together, both need the same build." \
				% [machine.host_build, machine.build]
	if is_instance_valid(_online_note):
		_online_note.visible = false
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 48)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 12)
	var layer := CanvasLayer.new()
	layer.layer = 10
	layer.add_child(label)
	add_child(layer)
	get_tree().create_timer(WINNER_TIME).timeout.connect(end_match)


func _on_hit_claimed(shooter: int, target: int) -> void:
	if target >= game.players.size() or shooter >= game.players.size():
		return
	for view in views:
		if view.ship == game.players[shooter]:
			view.hud.note_hit(game.players[target])


static func _now_msec() -> float:
	return Time.get_ticks_usec() / 1000.0


## Online, each frame: the machine moves its game on to now, and the views draw every ship where the machine draws
## it at now. The ships go back to their places in the game before the game steps again.
## Offline, the views show the game's last step: see _show_steps().
func _process(delta: float) -> void:
	if machine == null:
		_watch_getting_ready()
		_show_steps()
		return
	_put_ships_back()
	# The machine steps its game while the game's own pause is off. It shows the pause to the views only.
	if game != null:
		game.paused = false
	# The host's lobby link sends the start again for a moment, for a joiner that lost it.
	if _from_lobby:
		lobby_link.poll()
	machine.tick(_now_msec())
	_update_host_note()
	if machine.ended != Machine.Ended.NONE:
		_show_end()
		return
	if not machine.is_playing():
		return
	if not _online_ready:
		_online_ready = true
		_online_note.queue_free()
		_set_up()
	_watch_getting_ready()
	_draw_ships_at_now()
	var open: Array[bool] = []
	for view in views:
		open.append(view.menu.is_open)
	machine.set_menus(open)
	for view in views:
		view.hud.show_slow(machine.is_slow(game.players.find(view.ship)))
	var was_paused := _was_paused
	game.paused = machine.is_paused()
	_was_paused = game.paused
	if game.paused and not was_paused:
		Sounds.stop_engines()
	if not game.paused:
		Sounds.update_engines(game.ships, views, delta)
	_show_views(delta)


func _draw_ships_at_now() -> void:
	_true_places.clear()
	_true_mirrors.clear()
	for i in game.players.size():
		var ship := game.players[i]
		_true_places.append(ship.transform)
		_true_mirrors.append(ship.mirrored)
		if i < machine.now.states.size():
			ship.transform = machine.now.drawn(i)
			# The view's mirror flips as the ship passes through the wormhole at now, not when the host's game, a few
			# steps behind, passes it.
			ship.mirrored = machine.now.states[i].mirrored
	# The host's game runs behind now. A joiner's game runs at now, so its drones are at now already.
	_true_drone_places.clear()
	if machine.is_host():
		for drone in game.drones():
			_true_drone_places.append(drone.transform)
			if drone.alive:
				drone.transform = drone.ahead(machine.behind * Machine.STEP_MSEC / 1000.0)
	game.ribbons.redraw()


func _put_ships_back() -> void:
	for i in mini(_true_places.size(), game.players.size() if game != null else 0):
		game.players[i].transform = _true_places[i]
		game.players[i].mirrored = _true_mirrors[i]
	_true_places.clear()
	_true_mirrors.clear()
	if game != null:
		var drones := game.drones()
		for i in mini(_true_drone_places.size(), drones.size()):
			drones[i].transform = _true_drone_places[i]
	_true_drone_places.clear()


## The pilot that reads the controls of a view's player. Online, the player's ship flies with the commands that
## the machine knows, so the pilot is the machine's.
func _view_pilot(view: PlayerView) -> PlayerPilot:
	if machine != null:
		return machine.pilot_of(view.ship) as PlayerPilot
	return view.ship.pilot as PlayerPilot


## Listens to what happens in the game, to show it and play its sounds.
func _hear(heard: Game) -> void:
	game = heard
	game.ship_made.connect(_on_ship_made)
	game.body_added.connect(_on_body_added)
	game.mover_added.connect(func(picture: Node3D) -> void: _draw(picture))
	game.interior_baked.connect(_on_interior_baked)
	game.player_removed.connect(_on_player_removed)
	game.player_replaced.connect(func(old: Ship, _ship: Ship) -> void: _forget_ship(old))
	game.bot_removed.connect(_on_bot_removed)
	game.fired.connect(func(ship: Ship) -> void: Sounds.play_at("laser", ship.position, ship.velocity, views, ship))
	game.body_hit.connect(_on_body_hit)
	game.body_destroyed.connect(_on_body_destroyed)
	game.match_over.connect(_on_match_over)
	game.drone_burst.connect(func(drone: Drone) -> void:
		Sounds.play_at("drone_explosion", drone.position, drone.motion, views, drone))
	game.passing_wormhole.connect(func(ship: Ship) -> void: _fall_images[ship].start(ship))


## Builds what the players see, once the game has its level and its first ships.
func _set_up() -> void:
	RenderingServer.global_shader_parameter_set("noodle_size", Space.size)
	RenderingServer.global_shader_parameter_set("noodle_draw_from", Space.DRAW_FROM)
	RenderingServer.global_shader_parameter_set("noodle_draw_to", Space.DRAW_TO)
	RenderingServer.global_shader_parameter_set("noodle_grid_draw_from", Space.GRID_DRAW_FROM)
	RenderingServer.global_shader_parameter_set("noodle_grid_draw_to", Space.GRID_DRAW_TO)
	RenderingServer.global_shader_parameter_set("noodle_light_speed", Space.LIGHT_SPEED)
	RenderingServer.set_default_clear_color(Color.BLACK)
	_add_screens()
	if Levels.is_top_down():
		if Strip.active():
			_top_down = StripView.new(game.ribbons.drawing)
		elif GravityWell.active():
			_top_down = WellView.new(game)
		else:
			_top_down = TopDownView.new(game.ribbons.drawing)
		_screens.add_child(_top_down)
	if machine != null:
		# Online, every machine draws the bolts at now, not the bolts of its own game. See Machine.
		add_child(machine.now_bolts)
		# The ribbons are drawn after the ships move to now, so that a ribbon runs on to its ship as the players see it.
		game.ribbons.drawn_by_caller = true
		_draw(machine.now_bolts.drawing)
		# The game's own bolts are in the tree too. The views would draw them where they lie in the game, which on the
		# host is behind now: a second bolt beside each bolt at now. The world still draws their shards.
		game.bolts.drawing.visible = false
	else:
		_draw(game.bolts.drawing)
		# Offline too, the world draws the ribbons once a frame, with the views: see _show_steps().
		game.ribbons.drawn_by_caller = true
	# Shards fade within 25 m, so their copies reach only the nearest noodles: 9 copies, not 25.
	_draw(game.bolts.shard_drawing, 0.0, 1)
	_draw(game.ribbons.drawing)
	# The cubes of cube tails are small, so their copies reach only the nearest noodles, as for the dust: 9 copies, not 25.
	_draw(game.ribbons.cube_tails.drawing, 0.0, 1)
	if game.hue_walls.is_inside_tree():
		_draw(game.hue_walls.drawing)
	if game.structures.drawing.get_child_count() > 0:
		# Only the nearest neighbour noodles, as for the dust: more copies of a big field cost too much.
		_draw(game.structures.drawing, 0.0, 1)
	if game.portals != null:
		_draw(game.portals, 0.0, 1)
	_add_light()
	_start_getting_ready()
	# A top-down level has its own floor, with specks far below the plane, and a disc draws its own wall and hole. See
	# TopDownView and WellView.
	if _top_down == null:
		_add_dust()
	if Levels.is_noodle():
		_add_grid()
	elif Space.ball_radius > 0.0 and _top_down == null:
		_add_ball_wall()
	elif game.interior == null and _top_down == null:
		_add_markers()

	# The benchmark can leave the hole's picture out, to compare. See Benchmark. Gravity stays.
	# For play tests, flat-hole draws a black sphere with a faint rim and no bent light, so that bent bolts are easy to see.
	var args := OS.get_cmdline_user_args()
	var hole_in_3d := Levels.has_black_hole() and _top_down == null
	if hole_in_3d and "flat-hole" in args:
		_add_flat_hole()
	elif hole_in_3d and not "no-hole" in args:
		_black_hole = BlackHole.new()
		_black_hole.ships = game.ships
		add_child(_black_hole)

	Seat.ensure_first()
	if machine != null:
		for i in machine.ships.size():
			_add_view(i, machine.ships[i])
	else:
		for seat in Seat.all:
			add_player(seat)
		game.add_bots_and_drones()
	Input.joy_connection_changed.connect(_on_controller_connection)

	if Levels.is_noodle():
		_minimap = Minimap.new(Space.size)
		_minimap_panel.add_child(_minimap)
		_minimap.show_walls(game.hue_walls.walls)
	elif game.interior != null:
		_minimap = Minimap.new(Vector3.ZERO)
		_minimap_panel.add_child(_minimap)
		if game.interior.cave_faces.size() > 0:
			_minimap.show_cave(game.interior)
	_minimap_panel.visible = _minimap != null
	_arrange_screens()


## Adds the player of seat, with their own ship and their own part of the screen. A test can give another pilot.
## Returns the new ship, or null when there are already Screens.MOST_PLAYERS players.
func add_player(seat: Seat, pilot: Pilot = null) -> Ship:
	if game.players.size() >= Screens.MOST_PLAYERS:
		return null
	if pilot == null:
		pilot = TwinStickPilot.new(seat) if Levels.is_top_down() else PlayerPilot.new(seat)
	if pilot is TwinStickPilot and _top_down != null:
		pilot.mouse_way = _top_down.way_to_mouse
	var ship := game.add_player(seat, pilot)
	_add_view(game.players.size() - 1, ship)
	_arrange_screens()
	return ship


## Takes a player out of the game: player 2, 3, or 4. The players after them move up a number,
## so each view is made again for its new number.
func drop_out(number: int) -> void:
	if number <= 0 or number >= game.players.size():
		return
	var ship := game.players[number]
	var seat := (ship.pilot as PlayerPilot).seat if ship.pilot is PlayerPilot else null
	Seat.all.erase(seat)
	game.remove_player(ship)


## Player 1 ends the match for everyone, and the game goes back to the start screen. The players stay joined.
func end_match() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if machine != null and not _from_lobby:
		# The start screen would start the same online game again, from the command line. Online play ends the game.
		get_tree().quit()
		return
	get_tree().change_scene_to_file("res://intro.tscn")


func _add_view(number: int, ship: Ship) -> PlayerView:
	var view := PlayerView.new(number, ship)
	view.add_child(view.images)
	view.menu.chosen.connect(_on_menu_chosen.bind(view))
	view.menu.layout_changed.connect(_show_menu_items.bind(view))
	views.append(view)
	if _black_hole != null:
		view.see_black_hole(_black_hole.effects_for_view())
	if game.interior != null:
		view.see_mouths(game.interior.mouths)
	_screens.add_child(view)
	if _top_down != null:
		view.share_screen()
		return view
	for drawn in _drawn:
		view.draw(drawn[0], drawn[1], drawn[2])
	return view


## Makes every view again, for the players as they are numbered now. Each player keeps their view.
func _rebuild_views() -> void:
	var curves := {}
	var tracking := {}
	for view in views:
		curves[view.ship] = view.curve_target
		tracking[view.ship] = view.tracking
		_screens.remove_child(view)
		view.queue_free()
	views.clear()
	for i in game.players.size():
		var ship := game.players[i]
		var view := _add_view(i, ship)
		view.curve_target = curves.get(ship, 1.0)
		view.curve = view.curve_target
		view.use_tracking(tracking.get(ship, false))
	_arrange_screens()


## The player whose controller is device, or -1.
func player_of_device(device: int) -> int:
	for i in views.size():
		var pilot := _view_pilot(views[i])
		if pilot != null and pilot.device == device:
			return i
	return -1


## The player who has the keyboard and mouse: the one whose seat has them, any player. When no player has them,
## player 1, so that Esc still opens a menu.
func keyboard_player() -> int:
	for i in views.size():
		var pilot := _view_pilot(views[i])
		if pilot != null and pilot.with_keyboard:
			return i
	return 0


## The player that an input comes from: the owner of the controller, or the keyboard player for the keyboard and mouse.
## Each player plays on one device. A controller that has no player yet goes to the first player who waits for a
## device: see _waits_for_device(). A keyboard player never takes a controller. Offline, A on another controller makes
## it a new player. Returns -1 when the input belongs to no player.
func _player_of_event(event: InputEvent) -> int:
	if not (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		_take_keyboard(event)
		return keyboard_player()
	var found := player_of_device(event.device)
	if found >= 0:
		return found
	var pressed: bool = event is InputEventJoypadButton and event.pressed
	var pushed: bool = event is InputEventJoypadMotion and absf(event.axis_value) > STICK_TO_TAKE
	for i in views.size():
		var pilot := _view_pilot(views[i])
		if pilot != null and _waits_for_device(pilot) and (pressed or pushed):
			pilot.device = event.device
			return i
	# Online, no player joins during play yet.
	if pressed and event.button_index == JOY_BUTTON_A and game.players.size() < Screens.MOST_PLAYERS and machine == null:
		var seat := Seat.join(event.device)
		if seat != null:
			add_player(seat)
			Sounds.play("join")
			get_viewport().set_input_as_handled()  # the A that joins does not also do something in the game
		return -1
	return -1


## True when a player waits for a device: they have none yet, as player 1 of a game that starts without the start
## screen, or their controller disconnected. A keyboard player does not wait.
func _waits_for_device(pilot: PlayerPilot) -> bool:
	return not pilot.with_keyboard and (pilot.device < 0 or pilot.seat.disconnected)


## A key or a click, when no player has the keyboard: the first player who waits for a device takes the keyboard and
## mouse. So they play on the first device that they press, as on the start screen.
func _take_keyboard(event: InputEvent) -> void:
	if not DevicePresses.is_key_press(event):
		return
	var waiting: PlayerPilot = null
	for view in views:
		var pilot := _view_pilot(view)
		if pilot != null and pilot.with_keyboard:
			return
		if waiting == null and pilot != null and _waits_for_device(pilot):
			waiting = pilot
	if waiting != null:
		waiting.seat.use_device(LobbyPlayer.KEYBOARD)


## The interior's rock is baked after the level opens, so it is drawn, and put on the map, then.
func _on_interior_baked() -> void:
	_draw(game.structures.drawing, 0.0, 1)
	if _minimap != null and not _minimap.has_cave():
		_minimap.show_cave(game.interior)


## Puts each player's view and the minimap in their places on the screen.
func _arrange_screens() -> void:
	var whole := get_viewport().get_visible_rect().size
	var rects := Screens.rects(views.size(), side_by_side, whole)
	for i in views.size():
		views[i].place(rects[i])
		views[i].hud.set_corner(Screens.health_corner(views.size(), side_by_side, i))
	for view in views:
		view.hear_in_3d(views.size() == 1 and _top_down == null)
	if _top_down != null:
		_top_down.place(Rect2(Vector2.ZERO, whole))
		_top_down.hear_in_3d(views.size() == 1)
	var place := Screens.minimap_rect(views.size(), side_by_side, whole, MINIMAP_SIZE)
	_minimap_panel.position = place.position
	_minimap_panel.size = place.size
	if _minimap != null:
		_minimap.place(place)
	# The minimap is over the views, so each menu keeps clear of the part of its view that the minimap covers.
	for i in views.size():
		var covered := place.intersection(rects[i]) if _minimap_panel.visible else Rect2()
		views[i].menu.keep_clear = Rect2(covered.position - rects[i].position, covered.size) if covered.has_area() else Rect2()


## The layer that holds every player's view, and the layer above it for the minimap.
func _add_screens() -> void:
	var screens_layer := CanvasLayer.new()
	add_child(screens_layer)
	_screens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screens_layer.add_child(_screens)
	var map_layer := CanvasLayer.new()
	map_layer.layer = 2
	add_child(map_layer)
	_minimap_panel.color = Color(0.0, 0.0, 0.0, 0.45)
	_minimap_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_layer.add_child(_minimap_panel)
	get_viewport().size_changed.connect(_arrange_screens)


## Starts to draw copies of source in every player's view, now and for players who join later.
## A copy further than draw_distance from the player is not drawn; 0 draws every copy.
## copy_reach is how many copies of the noodle to draw on each side; -1 draws the usual number.
func _draw(source: Node3D, draw_distance := 0.0, copy_reach := -1) -> void:
	if _top_down != null:
		_top_down.draw(source)
		return
	_drawn.append([source, draw_distance, copy_reach])
	for view in views:
		view.draw(source, draw_distance, copy_reach)


func _unhandled_input(event: InputEvent) -> void:
	if views.is_empty():
		return
	var number := _player_of_event(event)
	if number < 0:
		return
	var view := views[number]
	if view.menu.is_open:
		if view.menu.handle(event) and is_inside_tree():
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("menu"):
		_open_menu(view)
	elif event.is_action_pressed("next_level") and machine == null:
		_next_level()
	elif _pressed(event, "next_view", view):
		view.next_view()
	elif event.is_action_pressed("next_layout"):
		var pilot := _view_pilot(view)
		if pilot != null:
			pilot.next_layout()


## True when an event is a fresh press of an action, in the player's keyboard layout or their controller layout.
func _pressed(event: InputEvent, action: String, view: PlayerView) -> bool:
	var pilot := _view_pilot(view)
	if pilot == null:
		return false
	if event is InputEventKey or event is InputEventMouseButton:
		return pilot.with_keyboard and pilot.seat.keys != null and pilot.seat.keys.pressed(event, action)
	return (event is InputEventJoypadButton or event is InputEventJoypadMotion) and pilot.pad.pressed(event, action)


## How many players have their menu open.
func menus_open() -> int:
	if machine != null:
		return machine.menus_open()
	return views.filter(func(view: PlayerView) -> bool: return view.menu.is_open).size()


## How many players play. Online, on every machine, without the players who left.
func _players_playing() -> int:
	return machine.players_playing() if machine != null else game.players.size()


## The game stops while half or more of the players have their menu open, or while player 1 has it open.
## Player 1 overrides the vote: their menu alone pauses the game, and their Resume closes every menu.
static func should_pause(open_menus: int, player_count: int, first_open: bool) -> bool:
	return player_count > 0 and (first_open or open_menus * 2 >= player_count)


## Each step, the game moves on, unless it is paused. The views show it once a frame: see _show_steps().
## The game stops while half or more of the players, or player 1, have their menu open. With one player, the menu stops it.
func _physics_process(delta: float) -> void:
	if machine != null:
		return
	var was_paused := game.paused
	game.paused = should_pause(menus_open(), game.players.size(), not views.is_empty() and views[0].menu.is_open) \
			or is_getting_ready()
	if game.paused and not was_paused:
		Sounds.stop_engines()
	game.step(delta)
	_steer_views(delta)
	_unshown_time += delta


## Offline, once a frame: the ribbons, the engines' sounds, and the views show the game's last step. When the game
## falls behind, Godot runs several steps in the next frame to catch up, and only the last one shows. So this work is
## done once a frame, not once a step, and the time since the last frame moves the fades on. A frame with no new step
## has nothing new to show.
func _show_steps() -> void:
	if _unshown_time <= 0.0:
		return
	var time := _unshown_time
	_unshown_time = 0.0
	game.ribbons.redraw()
	if not game.paused:
		Sounds.update_engines(game.ships, views, time)
	_draw_views(time)


## Online, once a frame, after the ships move to now: every view follows its ship, and shows it.
func _show_views(delta: float) -> void:
	_steer_views(delta)
	_draw_views(delta)


## While the game is paused, each player's sticks turn their camera. Each player's pilot knows if their menu is open,
## so that their ship stops. Offline, this is part of each step: see _physics_process().
func _steer_views(delta: float) -> void:
	for view in views:
		_circle_while_paused(view, delta)
		var pilot := _view_pilot(view)
		if pilot != null:
			pilot.menu_open = view.menu.is_open


## Each view moves its cameras and copies to its ship, and shows the HUD, the aim, and the menu. Then the map shows
## every ship. delta is the time since the views last showed the game.
func _draw_views(delta: float) -> void:
	if _top_down != null:
		_draw_top_down(delta)
		return
	var open_menus := menus_open()
	for view in views:
		view.update(0.0 if game.paused else delta)
		view.hud.show_status(view.ship, game.seat_of(view.ship), _pause_text(open_menus) + _where_text(view), game.match_state.status(view.ship))
		view.hud.show_hit_bars(delta, view.camera(), view.ship.position, view.curve)
		view.hud.show_aim(view.camera(), view.ship, view.curve, not view.is_outside() and not view.circling, view.tracking, game.aim_reach(view.ship))
		_show_lock(view)
		if view.circling:
			view.hud.reticle.visible = false
		view.hud.visible = not view.menu.is_open
		if view.menu.is_open:
			_show_menu_items(view)
	if _minimap != null:
		_minimap.show_ships(game.ships, game.players)


## Shows the mark around the player's locked target. When the target is off their screen, the lock ends.
func _show_lock(view: PlayerView) -> void:
	var pilot := _view_pilot(view)
	var target: Body = pilot.lock.target if pilot != null else null
	var way := pilot.lock.way_from(view.ship.position) if pilot != null else Vector3.ZERO
	var on_screen := view.hud.show_lock(view.camera(), view.ship.position, view.curve, target, way, view.ship.colour)
	if pilot != null:
		pilot.lock.seen(on_screen)


## In a top-down level, the shared view shows the whole level, with each player's number beside their ship, and the
## health of what the players hit. Each player's part of the screen shows their HUD and menu over it.
func _draw_top_down(delta: float) -> void:
	_top_down.update(game.players, game.aim_reach, delta)
	var open_menus := menus_open()
	for view in views:
		view.hud.show_status(view.ship, game.seat_of(view.ship), _pause_text(open_menus) + _where_text(view), game.match_state.status(view.ship))
		view.hud.visible = not view.menu.is_open
		if view.menu.is_open:
			_show_menu_items(view)


## While the game is paused, a player whose menu is closed turns the camera around their ship with their sticks.
## When the game goes on, the camera goes back to their own view.
const CIRCLE_SPEED := 2.0


func _circle_while_paused(view: PlayerView, delta: float) -> void:
	# The shared view of a top-down level already shows every ship from above.
	var circling := game.paused and not view.menu.is_open and _top_down == null
	if circling and not view.circling:
		view.circle_turn = Vector2.ZERO
	view.circling = circling
	if circling:
		var turn := view.ship.pilot.read(view.ship).turn
		view.circle_turn += Vector2(turn.x, turn.y) * CIRCLE_SPEED * delta
		view.circle_turn.x = clampf(view.circle_turn.x, -1.4, 1.4)


## Starts the wait to get ready: the level shows behind a dark screen, and nothing moves. Online, the host waits for
## every machine. See Machine.wait_until_ready().
func _start_getting_ready() -> void:
	var waits: bool = waits_to_get_ready if waits_to_get_ready != null else get_tree().get_script() == null
	if not waits:
		return
	_getting_ready = GettingReady.new(_now_msec())
	if machine != null and machine.is_host():
		machine.wait_until_ready(_machines_to_wait_for(), _now_msec())
	_ready_screen = CanvasLayer.new()
	_ready_screen.layer = 6
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ready_screen.add_child(shade)
	_ready_label = Label.new()
	_ready_label.text = "Getting ready …"
	_ready_label.add_theme_font_size_override("font_size", 32)
	_ready_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_ready_label.add_theme_constant_override("outline_size", 6)
	_ready_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_ready_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_ready_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	_ready_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ready_screen.add_child(_ready_label)
	add_child(_ready_screen)


## On the host: the machines that played in the lobby or the level before. The host waits for each of them to get
## ready, and for any that joins meanwhile.
func _machines_to_wait_for() -> Array[int]:
	var machines: Array[int] = []
	if _from_lobby and lobby_link != null:
		for player in lobby_link.lobby.players:
			if player.machine_number != Connection.HOST and not player.machine_number in machines:
				machines.append(player.machine_number)
	return machines


## True while the level waits to get ready. Online, until every machine is ready.
func is_getting_ready() -> bool:
	if _getting_ready == null:
		return false
	if machine != null:
		return machine.is_getting_ready() or not _getting_ready.ready
	return not _getting_ready.ready


## Each frame: counts the frame, and takes the dark screen away when the level is ready.
func _watch_getting_ready() -> void:
	if _getting_ready == null or _ready_screen == null:
		return
	if _getting_ready.frame(_now_msec()) and machine != null:
		machine.settled = true
	if is_getting_ready():
		if _getting_ready.ready:
			_ready_label.text = "Waiting for the other players …"
		return
	_ready_screen.queue_free()
	_ready_screen = null


## A line for the HUD about the pause, when any player has their menu open.
func _pause_text(open_menus: int) -> String:
	if open_menus == 0:
		return ""
	if game.paused:
		return "Paused: %d of %d players have the menu open\n" % [open_menus, _players_playing()]
	var needed := ceili(_players_playing() / 2.0)
	return "Menus open: %d of %d. At %d, or with player 1's, the game pauses\n" % [open_menus, _players_playing(), needed]


## The flat hole's look: black, with a faint warm rim, so that it shows against the dark.
const FLAT_HOLE_SHADER := """
shader_type spatial;
render_mode unshaded;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 8.0);
	ALBEDO = vec3(1.0, 0.55, 0.2) * rim;
}
"""


## The flat disk's look: a faint glow where the disk burns, as hot as BlackHole.disk_heat() says, seen from both sides.
const FLAT_DISK_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform float radius;
uniform float inner;
uniform float outer;
varying vec3 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	float r = length(local.xz) / radius;
	float edge = smoothstep(inner, inner + 0.35, r) * (1.0 - smoothstep(outer - (outer - inner) * 0.45, outer, r));
	float t = clamp(1.0 - (r - inner) / (outer - inner), 0.0, 1.0);
	float heat = r < inner || r > outer ? 0.0 : edge * (0.35 + 1.4 * t * t) / 1.75;
	ALBEDO = vec3(1.0, 0.55, 0.22) * heat * 0.7;
}
"""


## A plain black sphere with a faint rim where the black hole is, and a flat disk, with no bent light. Only for play
## tests.
func _add_flat_hole() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = BlackHole.RADIUS
	sphere.height = BlackHole.RADIUS * 2.0
	var shader := Shader.new()
	shader.code = FLAT_HOLE_SHADER
	var black := ShaderMaterial.new()
	black.shader = shader
	sphere.material = black
	var hole := MeshInstance3D.new()
	hole.mesh = sphere
	add_child(hole)
	_draw(hole)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * BlackHole.RADIUS * BlackHole.DISK_OUTER * 2.0
	var disk_shader := Shader.new()
	disk_shader.code = FLAT_DISK_SHADER
	var glow := ShaderMaterial.new()
	glow.shader = disk_shader
	glow.set_shader_parameter("radius", BlackHole.RADIUS)
	glow.set_shader_parameter("inner", BlackHole.DISK_INNER)
	glow.set_shader_parameter("outer", BlackHole.DISK_OUTER)
	plane.material = glow
	var disk := MeshInstance3D.new()
	disk.mesh = plane
	add_child(disk)
	_draw(disk)


## A ship that is destroyed explodes with a sound. The game counts the kill.
func _on_body_destroyed(_shooter: Ship, body: Body) -> void:
	if body is Ship:
		Sounds.play_at("ship_explosion", body.position, body.motion, views, body)


## How long the winner shows before the game goes back to the start screen, in seconds.
const WINNER_TIME := 5.0


## The match is over. Every screen shows who won, and then the game goes back to the start screen.
func _on_match_over(winner: Ship) -> void:
	_winner_shown = true
	var text := "Nobody wins"
	if winner in game.players:
		text = "Player %d wins" % (game.players.find(winner) + 1)
	elif winner != null:
		text = "A bot wins"
	var layer := CanvasLayer.new()
	layer.layer = 50
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 72)
	label.add_theme_color_override("font_color", winner.colour if winner != null else Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 12)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	layer.add_child(label)
	add_child(layer)
	# The timer is the world's child, so that it goes when the world goes, as when player 1 ends the match first.
	var timer := Timer.new()
	timer.one_shot = true
	timer.wait_time = WINNER_TIME
	timer.timeout.connect(end_match)
	add_child(timer)
	timer.start()


## Shows the health of what a player hit, on that player's screen. In a top-down level, every player shares one view,
## and it shows what each player hits.
func _on_body_hit(shooter: Ship, body: Body) -> void:
	if _top_down != null:
		if shooter in game.players and body != shooter:
			_top_down.note_hit(body)
		return
	# Online, a machine has a view only for its own player.
	for view in views:
		if view.ship == shooter and body != shooter:
			view.hud.note_hit(body)


func _open_menu(view: PlayerView) -> void:
	var pilot := _view_pilot(view)
	if pilot != null and pilot.with_keyboard:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	view.menu.open()
	_show_menu_items(view)


## Shows a player's menu as it is now: the value of each setting, and the words of each item that does something. The
## player's card has their own settings, and the frame for everyone has the settings that every player shares. See
## PlayerMenu and PauseCard.
func _show_menu_items(view: PlayerView) -> void:
	var pilot := _view_pilot(view)
	var seat := pilot.seat if pilot != null else Seat.new()
	var values := {
		"colour": Palette.NAMES[seat.colour],
		"layout": seat.pad.preset + (", changed" if seat.pad.is_changed() else ""),
		"controller": "Customize controller",
		"invert_y": "On" if seat.pad.invert_y else "Off",
		"invert_x": "On" if seat.pad.invert_x else "Off",
		"handicap": _handicap_text(seat.handicap),
		"quit": "End the match" if view.viewer == 0 else "Drop out",
		"resume": "Resume for everyone" if view.viewer == 0 and views.size() > 1 else "Resume",
		"bots": str(Setup.bots),
		"difficulty": Setup.DIFFICULTIES[Setup.difficulty],
		"bots_fight": "Everyone" if Setup.bots_fight else "Players",
		# Snake has no drones, whatever the setting says. The row is grey there.
		"drones": "None in Snake" if Snake.active() else Setup.drones_text(),
		"win": Setup.win_text(),
		"mode": Snake.mode_name(_picked_snake(view)),
		"level": Levels.ALL[_picked_level(view)]["name"],
	}
	# The keys have a page of their own, for the keyboard player.
	if seat.with_keyboard and seat.keys != null:
		values["keyboard"] = "Customize keyboard"
	# Only 2 players choose how their screens split.
	if views.size() == 2:
		values["split"] = "Side by side" if side_by_side else "Stacked"
	var locked := []
	if machine != null:
		locked = _NOT_ONLINE.filter(func(item: String) -> bool: return not (item in _HOST_ONLINE and machine.is_host()))
	# Snake plays only in the top-down levels, and it has no drones.
	if not Levels.is_top_down():
		locked.append("mode")
	if Snake.active():
		locked.append("drones")
	view.menu.show_items(view.viewer + 1, values, _help_text(seat), locked, game.paused)
	view.menu.set_seat(seat)


## The help of a player's menu: how to use the menu on their device. In a top-down level, the controls of that level
## come first, since no page shows them. The other controls are on the player's pages: see PlayerMenu.
func _help_text(seat: Seat) -> String:
	var lines: Array[String] = []
	if Levels.is_top_down():
		lines.append(TwinStickPilot.help(seat))
	lines.append(PlayerMenu.help_line(seat))
	return "\n".join(lines)


## Online, these menu items do nothing: each would change only this machine's game. Bots online come later. A match,
## a new level, and each player's colour and handicap need the host to send them.
const _NOT_ONLINE := ["mode", "bots", "difficulty", "bots_fight", "drones", "win", "level"]
## Online, the host may use these anyway: the host's game decides them, and the joiners follow it. The settings are the
## host's alone.
const _HOST_ONLINE := ["drones", "win", "level"]


func _on_menu_chosen(item: String, direction: int, view: PlayerView) -> void:
	if machine != null and item in _NOT_ONLINE and not (item in _HOST_ONLINE and machine.is_host()):
		return
	var number := views.find(view)
	var pilot := _view_pilot(view)
	match item:
		"resume":
			# Player 1 overrides the vote: their Resume closes every menu, so the game goes on.
			for closing in (views if number == 0 else [view]):
				closing.menu.close()
		"split":
			side_by_side = not side_by_side
			_arrange_screens()
		"colour":
			if pilot != null:
				var step := direction if direction != 0 else 1
				pilot.seat.colour = machine.next_free_colour(machine.ships.find(view.ship), step) if machine != null \
						else Seat.next_free_colour(pilot.seat.colour, step)
				if machine != null:
					# The host's game settles the colour, and paints the ship on every machine.
					machine.change_seat(machine.ships.find(view.ship))
				else:
					_paint(view.ship, pilot.seat.colour_value())
		"layout":
			# Left and right change the starter layout, and A steps it on, as on the start screen. Customize controller
			# opens the page of the layout.
			if pilot != null:
				pilot.next_layout(direction if direction != 0 else 1)
				_show_menu_items(view)
		"invert_y", "invert_x":
			if pilot != null:
				if item == "invert_y":
					pilot.pad.invert_y = not pilot.pad.invert_y
				else:
					pilot.pad.invert_x = not pilot.pad.invert_x
				pilot.seat.save_pad()
				_show_menu_items(view)
		"handicap":
			if pilot != null:
				pilot.seat.handicap = posmod(pilot.seat.handicap + (direction if direction != 0 else 1), ShipStats.MOST_HANDICAP + 1)
				if machine != null:
					machine.change_seat(machine.ships.find(view.ship))
				else:
					game.set_handicap(view.ship, pilot.seat.handicap)
				_show_menu_items(view)
		"bots":
			game.set_bot_count(clampi(Setup.bots + (direction if direction != 0 else 1), 0, Setup.MOST_BOTS))
			_show_all_menu_items()
		"difficulty":
			game.set_difficulty(posmod(Setup.difficulty + (direction if direction != 0 else 1), Setup.DIFFICULTIES.size()))
			_show_all_menu_items()
		"bots_fight":
			game.set_bots_fight(not Setup.bots_fight)
			_show_all_menu_items()
		"drones":
			game.step_drones(direction if direction != 0 else 1)
			_show_all_menu_items()
		"win":
			Setup.step_win(direction if direction != 0 else 1)
			game.match_state = Match.new()
			for ship in game.ships:
				ship.may_come_back()
			_show_all_menu_items()
		"mode":
			# Left and right pick a mode, and A starts the level again in the mode that the player picked, as for Level.
			# A on the mode in play picks the other one.
			var snake := _picked_snake(view)
			if direction != 0 or snake == Setup.snake:
				view.menu.picked_mode = 0 if snake else 1
				_show_menu_items(view)
			else:
				Setup.snake = snake
				_go_to_level.call_deferred(Levels.current)  # after the button press is fully handled, as for "quit"
		"level":
			# Left and right pick a level, and A goes to the level that the player picked, as F2 goes to the next level.
			# A on the level in play picks the next one, so A alone never starts the level in play again.
			var picked := _picked_level(view)
			if direction != 0 or picked == Levels.current:
				view.menu.picked_level = step_level(picked, direction if direction != 0 else 1, machine != null)
				_show_menu_items(view)
			else:
				_go_to_level.call_deferred(picked)  # after the button press is fully handled, as for "quit"
		"quit":
			# Wait until the button press is fully handled: ending the match frees the world, and dropping out frees
			# this menu, which are both still in use. Doing it at once crashed the game on the Steam Deck.
			if number == 0:
				end_match.call_deferred()
			else:
				drop_out.call_deferred(number)


## A player's handicap, as the start screen names it.
func _handicap_text(steps: int) -> String:
	if steps == 0:
		return "None"
	return "%s× health, firepower" % String.num(ShipStats.handicap_factor(steps), 2)


## Shows the new settings in every open menu, since some settings are for everyone.
func _show_all_menu_items() -> void:
	for view in views:
		if view.menu.is_open:
			_show_menu_items(view)


## Goes to the next level: F2. See _go_to_level().
func _next_level() -> void:
	_go_to_level((Levels.current + 1) % Levels.ALL.size())


## Goes to a level, by its place in Levels.ALL: the world loads again in it, and the players stay. F2 and the menu's
## Level both come here. Online, only the host's players choose the level, and every machine goes with it.
func _go_to_level(level: int) -> void:
	if machine != null:
		if not machine.is_host():
			return
		_carry_to_next_level({"hosting": true, "host": machine.next_level(level), "thrust_delay": machine.thrust_delay})
	Levels.current = level
	load_again.call()


## The level that a player picked on their menu's Level, by its place in Levels.ALL: the level in play until they
## pick another.
func _picked_level(view: PlayerView) -> int:
	var picked := view.menu.picked_level
	return picked if picked >= 0 and picked < Levels.ALL.size() else Levels.current


## The mode that a player picked on their menu's Mode: true for Snake. The mode in play until they pick another.
func _picked_snake(view: PlayerView) -> bool:
	var picked := view.menu.picked_mode
	return picked == 1 if picked >= 0 else Setup.snake


## The level after another, one way (-1 or 1), in the order of Levels.ALL, round from the last to the first. Online,
## it skips the levels that online play refuses: see online_refusal().
static func step_level(level: int, direction: int, online: bool) -> int:
	var count := Levels.ALL.size()
	for i in count:
		level = posmod(level + direction, count)
		if not online or online_refusal(level) == "":
			return level
	return level


## On a joiner: the host goes to the next level. This world goes too, and the next world joins the host again. The
## host's welcome sets the level.
func _follow_next_level(level: int) -> void:
	if _carrying:
		return
	_carry_to_next_level({"hosting": false})
	Levels.current = level
	# After the machine's tick, which calls this.
	load_again.call_deferred()


## Online: keeps the connection open for the next level's world.
func _carry_to_next_level(what: Dictionary) -> void:
	_carrying = true
	what["connection"] = machine.connection
	# The router keeps the host's port open for the next level.
	what["port_opener"] = _port_opener
	_port_opener = null
	_carried = what


## Gives a ship a new colour: its body, its shots, and its beacon.
func _paint(ship: Ship, colour: Color) -> void:
	game.paint(ship, colour)
	if ship.beacon_material != null:
		ship.beacon_material.set_shader_parameter("colour", colour)


## When a player's controller is unplugged, their menu opens, so that their ship stops until they come back or quit.
func _on_controller_connection(device: int, connected: bool) -> void:
	var number := player_of_device(device)
	if connected or number < 0 or views[number].menu.is_open:
		return
	_open_menu(views[number])


## A new ship gets its engine sounds, and a player's ship gets a beacon, before the game draws it.
func _on_ship_made(ship: Ship) -> void:
	ship.afterburner_lit.connect(func() -> void: Sounds.play_at("afterburner", ship.position, ship.velocity, views, ship))
	# The shared view of a top-down level looks straight down, where the shield's shell is hard to see. The first ships
	# come before the view: see _set_up().
	ship.shield_from_above = Levels.is_top_down()
	if not ship.pilot is BotPilot:
		_add_beacon(ship)


## Starts to draw a body that enters the game, in every view. A drone also gets its sounds, and in the black hole
## level a ship gets its fall image.
func _on_body_added(body: Body) -> void:
	# Past the draw distance the shader has faded the body out, so its copies there are not drawn at all.
	var draw_distance := Space.DRAW_TO + body.radius if Levels.is_noodle() else 0.0
	_draw(body, draw_distance)
	if body is Drone:
		var drone := body as Drone
		drone.ticked.connect(func(d: Drone) -> void: Sounds.play_at("tick", d.position, d.motion, views, d))
		drone.dinged.connect(func(d: Drone) -> void: Sounds.play_at("ding", d.position, d.motion, views, d))
	if body is Ship and Levels.has_black_hole():
		var image := FallImage.new(body)
		add_child(image)
		_draw(image)
		_fall_images[body] = image


## Stops drawing a player who drops out, takes away their fall image, and makes every view again for the players
## who stay.
func _on_player_removed(ship: Ship) -> void:
	_forget_ship(ship)
	_rebuild_views()


## Stops drawing a bot that leaves the game, and takes away its fall image.
func _on_bot_removed(bot: Ship) -> void:
	_forget_ship(bot)


## Stops drawing a ship that leaves the game, and its fall image.
func _forget_ship(ship: Ship) -> void:
	_drawn = _drawn.filter(func(drawn: Array) -> bool: return drawn[0] != ship)
	if _minimap != null:
		_minimap.forget(ship)
	for view in views:
		view.images.forget(ship)
	if _top_down != null:
		_top_down.forget(ship)
	if _fall_images.has(ship):
		var image: Node3D = _fall_images[ship]
		_drawn = _drawn.filter(func(drawn: Array) -> bool: return drawn[0] != image)
		for view in views:
			view.images.forget(image)
		image.queue_free()
		_fall_images.erase(ship)


## A big light around a player's ship, so that the outside view can show where the player is.
func _add_beacon(ship: Ship) -> void:
	var beacon := MeshInstance3D.new()
	var ball := SphereMesh.new()
	var size := 6.0 if Levels.is_noodle() else 3.0
	ball.radius = size
	ball.height = size * 2.0
	beacon.mesh = ball
	ship.beacon_material = Looks.glow(ship.colour, 0.8)
	beacon.material_override = ship.beacon_material
	beacon.layers = Images.OUTSIDE_ONLY_LAYER
	ship.add_child(beacon)


func _use_outside_view(view: PlayerView, outside: bool) -> void:
	view.use_outside_view(outside)


func _where_text(view: PlayerView) -> String:
	if Levels.is_top_down():
		return Levels.level()["name"]
	var kind := "outside" if view.is_outside() else ("tracking" if view.tracking else "cockpit")
	if Levels.is_noodle():
		kind += ", curved" if view.curve_target > 0.5 else ", flat"
	var text := "%s    View: %s" % [Levels.level()["name"], kind]
	if Levels.is_noodle():
		var around := fposmod(view.ship.position.y, Space.size.y) / Space.size.y
		text += "    Around the hoop: %d%%" % roundi(around * 100.0)
	return text


func _add_light() -> void:
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color(0.01, 0.01, 0.03)
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color(0.5, 0.55, 0.7)
	sky.ambient_light_energy = 0.6
	# Inside rock, the rooms' own coloured lights do most of the lighting.
	var inside := game.interior != null
	if inside:
		sky.ambient_light_energy = 0.25
	var world_environment := WorldEnvironment.new()
	world_environment.environment = sky
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0.0)
	sun.light_energy = 0.3 if inside else 1.0
	add_child(sun)


## Small fixed specks, so that the player can see their own motion.
func _add_dust() -> void:
	var speck := BoxMesh.new()
	speck.size = Vector3.ONE * 0.2

	var specks := MultiMesh.new()
	specks.transform_format = MultiMesh.TRANSFORM_3D
	specks.mesh = speck
	# Inside rock, the open space is small, so fewer specks fill it as thickly.
	var count := DUST_COUNT / 8 if game.interior != null else DUST_COUNT
	specks.instance_count = count
	for i in count:
		# In a ball level, dust fills the ball up to the black sphere, so that the bent light shows it.
		# The dust takes the game's first random numbers, so that the drones after it keep their places.
		var at := game.random_point(Game.OPEN_DUST_REACH, BlackHole.RADIUS * 1.5)
		specks.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))

	var dust := MultiMeshInstance3D.new()
	dust.multimesh = specks
	dust.material_override = Looks.glow(Color(0.6, 0.65, 0.75))
	add_child(dust)
	# The specks in the far copies of the noodle are tiny and dim, so dust draws only the nearest copies.
	_draw(dust, 0.0, 1)


## The faint green outline of the noodle: lines along the four walls, and a ring around the noodle every few metres.
func _add_grid() -> void:
	var half := Space.size / 2.0
	var lines := PackedVector3Array()

	# Lines along the noodle. The corners are on two walls, so they are drawn once.
	for i in GRID_LINES_PER_WALL:
		var across := float(i) / GRID_LINES_PER_WALL
		var x := -half.x + across * Space.size.x
		var z := -half.z + across * Space.size.z
		_add_long_line(lines, -half.x, z)
		_add_long_line(lines, half.x, -z)
		_add_long_line(lines, -x, -half.z)
		_add_long_line(lines, x, half.z)

	# Rings around the noodle, half a spacing from the start, so that the player does not start inside one.
	var corners := [
		Vector3(-half.x, 0.0, -half.z), Vector3(half.x, 0.0, -half.z),
		Vector3(half.x, 0.0, half.z), Vector3(-half.x, 0.0, half.z)]
	var y := GRID_RING_SPACING / 2.0
	while y < Space.size.y:
		for i in corners.size():
			var lift := Vector3(0.0, y, 0.0)
			lines.append_array([corners[i] + lift, corners[(i + 1) % corners.size()] + lift])
		y += GRID_RING_SPACING

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = lines
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)

	var grid := MeshInstance3D.new()
	grid.mesh = mesh
	_grid_material = Looks.glow(GRID_COLOUR, GRID_STRENGTH)
	_grid_material.set_shader_parameter("is_grid", true)
	grid.material_override = _grid_material
	add_child(grid)
	_draw(grid)


## One line along the whole noodle, in short pieces so that it bends smoothly.
func _add_long_line(lines: PackedVector3Array, x: float, z: float) -> void:
	var y := 0.0
	while y < Space.size.y:
		lines.append_array([Vector3(x, y, z), Vector3(x, minf(y + GRID_PIECE, Space.size.y), z)])
		y += GRID_PIECE


## The wall of a ball level. See BallWall.
func _add_ball_wall() -> void:
	var wall := MeshInstance3D.new()
	wall.mesh = BallWall.mesh(Space.ball_radius)
	_grid_material = Looks.glow(GRID_COLOUR, BallWall.STRENGTH)
	_grid_material.set_shader_parameter("is_grid", true)
	_grid_material.set_shader_parameter("ball_radius", Space.ball_radius)
	wall.material_override = _grid_material
	add_child(wall)
	_draw(wall)


## One big block far out on each axis: red for x, green for y, blue for z. The dark block is the minus side.
## Only open space has these. In a noodle, the grid shows where you are.
func _add_markers() -> void:
	var axes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var colours := [Color.RED, Color.GREEN, Color(0.2, 0.4, 1.0)]
	for i in axes.size():
		for side: float in [1.0, -1.0]:
			var block := MeshInstance3D.new()
			var block_mesh := BoxMesh.new()
			block_mesh.size = Vector3.ONE * 12.0
			block.mesh = block_mesh
			block.material_override = Looks.solid(colours[i] if side > 0.0 else colours[i].darkened(0.6))
			block.position = axes[i] * side * 200.0
			add_child(block)
			_draw(block)

