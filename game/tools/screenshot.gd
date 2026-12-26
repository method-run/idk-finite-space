extends SceneTree
## Starts the game, adds players, waits, and saves a screenshot. Godot draws it itself,
## so the computer does not ask for permission to record the screen.
##
## Run from the repository root:
##   sh scripts/godot.sh --path game -s tools/screenshot.gd -- <file.png> [players] [stacked] [level] [frames] [outside]
## outside: 1 shows the first player's outside view, 2 opens the first player's menu (the seventh argument selects an item), 3 opens the start screen's credits,
## 4 shows the first player as having hit every drone, half its health gone. 5 flies the first player forward at full speed. 7 does it with the afterburner, 8 shows that from outside,
## and 9 shows it from a second player just behind. 10 puts the bot beside the first player, and prints the
## aura's blobs. 11 has the first two players circle each other at 18 m; 14 does the same, with player 2 on the afterburner.
## 15 has player 1 burn for 40 steps, then fly on and fire.
## 16 is a demo for 4 players: 1 and 2 circle at 18 m and fire bursts at each other, 3 burns the afterburner above
## them, flying toward the fight, and 4 flies beside 3 to watch its wall. 12 and 13 explode a drone
## 8 m behind the first player, or to their right, 0.2 seconds before the screenshot.
## 18 has the first player fire with 10% power, so that the laser sputters.
## 17 faces the first player toward a hue wall 30 m ahead, with a drone beside the way that bursts 8 frames before
## the screenshot.
## 19 flies the first player toward a hue wall, firing, in one of the views that D-pad up goes through: the
## seventh argument is how many times to press it, from 0 to 3.
## 20 holds every player still, facing the black hole at the centre of the black hole level (level 2), each from another side:
## the seventh argument is the distance in metres, 54 if it is not given. 21 does the same in the tracking view,
## and 22 faces each player away from the hole, toward the wall. 23 is like 20, from 35 degrees above the disk.
## 24 is like 20, with each player's picture mirrored, as after a pass through the wormhole.
## 25 is like 20, with player 2 watching player 1 fall in, from the side. Use 2 players.
## 27 holds the first player 25 m from the nearest structure's surface, facing it. Use level 0, Noodleverse, which has two rocks.
## 28 looks into a tunnel of the first big rock that orbits the hole, from 60 m. 29 does the same for the second big
## rock. The seventh argument is the tunnel: 0 or 1. 2 looks at the whole rock from 90 m instead, and 3 from its
## other side. Use level 2, Black hole.
## 30 holds the first player still in the Mine, level 1, at one of the places in MINE_LOOKS: the seventh argument.
## 72 holds the first player still in the Pretzel, level 6, at one of the places of _pretzel_look(): the seventh
## argument. 73 shows the Pretzel's tunnels from outside, as solid tubes in the walls' colours, from 340 m away. Its
## seventh argument is the side: 0 along the axis that the ring winds round, 1 from +z, and 2 from above, to one side.
## 26 has the first player follow the bot from the side, 30 m off its way to the hole, looking at it. Run it with
## "divers", so that the bot dives into the hole again and again. With --write-movie, it makes a video.
## 6 keeps sounds going around each player, to show the aura: a laser to the right, an explosion above, and an engine
## to the left, louder for each next player.
## 31 opens every player's menu at the page with the picture of their controller layout. The seventh argument, when
## given, is the starter layout's place in PadLayout.PRESET_ORDER.
## 32, on the start screen, has players join and customize their controls. The seventh argument is how many
## players there are, from 1 to 4. Player 1 customizes only when they are alone.
## 33, on the start screen, shows player 1 changing forward / back, with RT pressed and the buttons that finish the
## pair ringed.
## 34, on the start screen, shows player 1's Keyboard tab, choosing a new key for fire.
## 40, on the start screen, has players join, each with their own choices and on their own row. The seventh argument is
## how many players there are, from 1 to 4. The eighth argument, for every start screen option, is the height of the
## screen: 800 is the Steam Deck's.
## 41 is like 40, with the last player in Customize, and a game of 3 lives.
## 42 is like 40, with every player ready, and on Start, in a game to 10 kills.
## 43 is like 40, with every player on Credits but player 1, who is on Start, so the motes of the others circle Credits.
## 44 is like 40, with one more player who plays on another machine, on a slow connection.
## 45 is like 40, with the players on shared places: player 1 on Hazards, players 2 and 3 on Bot 1, and player 4 on
## Start. So each has a mote, and two motes circle Bot 1.
## 46 is like 40, with player 1 on a controller, and player 2 on the keyboard, on their Change device row.
## 47, on the start screen, shows the players' cursors. The seventh argument is how many players there are, from 1 to
## 4, and 2 when it is not given. Player 1's cursor is on the right arrow of their Ship row, and player 2's on + on the
## Bots card. Player 3 is on + too, in cycling mode, so their mote circles it, and their cursor is dim over player 1's
## card. Player 4's cursor is on Start.
## 48, on the start screen, has the last player in Customize, with their cursor on the Fire label. The seventh argument
## is how many players there are, as for 47.
## 70: player 1 locks on a bot that sits ahead, a little off the nose. See LockOn.
## 71, on the start screen, has player 1 host online by address, and the Host online card shows the router's answer.
## The seventh argument is the answer: 0 opens the port, 1 refuses, 2 opens it, but an internet provider shares the
## router's address, 3 is no answer from any router, and 4 is a router that has not answered yet. The ninth argument, 1,
## draws a Steam build whose Steam did not start. A router of this tool's own answers, so no real router hears of it.
## 49 opens every player's menu, with each player's cursor on an item: player 1's on the < of Bots, player 2's on
## Resume, player 3's on the > of Colour, and player 4's on Handicap.
## 57 is like 40, with player 2 waiting in Change device for a press on a new device. Player 3 is not ready, and on
## Ready. Player 4 is on Drop out. So their hints show the icon of the button that chooses.
## 58 is like 40, with player 2's controller disconnected, so that their card waits for a press on a free device.
## 59 is the start screen as the game opens: player 1 has no device yet, and their card asks for a press.
## On the start screen, player 1 plays on the keyboard and mouse, but in 46 and 59. The players who join play on
## controllers that are not there.
## 60, in a game, has player 1 on the keyboard and mouse, and the other players on controllers that are not there.
## Player 2's menu is open. So player 1's corner and player 2's menu show how each device names its buttons. With 3
## players, player 3's corner shows the icon of Start too.
## 63 is like 60, with every player's menu open. Player 2 is on Level, with Black hole picked, player 3 on Customize
## controller, and player 4 on Bots, so their rows are gold.
## 64 is like 63, with each player's page open: the keyboard page for player 1, and the controller page for the
## others. Player 1 is on Fire. The seventh argument, 1, has player 1 choose a new key for it.
## 35 shows the first player in the tracking view, from just behind their ship. The seventh argument: 0 sits still,
## 1 fires, and 2 burns the afterburner. The eighth argument, when given, is the ship's kind: its place in
## ShipKinds.ORDER.
## 36 draws the minimap over the whole screen, on black.
## 37 holds a second ship still in front of the first player, so the first player sees its model up close. The
## seventh argument turns it, in degrees: 0 shows its nose, 180 its tail. The eighth argument is its kind's place in
## ShipKinds.ORDER, or a kind's own name, such as "tetra" or "wedge", the last kind if it is not given. The ninth
## argument is how far in front the ship is, in metres: 5 if it is not given. Past the switch distance, about 30 m in a
## quarter of the screen, the first player sees the ship's far model: see Images. Use 2 players, or 4 for quarters.
## The tenth argument, 1, shows the ship's glows: its flame burns, and its shield shows. Else the shield is hidden.
## On the start screen (0 players), 37 shows player 1's card with the last kind.
## 38 shows cube tails: cubes ships fly along the noodle and burn the afterburner, and each player watches the first
## of them. The seventh argument is where the first player watches from: 0 from the side, 20 m off, in the flat view;
## 1 from behind and above the ship, in the flat view; 2 from the side, 60 m off, in the curved view; 3 from behind,
## 40 m back, in the curved view; 4 from behind and above, as 1, and 5 from the side, as 0, both in the tracking view,
## curved. Each next player watches from the next place. The eighth argument is how long the
## ships burn before the screenshot, in seconds: 2.5 if it is not given. Their power does not run out. The ninth
## argument is how many ships burn, 1 if it is not given. They fly side by side, each in another colour. The tenth is
## their kind, as its place in ShipKinds.ORDER, to compare a cube tail with a ribbon: the cubes ship if it is not given.
## 52 to 56, 61, and 62 are for a top-down level: the Arena, level 3, the Strip, level 4, or the Gravity well, level 5. Each player flies with scripted sticks, through their
## TwinStickPilot. 52: every player moves in a slow circle and aims at the nearest other ship, with the right stick
## pushed far, so that they fire. 53: player 1 burns the afterburner across the level. 54: player 1 starts near the
## right edge and burns the afterburner to the right while firing, so that the shots and the ribbon cross the edge.
## 55: four bots at the hardest difficulty fight everyone, other bots too. 56: a drone near the right edge bursts, 8
## frames before the screenshot, or as many as the seventh argument gives, so that its shards cross the edge.
## 61: the players sit still in a row, each facing up, so that their shields show. Player 1 rests. Player 2 fires, so
## its shots borrow its power. Player 3 burns the afterburner, so its shield is at the back. Player 4 has a quarter of
## its power. 62: player 1 flies a cubes ship to the right and burns the afterburner, so that its cube tail crosses the
## level. Players 2 and 3 sit under the tail and fire up at it. Player 2 has player 1's colour, so its shots stop at the
## tail's edge. Player 3 has the opposite colour, so its shots go through.
## In the Gravity well, level 5, these options put their ships where the disc has room, clear of the hole's disk: in
## 52, the players circle the hole, and in 54 and 56, the shots, the ribbon, and the shards stop at the wall. Only 52
## and 55 have bots there, and 61 and 62 have no drones.
## 64 and 65 are for the Gravity well, with no bots. 64: each player slingshots around the hole: they start 75 m from it,
## spread evenly around it, and burn the afterburner toward a point beside the hole, with the left stick along their
## way. It has no drones. Give it about 280 frames. 65: player 1 dives into the hole from 25 m, and the screenshot is 8
## frames after it comes out at the wall, or as many as the seventh argument gives. So a ring closes at the hole, and
## another opens where it comes out. Player 2 sits 12 m from the hole, past the point of no return, so a ring shows
## where they will come out.
## 66 to 68 are for Snake: see Snake. None of them reads or saves the controls of the person who runs this.
## 66 is for a top-down level: each player steers with scripted sticks, through their TwinStickPilot, and a Snake bot's
## brain sets the sticks and the afterburner at each step. So the screenshot shows a game in play, with the bots. Give
## it 600 frames or more, so that tails show. 67 opens every player's menu in Snake: player 1 is on Mode, player 2 is on
## Mode with Classic picked, so the row says what to press, player 3 is on Resume, and player 4 on Bots. In a level that
## is not top-down, Mode is grey, and players 1 and 2 are on Bots and Resume. 68, on the start screen, is like 40, with
## Snake picked by player 1, who is on it. So the note after it shows.
## "top-down-perspective", anywhere on the command line, draws a top-down level with a perspective camera. See
## TopDownView.
## players: 1 to 4, or 0 for the start screen. stacked: 1 for stacked, 0 for side by side. level: the number in Levels.ALL.
## It also prints the frame rate over the last second, with vsync off, so that the number is not held at the screen's rate.

var _file := ""
var _frames := 90
## How many frames have passed.
var _elapsed := 0
## The circle that option 11 flies, set on its first frame.
var _circle_plane := Basis()
var _circle_centre := Vector3.ZERO
var _players := 1
var _outside := false
var _view_option := 0
## Option 17: how many frames before the screenshot the drone bursts.
var _burst_frame := 8
var _world: World
var _intro: Intro
## The viewport that the screenshot shows: the window, or the start screen's own viewport for another height.
var _capture: Viewport = null
## True once the start screen options are set up.
var _intro_ready := false
var _last_second: Array[int] = []
## Option 38: the cubes ships that burn, and the game's time when they started.
var _burners: Array[Ship] = []
var _burn_started := 0.0
## Option 66: the Snake bot's brain that sets each player's sticks, by ship.
var _brains := {}
## The options for Snake. See the top of this file.
const SNAKE_OPTIONS: Array[int] = [66, 67, 68]


## The router of option 71. It answers as the seventh argument says.
class ShownRouter:
	extends PortOpener.Gateway

	var answer := 0

	func discover() -> bool:
		return answer in [0, 1, 2]

	func answered() -> bool:
		return answer != 3

	func open(_port: int) -> bool:
		return answer != 1

	func external_address() -> String:
		return "100.64.12.34" if answer == 2 else "203.0.113.5"


## A player's two sticks in a top-down level, scripted: the screenshot sets where they push. See TwinStickPilot.
class StickPilot:
	extends TwinStickPilot

	var move := Vector3.ZERO
	var aim := Vector3.ZERO
	var boost := false

	func _stick(x_axis: JoyAxis, _y_axis: JoyAxis) -> Vector3:
		return move if x_axis == JOY_AXIS_LEFT_X else aim

	func _strength(action: String, _keys: KeyLayout) -> float:
		return 1.0 if action == "afterburner" and boost else 0.0


## Flies forward at full speed.
class ForwardPilot:
	extends Pilot

	var boost := false
	var fire := false
	## The pilot burns the afterburner this many reads, then stops. Below 0, it does not stop.
	var boost_reads := -1

	func read(_ship: Ship) -> ShipCommand:
		var command := ShipCommand.new()
		command.thrust.z = -1.0
		command.boost = boost and boost_reads != 0
		boost_reads -= 1 if boost_reads > 0 else 0
		command.fire = fire
		return command


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	_file = args[0] if args.size() > 0 else "user://screenshot.png"
	_players = int(args[1]) if args.size() > 1 else 1
	var stacked := args.size() > 2 and args[2] == "1"
	Levels.current = int(args[3]) if args.size() > 3 else 0
	_frames = int(args[4]) if args.size() > 4 else 90
	_outside = args.size() > 5 and args[5] != "0"
	_view_option = int(args[5]) if args.size() > 5 else 0
	_burst_frame = int(args[6]) if args.size() > 6 else 8
	if _view_option == 17:
		# One physics step a frame, so that "frames before the screenshot" is how far the shards have flown.
		Engine.max_physics_steps_per_frame = 1
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Seat.side_by_side = not stacked
	if _view_option in SNAKE_OPTIONS:
		# These runs neither read nor save the controls of the person who runs this.
		PadLayout.file = ""
		Setup.snake = _view_option != 68
	if _players == 0:
		# The start screen neither reads nor saves the layouts of the person who runs this.
		PadLayout.file = ""
		_intro = load("res://intro.tscn").instantiate()
		var height := int(args[7]) if args.size() > 7 else 720
		if height == 720:
			root.add_child(_intro)
			return
		# A screen of another height draws in a viewport of its own, as a window that tall may not fit on this screen.
		var screen := SubViewport.new()
		screen.size = Vector2i(1280, height)
		screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(screen)
		screen.add_child(_intro)
		_capture = screen
		return
	if _view_option == 55:
		# Four bots at the hardest difficulty, which fight everyone.
		Setup.bots = 4
		Setup.bots_fight = true
		Setup.difficulty = Setup.DIFFICULTIES.size() - 1
	# In the Gravity well, a bot that the tool holds away from player 1 sweeps along the wall, through the drones there.
	# So only options 52 and 55 have bots there. The rows of ships in 61 and 62 can land on a drone, so they have none.
	if _view_option in [64, 65] or (GravityWell.active() and _view_option in [53, 54, 56, 61, 62]):
		Setup.bots = 0
	if GravityWell.active() and _view_option in [61, 62]:
		Setup.drones = 0
	if _view_option == 64:
		# A ship that flies into a drone bursts it, and the slingshots cross much of the disc.
		Setup.drones = 0
	if _view_option in [72, 73]:
		# The pictures show the Pretzel itself. A drone in a room bursts when the player is near.
		Setup.drones = 0
	if _view_option == 35 and args.size() > 7:
		# The first player flies the kind that the eighth argument gives.
		Seat.ensure_first()
		Seat.all[0].ship_kind = _kind(args[7])
	if _view_option == 62:
		Seat.ensure_first()
		Seat.all[0].ship_kind = ShipKinds.CUBES
	if _view_option in [63, 64]:
		# The menus and their pages neither read nor save the controls of the person who runs this.
		PadLayout.file = ""
	if _view_option in [60, 63, 64, 67]:
		# The world gives every seat a player as it starts.
		Seat.ensure_first()
		Seat.all[0].use_device(LobbyPlayer.KEYBOARD)
		while Seat.all.size() < _players:
			Seat.join(9 + Seat.all.size())
	_world = load("res://world.tscn").instantiate()
	root.add_child(_world)


## A kind of ship from an argument: its place in ShipKinds.ORDER, or its own name, for kinds that players do not
## choose, such as the bots' shape and the wedge.
static func _kind(arg: String) -> String:
	return ShipKinds.ORDER[int(arg)] if arg.is_valid_int() else arg


## A level's place in Levels.ALL, by its name.
static func _level_named(level_name: String) -> int:
	for i in Levels.ALL.size():
		if Levels.ALL[i]["name"] == level_name:
			return i
	return 0


func _process(_delta: float) -> bool:
	if _intro != null:
		if not _intro_ready and _intro.lobby != null:
			_intro_ready = true
			_set_up_intro()
		elif _intro_ready and _elapsed == 8 and _view_option in [47, 48]:
			# The cards and the controls page are laid out by now, so the cursors find their places.
			_point_cursors()
	else:
		# The world is ready only once the tree runs, so the players join on the first frame.
		while _world.game.players.size() < _players:
			var seat := Seat.join(-1)
			var args := OS.get_cmdline_user_args()
			if _view_option == 37 and _world.game.players.size() == 1:
				seat.ship_kind = _kind(args[7]) if args.size() > 7 else ShipKinds.ORDER[-1]
			# For option 49, each player has a pilot of their own, so that their menu shows their seat and colour. Their
			# open menus stop their ships. In a top-down level, each player has scripted sticks.
			var pilot: Pilot = Pilot.new()
			if _view_option == 49 or _view_option == 70:
				pilot = PlayerPilot.new(seat)
			elif _is_arena_option():
				pilot = StickPilot.new(seat)
			_world.add_player(seat, pilot)
		if _view_option == 37 and _world.game.players.size() > 1:
			_show_model()
		if _is_arena_option():
			_arena_scene()
		if _view_option == 38:
			_watch_cube_tails()
		if _view_option == 35 and not _world.views[0].tracking:
			# The first player in the tracking view. The seventh argument: 0 sits still, 1 fires, 2 burns the afterburner.
			_world.views[0].use_tracking(true)
			if _burst_frame > 0:
				var shooter: Ship = _world.game.players[0]
				shooter.pilot = ForwardPilot.new()
				shooter.pilot.fire = _burst_frame == 1
				shooter.pilot.boost = _burst_frame == 2
				shooter.add_child(shooter.pilot)
		if _view_option == 36 and _world._minimap != null:
			# The map fills the screen, on black.
			_world._minimap_panel.position = Vector2.ZERO
			_world._minimap_panel.size = Vector2(root.size)
			_world._minimap_panel.color = Color.BLACK
			_world._minimap.size = Vector2(root.size)
		if _view_option == 8 and not _world.views[0].is_outside():
			_world._use_outside_view(_world.views[0], true)
		if _view_option == 1 and not _world.views[0].is_outside():
			_world._use_outside_view(_world.views[0], true)
		if _view_option == 2 and not _world.views[0].menu.is_open:
			_world._open_menu(_world.views[0])
			# The seventh argument, when given, is the item to select: its place in PlayerMenu.ITEMS.
			if OS.get_cmdline_user_args().size() > 6:
				_world.views[0].menu.selected = _burst_frame
				_world.views[0].menu._show_focus()
		if _view_option == 31 and not _world.views[0].menu.is_open:
			for view: PlayerView in _world.views:
				var seat: Seat = _world.game.seat_of(view.ship)
				if OS.get_cmdline_user_args().size() > 6:
					seat.pad.use_preset(PadLayout.PRESET_ORDER[_burst_frame])
				_world._open_menu(view)
				view.menu.show_page("controller")
		if _view_option in [63, 64, 67] and not _world.views[0].menu.is_open:
			_open_every_menu()
		if _view_option == 49:
			_point_menu_cursors()
		if _view_option == 60 and _world.views.size() > 1 and not _world.views[1].menu.is_open:
			_world._open_menu(_world.views[1])
		if _view_option == 70:
			_lock_on_a_bot()
		if _view_option == 10:
			# The bot sits close beside the first player, to the right, and the aura's blobs are printed.
			var first: Ship = _world.game.players[0]
			for ship in _world.game.ships:
				if not ship in _world.game.players:
					ship.position = first.position + first.basis.x * 12.0
			if _frames % 30 == 0:
				var aura: Aura = _world.views[0].hud.aura
				for key in aura._blobs:
					print("blob %s: strength %.2f, direction %s" % [key, aura._blobs[key]["strength"], aura._blobs[key]["direction"]])
		if _view_option == 12 and _frames == 12:
			# A drone explodes 8 m behind the first player, 0.2 seconds before the screenshot.
			var first: Ship = _world.game.players[0]
			Sounds.play_at("drone_explosion", first.position - first.forward() * 8.0, Vector3.ZERO, _world.views)
		if _view_option == 13 and _frames == 12:
			# The same, 8 m to the first player's right.
			var first: Ship = _world.game.players[0]
			Sounds.play_at("drone_explosion", first.position + first.basis.x * 8.0, Vector3.ZERO, _world.views)
		if _view_option == 26:
			_watch_diver()
		if _view_option == 27:
			_face_a_rock()
		if _view_option == 28 or _view_option == 29:
			_face_a_mover(_view_option - 28)
		if _view_option == 30:
			_look_in_the_mine()
		if _view_option == 72:
			_look_in_the_pretzel()
		if _view_option == 73:
			_look_at_the_pretzel()
		if _view_option == 16 and _world.game.players.size() >= 4:
			_demo()
		if _view_option == 17:
			_hue_wall_scene()
		if _view_option == 19 and not _world.game.players[0].pilot is ForwardPilot:
			var first: Ship = _world.game.players[0]
			var pilot := ForwardPilot.new()
			pilot.fire = true
			first.pilot = pilot
			first.add_child(pilot)
			first.basis = Basis.looking_at(Vector3.UP, Vector3.BACK)
			first.position = Vector3(8.0, Space.size.y / 4.0 - 100.0, -8.0)
			for i in _burst_frame:
				_world.views[0].next_view()
			_world.views[0].curve = _world.views[0].curve_target
		if _view_option in [20, 21, 22, 23, 24, 25]:
			if _view_option == 21 and not _world.views[0].tracking:
				_world.views[0].use_tracking(true)
			var distance := float(_burst_frame) if OS.get_cmdline_user_args().size() > 6 else 54.0
			for i in _world.game.players.size():
				var ship: Ship = _world.game.players[i]
				var angle := 0.35 + i * TAU / 4.0
				var up := 0.7 if _view_option == 23 else 0.12
				ship.position = Vector3(sin(angle), up, cos(angle)).normalized() * distance
				ship.basis = Basis.looking_at(ship.position if _view_option == 22 else -ship.position, Vector3.UP)
				ship.velocity = Vector3.ZERO
				ship.fall = Vector3.ZERO
				ship.mirrored = _view_option == 24
			if _view_option == 25 and _world.game.players.size() > 1:
				# Player 2 watches player 1 fall in, from the side.
				var falling: Ship = _world.game.players[0]
				var watcher: Ship = _world.game.players[1]
				var side := falling.position.cross(Vector3.UP).normalized()
				watcher.position = falling.position + side * 10.0
				watcher.basis = Basis.looking_at(falling.position - watcher.position, Vector3.UP)
		if _view_option == 18:
			# The first player fires with 10% power: the laser sputters.
			var first: Ship = _world.game.players[0]
			var pilot := ForwardPilot.new() if not first.pilot is ForwardPilot else first.pilot
			if not first.pilot is ForwardPilot:
				pilot.fire = true
				first.pilot = pilot
				first.add_child(pilot)
			first.power = 0.1
			first.velocity = Vector3.ZERO
		if _view_option in [11, 14] and _world.game.players.size() > 1:
			# The first two players circle each other at 18 m (see tests/circling.gd), both flying forward.
			# The bot goes far away, so that every blob comes from the other player.
			var first: Ship = _world.game.players[0]
			var second: Ship = _world.game.players[1]
			if _circle_plane == Basis():
				_circle_plane = first.basis
				_circle_centre = first.position
			for ship in _world.game.ships:
				if not ship in _world.game.players:
					# Halfway around the hoop: the short axes loop every 80 m, so only the long one gets it far away.
					ship.position = first.position + Vector3(0.0, Space.size.y / 2.0, 0.0)
			for ship: Ship in [first, second]:
				if not ship.pilot is ForwardPilot:
					ship.pilot = ForwardPilot.new()
					ship.pilot.boost = _view_option == 14 and ship == second
					ship.add_child(ship.pilot)
			Circling.place(first, second, _circle_centre, _circle_plane, _elapsed / (60.0 * Circling.LAP_TIME))
			if _elapsed % 20 == 0:
				var view: PlayerView = _world.views[0]
				var aura: Aura = view.hud.aura
				var key := "engine %d" % second.get_instance_id()
				var seen := Sounds.direction_on_screen(view, second.position)
				var shown := Aura.off_screen_share(seen, view.camera().fov, aura.size.aspect())
				print("lap %3d%%: player 2 from player 1's cockpit %s, glow %.2f, blob at %s" % [
					roundi(100.0 * _elapsed / (60.0 * Circling.LAP_TIME)) % 100, seen.normalized(), aura.strength_of(key) * shown,
					Aura.edge_point(seen, aura.size) if shown > 0.0 else "none (on screen)"])
		if _view_option == 9 and _world.game.players.size() > 1:
			# The second player sits just behind the first and looks the same way, to watch the flame.
			var first: Ship = _world.game.players[0]
			var second: Ship = _world.game.players[1]
			second.basis = first.basis
			second.position = first.position + first.basis.z * 9.0 + first.basis.y * 1.5
			second.velocity = first.velocity
		if _view_option in [5, 7, 8, 9, 15] and not _world.game.players[0].pilot is ForwardPilot:
			var ship: Ship = _world.game.players[0]
			ship.pilot = ForwardPilot.new()
			ship.pilot.boost = _view_option != 5
			if _view_option == 15:
				# A short burn, then firing: the power ring shows spent, borrowed, and shield parts.
				ship.pilot.boost_reads = 40
				ship.pilot.fire = true
			ship.add_child(ship.pilot)
		if _frames % 30 == 0:
			var engines := AudioServer.get_bus_index(Sounds.ENGINE_BUS)
			print("engines %.1f dB, everything %.1f dB" % [AudioServer.get_bus_peak_volume_left_db(engines, 0), AudioServer.get_bus_peak_volume_left_db(0, 0)])
		if _view_option == 6:
			for i in _world.views.size():
				var aura: Aura = _world.views[i].hud.aura
				var loud := 0.4 + 0.2 * i
				aura.hold("laser", Sounds.COLOURS["laser"], Vector3(100.0, 20.0, 0.0), loud, 1.0 / 60.0)
				aura.hold("explosion", Sounds.COLOURS["ship_explosion"], Vector3(120.0, 200.0, 0.0), loud, 1.0 / 60.0)
				aura.hold("engine", Sounds.COLOURS["engine"], Vector3(-6.0, -2.0, 0.0), 0.25, 1.0 / 60.0)
				aura.hold("engine 2", Sounds.COLOURS["engine"], Vector3(0.0, 0.0, 1.0), loud * 0.6, 1.0 / 60.0)
		if _view_option == 4 and _frames == 20:
			for body: Body in _world.game.bodies:
				if body is Drone and body.alive:
					body.health = 0.5
					_world.views[0].hud.note_hit(body)
	var now := Time.get_ticks_msec()
	_last_second.append(now)
	while _last_second[0] < now - 1000:
		_last_second.pop_front()
	_frames -= 1
	_elapsed += 1
	if _frames > 0:
		return false
	(_capture if _capture != null else root).get_texture().get_image().save_png(_file)
	print("saved %s, %d frames in the last second" % [_file, _last_second.size()])
	return true


## The start screen options: 3, 32, 33, 34, 37, 40 to 48, 57 to 59, 68, and 71.
func _set_up_intro() -> void:
	var args := OS.get_cmdline_user_args()
	var lobby := _intro.lobby
	var count := clampi(_burst_frame if args.size() > 6 else 2, 1, Screens.MOST_PLAYERS)
	if _view_option == 46:
		# Player 1 plays on a controller. Then the keyboard joins as player 2.
		lobby.set_choice(lobby.players[0].id, "device", 0)
		lobby.join_here(LobbyPlayer.KEYBOARD)
	elif _view_option != 59:
		lobby.set_choice(lobby.players[0].id, "device", LobbyPlayer.KEYBOARD)
	if _view_option == 3:
		_intro.open_credits()
	if _view_option == 32:
		# Players join, and customize their controls. Player 1 customizes only when they are alone.
		_join_players(count)
		for player in lobby.players.slice(1 if count > 1 else 0):
			_intro.open_customize(player.id)
	if _view_option == 33 or _view_option == 34:
		var first := lobby.players[0]
		_intro.open_customize(first.id)
		var page: ControlsPage = _intro.card_of(first.id)._page
		if _view_option == 33:
			# Player 1 changes forward / back: they pressed RT, and the page rings the buttons that finish the pair.
			page._show_tab(false)
			page._pad.at = "move"
			page._pad._picking = true
			page._pad._first = "rt"
		else:
			page._show_tab(true)
			page._keys.at = "fire"
			page._keys._picking = true
		page.show_layout()
	if _view_option == 37:
		lobby.set_choice(lobby.players[0].id, "ship_kind", ShipKinds.ORDER[-1])
	if (_view_option >= 40 and _view_option <= 46) or _view_option in [57, 58, 68]:
		_join_players(count)
		var rows: Array[String] = ["ship", "colour", "handicap", "vote"]
		for i in lobby.players.size():
			var player := lobby.players[i]
			lobby.set_choice(player.id, "ship_kind", ShipKinds.ORDER[i % ShipKinds.ORDER.size()])
			lobby.vote(player.id, [0, 1, 1, 2][i])
			if i == 3:
				lobby.set_choice(player.id, "handicap", 2)
			_intro._focus[player.id] = rows[i]
		if lobby.players.size() > 2:
			_intro.set_ready(lobby.players[2].id, true)
	if _view_option == 41:
		# The last player customizes, and is on Confirm, on the bar along the bottom of their card.
		lobby.set_shared(lobby.players[0].id, "rule", "lives")
		_intro.open_customize(lobby.players[-1].id)
		_intro.card_of(lobby.players[-1].id)._bar = "confirm"
	if _view_option == 42:
		lobby.set_shared(lobby.players[0].id, "rule", "kills")
		for player in lobby.players:
			_intro.set_ready(player.id, true)
	if _view_option == 43:
		for player in lobby.players:
			_intro._focus[player.id] = "credits"
		_intro._focus[lobby.players[0].id] = "start"
	if _view_option == 71:
		_show_router_answer(_burst_frame if args.size() > 6 else 0, args.size() > 8 and args[8] == "1")
	if _view_option == 44:
		var away := LobbyPlayer.new()
		away.on_this_machine = false
		away.machine = "Living room PC"
		away.ship_kind = ShipKinds.TRI_HUMP
		away.ready = true
		lobby.add_player(away)
		_intro.refresh()
		_intro.card_of(away.id).slow = true
	if _view_option == 45:
		var places: Array[String] = ["hazards", "bot_0", "bot_0", "start"]
		for i in lobby.players.size():
			_intro._focus[lobby.players[i].id] = places[i]
	if _view_option == 46:
		_intro._focus[lobby.players[1].id] = "change_device"
	if _view_option == 57:
		_intro._focus[lobby.players[1].id] = "change_device"
		_intro.start_change_device(lobby.players[1].id)
		if lobby.players.size() > 2:
			_intro.set_ready(lobby.players[2].id, false)
			_intro._focus[lobby.players[2].id] = "ready"
		if lobby.players.size() > 3:
			_intro._focus[lobby.players[3].id] = "drop_out"
	if _view_option == 58:
		Input.joy_connection_changed.emit(lobby.players[1].device, false)
	if _view_option == 68:
		# Player 1 picks Snake, as with a press, so its note shows.
		_intro._focus[lobby.players[0].id] = "snake"
		_intro.act(lobby.players[0].id, "snake", 1)
	if _view_option == 47 or _view_option == 48:
		_join_players(count)
		for i in lobby.players.size():
			lobby.set_choice(lobby.players[i].id, "ship_kind", ShipKinds.ORDER[i % ShipKinds.ORDER.size()])
	if _view_option == 48:
		_intro.open_customize(lobby.players[-1].id)
	_intro.refresh()


## Option 71: player 1 hosts by address, and the Host online card shows the answer of the tool's own router.
func _show_router_answer(answer: int, steam_build: bool) -> void:
	_intro.steam_in_build = steam_build
	_intro.start_steam = func() -> Object: return null
	# The words that SteamApp gives when Steam is not running. The card shows their first line.
	SteamApp.error = "Steam did not start. Is Steam running, with a player logged in?" if steam_build else ""
	_intro.asks_router = false
	_intro.act(_intro.lobby.players[0].id, "host", 0)
	if _intro.link == null:
		return
	var router := ShownRouter.new()
	router.answer = answer
	var opener := PortOpener.new(_intro.host_port, router)
	_intro.link.port_opener = opener
	if answer != 4:
		opener.start()
		var start := Time.get_ticks_msec()
		while not opener.poll() and Time.get_ticks_msec() - start < 1000:
			OS.delay_msec(5)
	_intro.refresh()


## Options 47 and 48: each player's cursor points at a place. See _set_up_intro() and MenuCursor.
func _point_cursors() -> void:
	var players := _intro.lobby.players
	if _view_option == 48:
		_point_cursor(players[-1].id, "fire", 0)
		return
	_point_cursor(players[0].id, "ship", 1)
	if players.size() > 1:
		_point_cursor(players[1].id, "bots_add", 0)
	if players.size() > 2:
		# Player 3 cycled to +, so their mote circles it. Their cursor is over player 1's card, where it finds nothing.
		_intro._focus[players[2].id] = "bots_add"
		_intro.cursor_of(players[2].id).point_at(_intro.card_of(players[0].id).get_global_rect().get_center())
	if players.size() > 3:
		_point_cursor(players[3].id, "start", 0)
	_intro.refresh()


## Puts a player's cursor on one of their targets on the start screen.
func _point_cursor(id: int, place: String, way: int) -> void:
	for each: Dictionary in _intro.targets_of(id):
		if each["place"] == place and each["way"] == way:
			_intro.cursor_of(id).point_at((each["rect"] as Rect2).get_center())
			return


## Options 63, 64, and 67: every player's menu is open, each on another item, or on a page. See the options at the top.
func _open_every_menu() -> void:
	var items := ["resume", "level", "controller", "bots"]
	if _view_option == 67:
		items = ["mode", "mode", "resume", "bots"] if Levels.is_top_down() else ["bots", "resume", "resume", "bots"]
	for i in _world.views.size():
		var view: PlayerView = _world.views[i]
		_world._open_menu(view)
		view.menu.selected = PlayerMenu.ITEMS.find(items[i])
		if items[i] == "level":
			# Black hole is picked, so the row says what to press to go there.
			view.menu.picked_level = _level_named("Black hole")
			_world._show_menu_items(view)
		if items[i] == "mode" and i == 1:
			# Classic is picked, so the row says what to press to start again in it.
			view.menu.picked_mode = 0
			_world._show_menu_items(view)
		view.menu._show_focus()
		if _view_option != 64:
			continue
		var seat: Seat = _world.game.seat_of(view.ship)
		if seat.with_keyboard:
			view.menu.show_page("keyboard")
			view.menu._key_page.at = "fire"
			view.menu._key_page._picking = _burst_frame == 1
			view.menu._key_page.show_layout()
		else:
			view.menu.show_page("controller")


## Option 49: every player's menu is open, with each player's cursor on an item. A cursor goes to its item first, so
## that a setting shows its < and >, and then to its arrow.
func _point_menu_cursors() -> void:
	var places := [["bots", -1], ["resume", 0], ["colour", 1], ["handicap", 0]]
	for i in _world.views.size():
		var view: PlayerView = _world.views[i]
		if not view.menu.is_open:
			_world._open_menu(view)
			continue
		var place: String = places[i][0]
		var way: int = places[i][1] if view.menu.place() == place else 0
		for each: Dictionary in view.menu.targets():
			if each["place"] == place and each["way"] == way:
				view.menu.cursor().point_at((each["rect"] as Rect2).get_center())
				break


## Players join the start screen, each on a controller that is not there, up to count.
func _join_players(count: int) -> void:
	while _intro.lobby.players.size() < count:
		_intro.lobby.join_here(10 + _intro.lobby.players.size())
	_intro.refresh()


func _is_arena_option() -> bool:
	return (_view_option >= 52 and _view_option <= 56) or _view_option in [61, 62, 64, 65, 66]


## A way on the plane, as the push of a stick: in the Strip, the sticks push ways on the screen. See TwinStickPilot.
static func _as_stick(way: Vector3) -> Vector3:
	if not Strip.active():
		return way
	var on_screen := Strip.to_screen(way)
	return Vector3(on_screen.x, 0.0, on_screen.y)


## Options 52 to 56, 61, and 62, in a top-down level: see the top of this file.
func _arena_scene() -> void:
	var players := _world.game.players
	for ship in players:
		if not ship.pilot is StickPilot:
			# Player 1 joins as the world starts, with their own sticks. The screenshot scripts them.
			var seat: Seat = _world.game.seat_of(ship)
			ship.pilot.queue_free()
			ship.pilot = StickPilot.new(seat)
			ship.add_child(ship.pilot)
	var first: Ship = players[0]
	var sticks: StickPilot = first.pilot
	# In the Gravity well, the ships go where the disc has room, clear of the hole's disk.
	var well := GravityWell.active()
	var radius := Space.ball_radius
	match _view_option:
		52:
			for i in players.size():
				var pilot: StickPilot = players[i].pilot
				var turn := _elapsed / 60.0 * 0.8 + i * PI / 2.0
				pilot.move = Vector3(cos(turn), 0.0, sin(turn)) * 0.7
				if well:
					# Around the hole, 65 m out: a slow circle of their own would take them into its disk.
					var out := players[i].position.normalized()
					pilot.move = (out.cross(Vector3.UP) + out * clampf((65.0 - players[i].position.length()) / 15.0, -1.0, 1.0)) * 0.7
				var nearest := INF
				for other: Ship in _world.game.ships:
					var way := Space.offset(players[i].position, other.position)
					if other != players[i] and other.alive and way.length() < nearest:
						nearest = way.length()
						pilot.aim = way.normalized()
		53:
			# Past the rock on the top edge, on its left.
			sticks.move = Vector3(1.0, 0.0, -0.6).normalized()
			sticks.boost = true
			_keep_bots_away(first)
		54:
			if _elapsed == 0:
				first.position = Vector3(radius * 0.45, 0.0, radius * 0.5) if well \
						else Vector3(Space.size.x * 0.2, 0.0, Space.size.z * 0.15)
				first.basis = Basis.looking_at(Vector3.RIGHT, Vector3.UP)
			sticks.move = Vector3.RIGHT
			sticks.aim = Vector3.RIGHT
			sticks.boost = true
			_keep_bots_away(first)
		56:
			var drone: Drone = _world.game._drones[0]
			if _frames > _burst_frame:
				drone.wander = 0.0
				drone.home = Vector3(radius - 12.0, 0.0, -10.0) if well \
						else Vector3(Space.size.x / 2.0 - 3.0, 0.0, -Space.size.z * 0.1)
				drone.position = drone.home
			elif _frames == _burst_frame:
				drone.take_damage(INF)
		61:
			# Between the middle rock and the top edge. Player 2's shots stop on the rock at the top edge.
			for i in players.size():
				var ship: Ship = players[i]
				var pilot: StickPilot = ship.pilot
				# In the Gravity well, near its top: player 2's shots stop at the wall.
				ship.position = Vector3((i - 1) * 20.0, 0.0, -(radius - 22.0) if well else -22.0)
				ship.velocity = Vector3.ZERO
				ship.basis = Basis.looking_at(Vector3.FORWARD, Vector3.UP)
				pilot.move = Vector3.FORWARD if i == 2 else Vector3.ZERO
				pilot.aim = Vector3.FORWARD * (1.0 if i == 1 else 0.5)
				pilot.boost = i == 2
				if i == 3:
					ship.power = 0.25
			_keep_bots_away(first)
		62:
			# Player 1 flies a cubes ship: see _init(). Its way is clear of the rocks, and in the Gravity well, of the hole's
			# disk.
			var tail_z := -66.0 if well else -14.0
			if _elapsed == 0:
				first.position = Vector3(-56.0 if well else -66.0, 0.0, tail_z)
				first.basis = Basis.looking_at(Vector3.RIGHT, Vector3.UP)
			sticks.move = Vector3.RIGHT
			sticks.boost = true
			for i in range(1, mini(players.size(), 3)):
				var ship: Ship = players[i]
				var pilot: StickPilot = ship.pilot
				ship.position = Vector3((-28.0 if well else -34.0) + (i - 1) * 18.0, 0.0, tail_z + 24.0)
				ship.velocity = Vector3.ZERO
				pilot.aim = Vector3.FORWARD
				ship.set_hue(fposmod(first.hue + (i - 1) * 0.5, 1.0))
			_keep_bots_away(first)
		64:
			for i in players.size():
				var ship: Ship = players[i]
				var pilot: StickPilot = ship.pilot
				if _elapsed == 0:
					# 75 m out, toward a point beside the hole: 55 degrees off the way to it.
					var out := Vector3.LEFT.rotated(Vector3.UP, TAU * i / players.size())
					ship.position = out * 75.0
					ship.basis = Basis.looking_at((-out).rotated(Vector3.UP, deg_to_rad(55.0)), Vector3.UP)
					ship.velocity = Vector3.ZERO
					ship.fall = Vector3.ZERO
				# The left stick follows the ship's way, so the pull bends the way around the hole.
				var moving := TopDown.flat(ship.velocity + ship.fall)
				pilot.move = moving.normalized() if moving.length() > 1.0 else ship.forward()
				pilot.boost = true
		65:
			if _elapsed == 0:
				_world.game.passing_wormhole.connect(func(ship: Ship) -> void:
					if ship == first:
						_frames = mini(_frames, _burst_frame))
			if _elapsed < 10:
				first.position = Vector3(-25.0, 0.0, 0.0)
				first.basis = Basis.looking_at(Vector3.RIGHT, Vector3.UP)
				first.velocity = Vector3.ZERO
				first.fall = Vector3.ZERO
			sticks.move = Vector3.RIGHT if first.position.x < 0.0 else Vector3.ZERO
			sticks.aim = Vector3.RIGHT * 0.5
			if players.size() > 1:
				var held: Ship = players[1]
				held.position = Vector3(0.0, 0.0, 12.0)
				held.basis = Basis.looking_at(Vector3.FORWARD, Vector3.UP)
				held.velocity = Vector3.ZERO
				held.fall = Vector3.ZERO
		66:
			# A Snake bot's brain sets each player's sticks: see SnakeBotPilot.
			for ship in players:
				if not _brains.has(ship):
					var made := SnakeBotPilot.new()
					made.targets = _world.game.ships
					made.skill = 0.75
					_brains[ship] = made
				var brain: SnakeBotPilot = _brains[ship]
				brain.read(ship)
				var pilot: StickPilot = ship.pilot
				pilot.move = _as_stick(brain._way)
				pilot.boost = brain._burn


## Option 70: a bot sits ahead of player 1, a little off the nose, and player 1 locks on it. The lock turns player
## 1's nose to it, and the lock mark shows around it.
func _lock_on_a_bot() -> void:
	var first: Ship = _world.game.players[0]
	var pilot: PlayerPilot = first.pilot
	for bot: Ship in _world.game.bots:
		if _elapsed < 2:
			bot.position = first.position + first.basis * Vector3(6.0, 3.0, -40.0)
			bot.basis = first.basis
		bot.velocity = first.velocity
	if _elapsed == 2:
		pilot.lock.target = LockOn.pick(first, _world.game)


## Keeps the bots on the far side of the level from a ship, so that the screenshot shows the ship's own ribbon. In the
## Gravity well, on the far side of the hole, near the wall.
func _keep_bots_away(ship: Ship) -> void:
	for bot: Ship in _world.game.bots:
		bot.position = Space.wrap(ship.position + Vector3(0.0, 0.0, Space.size.z / 2.0))
		if GravityWell.active():
			bot.position = -ship.position.normalized() * (Space.ball_radius - 10.0)
			bot.fall = Vector3.ZERO
		bot.velocity = Vector3.ZERO


## Option 37: the second player's ship sits still in front of the first player, in sunlight. The seventh argument
## turns it, and it tips a little toward the first player, so that its top shows too. The ninth argument is how far
## in front it is. The tenth argument, 1, shows its flame and its shield.
func _show_model() -> void:
	var args := OS.get_cmdline_user_args()
	var distance := float(args[8]) if args.size() > 8 else 5.0
	var first: Ship = _world.game.players[0]
	var model: Ship = _world.game.players[1]
	# The first player looks the way the sunlight goes, a little from the side, so the sun lights the faces it sees.
	var sunlight := -Basis.from_euler(Vector3(-0.9, 0.6, 0.0)).z
	first.basis = Basis.looking_at(sunlight.rotated(Vector3.UP, 0.4), Vector3.UP)
	first.velocity = Vector3.ZERO
	model.velocity = Vector3.ZERO
	model.fall = Vector3.ZERO
	model.position = first.position + first.forward() * distance
	if args.size() > 9 and args[9] == "1":
		# The glows: the flame burns at a fixed strength, and the shield shows.
		model.flame = 1.0
		model._flame_material.set_shader_parameter("strength", 1.5)
	else:
		# The shield's shell hides the model.
		model._shield_material.set_shader_parameter("strength", 0.0)
	var turn := Basis(Vector3.UP, deg_to_rad(180.0 + _burst_frame))
	model.basis = first.basis * Basis(Vector3.RIGHT, deg_to_rad(20.0)) * turn


## Option 38: cubes ships burn along the noodle, and the players watch the first one's cube tail. The screenshot waits
## until the ships have burned for the time that the eighth argument gives.
func _watch_cube_tails() -> void:
	var args := OS.get_cmdline_user_args()
	if _burners.is_empty():
		var count := int(args[8]) if args.size() > 8 else 1
		var kind := ShipKinds.ORDER[int(args[9])] if args.size() > 9 else ShipKinds.CUBES
		# Rows of 3 ships, spread evenly over the noodle's width and depth.
		var width := Space.size.x if Space.size.x > 0.0 else 80.0
		var rows := maxi(ceili(count / 3.0), 3)
		for i in count:
			var pilot := ForwardPilot.new()
			pilot.boost = true
			var hue := float(i) / count
			var at := Vector3(-(i % 3) * width / 3.0, -300.0, -floori(i / 3.0) * width / rows)
			var burner := _world.game._add_ship(at, Energy.colour(hue), hue, pilot, 1.0, kind)
			burner.basis = Basis.looking_at(Vector3.UP, Vector3.BACK)
			_burners.append(burner)
		_burn_started = _world.game.ribbons.time
		for i in _world.views.size():
			var view: PlayerView = _world.views[i]
			var place := (_burst_frame + i) % 6
			view.curve_target = 1.0 if place >= 2 else 0.0
			view.curve = view.curve_target
			if place >= 4 and not view.tracking:
				view.use_tracking(true)
	var burn_time := float(args[7]) if args.size() > 7 else 2.5
	if _world.game.ribbons.time - _burn_started < burn_time:
		_frames = maxi(_frames, 2)
	for burner in _burners:
		burner.power = 1.0
	var first := _burners[0]
	var along := first.forward()
	var side := first.basis.x
	var up := first.basis.y
	for i in _world.game.players.size():
		var watcher: Ship = _world.game.players[i]
		var place := (_burst_frame + i) % 6
		var looked_at := first.position
		match place:
			0, 2, 5:
				# Square to the tail, a little behind the ship, so that the tail runs across the picture.
				looked_at = first.position - along * (40.0 if place == 2 else 14.0)
				watcher.position = looked_at + side * (60.0 if place == 2 else 20.0)
			1, 4:
				watcher.position = first.position - along * 25.0 + up * 5.0
			3:
				watcher.position = first.position - along * 40.0 + up * 6.0
		watcher.basis = Basis.looking_at(looked_at - watcher.position, up)
		watcher.velocity = Vector3.ZERO
		watcher.fall = Vector3.ZERO


## The demo for 4 players. See option 16 at the top.
func _demo() -> void:
	var players := _world.game.players
	var first: Ship = players[0]
	if _circle_plane == Basis():
		_circle_plane = first.basis
		_circle_centre = first.position
		for ship in players:
			ship.pilot = ForwardPilot.new()
			ship.add_child(ship.pilot)
		# Player 3 starts above and behind the circle, flying toward it, and player 4 beside it and a little behind, looking the same way.
		players[2].basis = _circle_plane
		players[2].position = _circle_centre + _circle_plane.y * 22.0 + _circle_plane.z * 70.0
		players[2].pilot.boost = true
		players[3].basis = _circle_plane
		players[3].position = players[2].position - _circle_plane.x * 14.0 + _circle_plane.y * 2.0 + _circle_plane.z * 4.0
		for ship in players:
			ship.velocity = ship.forward() * 20.0
	for ship in _world.game.ships:
		if not ship in players:
			ship.position = _circle_centre + Vector3(0.0, Space.size.y / 2.0, 0.0)
	Circling.place(players[0], players[1], _circle_centre, _circle_plane, _elapsed / (60.0 * Circling.LAP_TIME))
	# Bursts of fire, in turn.
	players[0].pilot.fire = (_elapsed / 18) % 2 == 0
	players[1].pilot.fire = (_elapsed / 18) % 2 == 1


## Option 17: the first player faces a hue wall 30 m ahead, and a drone 14 m ahead, to the right, bursts 8 frames
## before the screenshot.
func _hue_wall_scene() -> void:
	var first: Ship = _world.game.players[0]
	first.pilot = Pilot.new()
	first.velocity = Vector3.ZERO
	first.basis = Basis.looking_at(Vector3.UP, Vector3.BACK)
	first.position = Vector3(8.0, Space.size.y / 4.0 - 30.0, -8.0)
	for ship in _world.game.ships:
		if not ship in _world.game.players:
			ship.position = first.position + Vector3(0.0, Space.size.y / 2.0, 0.0)
	var drone: Drone = _world.game._drones[0]
	if _frames > _burst_frame:
		drone.wander = 0.0
		drone.home = first.position + Vector3(9.0, 14.0, 4.0)
		drone.position = drone.home
	elif _frames == _burst_frame:
		drone.take_damage(INF)
	elif _frames == 1:
		print("bolts and shards in flight: %d" % _world.game.bolts.bolts.size())


## Keeps the first player beside the bot, 30 m off its line to the hole and a little above, looking at it. The player
## does not fall, and keeps its picture the right way round.
func _watch_diver() -> void:
	var first: Ship = _world.game.players[0]
	var bot: Ship = null
	for ship in _world.game.ships:
		if not ship in _world.game.players:
			bot = ship
	if bot == null or not bot.alive:
		return
	var to_hole := -bot.position.normalized() if bot.position.length() > 0.1 else Vector3.FORWARD
	var side := to_hole.cross(Vector3.UP)
	if side.length() < 0.1:
		side = to_hole.cross(Vector3.RIGHT)
	var eye := bot.position + side.normalized() * 30.0 + Vector3.UP * 6.0
	first.position = eye
	first.basis = Basis.looking_at(bot.position - eye, Vector3.UP)
	first.velocity = Vector3.ZERO
	first.fall = Vector3.ZERO
	first.mirrored = false
	first.health = 1.0  # the camera ship does not burn up in the disk


## Holds the first player 25 m from the surface of the nearest structure, facing it.
func _face_a_rock() -> void:
	var first: Ship = _world.game.players[0]
	var balls: Array[Vector4] = _world.game.structures.balls
	if balls.is_empty():
		return
	var nearest := balls[0]
	for ball in balls:
		if Space.offset(first.position, Vector3(ball.x, ball.y, ball.z)).length() < Space.offset(first.position, Vector3(nearest.x, nearest.y, nearest.z)).length():
			nearest = ball
	var way := Vector3(1.0, 0.3, 0.2).normalized()
	first.position = Space.wrap(Vector3(nearest.x, nearest.y, nearest.z) + way * (nearest.w + 25.0))
	first.basis = Basis.looking_at(-way, Vector3.UP)
	first.velocity = Vector3.ZERO


## Places to look from in the Mine, and what to look at: the hall, each pair of wormhole mouths, and the gallery.
const MINE_LOOKS := [
	[Vector3(45.0, 18.0, 45.0), Vector3(0.0, 0.0, 0.0)],
	[Vector3(-162.0, -30.0, 8.0), Vector3(-192.0, -35.0, 0.0)],
	[Vector3(0.0, 60.0, -168.0), Vector3(0.0, 112.0, -180.0)],
	[Vector3(180.0, 20.0, 70.0), Vector3(180.0, 10.0, -60.0)],
	[Vector3(12.0, -20.0, 150.0), Vector3(0.0, -64.0, 185.0)],
	# Near the mouths, which show the other end: the vault's amber mouth from 13 m, and the cistern's cyan one from 22 m.
	[Vector3(-179.0, -35.0, 2.0), Vector3(-192.0, -35.0, 0.0)],
	[Vector3(0.0, -48.0, 170.0), Vector3(0.0, -64.0, 185.0)],
]


## Holds the first player still at one of MINE_LOOKS, chosen by the seventh argument. Use level 1, Mine.
func _look_in_the_mine() -> void:
	var args := OS.get_cmdline_user_args()
	var look: Array = MINE_LOOKS[int(args[6]) if args.size() > 6 else 0]
	var first: Ship = _world.game.players[0]
	first.position = look[0]
	first.basis = Basis.looking_at(look[1] - look[0], Vector3.UP)
	first.velocity = Vector3.ZERO


## A place to look from in the Pretzel: [where the player is, what they look at, which way is up].
## 0: in the first leg of petal 0, along the tunnel, with the red strip overhead.
## 1: before tip 0, looking round the bend, where the strip blends from red into yellow.
## 2: in room 1, the yellow room, where petal 1 leaves it, looking across the room and down its spoke to the core.
## 3: in the core, looking out of spoke 1 to room 1.
func _pretzel_look(number: int) -> Array[Vector3]:
	match number:
		0, 1:
			var t := 0.1 if number == 0 else 0.41
			var ahead := 0.08 if number == 0 else 0.07
			var on := Pretzel.ring_point(t)
			var way := Pretzel.ring_way(t)
			var out := (on - way * on.dot(way)).normalized()
			return [on - out * 4.0, Pretzel.ring_point(t + ahead), out]
		2:
			var t := 1.0 + 17.0 / Pretzel.petal_length()
			var on := Pretzel.ring_point(t)
			var way := Pretzel.ring_way(t)
			var out := (on - way * on.dot(way)).normalized()
			return [on + out * 3.0, Pretzel.room_centre(1) * 0.7, out]
		_:
			var room := Pretzel.room_centre(1)
			return [-room.normalized() * 12.0, room, Pretzel.ring_way(1.01).cross(Pretzel.ring_way(0.99)).normalized()]


## Holds the first player still at one of the places of _pretzel_look(), chosen by the seventh argument. Use level 6,
## Pretzel.
func _look_in_the_pretzel() -> void:
	var args := OS.get_cmdline_user_args()
	var look := _pretzel_look(int(args[6]) if args.size() > 6 else 0)
	var first: Ship = _world.game.players[0]
	first.position = look[0]
	first.basis = Basis.looking_at(look[1] - look[0], look[2])
	first.velocity = Vector3.ZERO


## The Pretzel's walls, drawn from outside for option 73.
var _pretzel_outside: MeshInstance3D


## Holds the first player still far outside the Pretzel, looking at its middle, and draws the outside of the walls:
## the faces that look into the rock. Then the tunnels show as solid tubes. Use level 6, Pretzel.
func _look_at_the_pretzel() -> void:
	if _pretzel_outside == null:
		# The strip goes into the points' own colours, which is good enough from far away.
		var arrays := Pretzel.rock().surface_get_arrays(0)
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var strips: PackedByteArray = arrays[Mesh.ARRAY_CUSTOM0]
		for n in colours.size():
			var added := Color(strips[4 * n], strips[4 * n + 1], strips[4 * n + 2], 0.0) / 255.0
			colours[n] += added * Pretzel.strip_share(strips[4 * n + 3] / 255.0)
		arrays[Mesh.ARRAY_COLOR] = colours
		arrays[Mesh.ARRAY_CUSTOM0] = null
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_pretzel_outside = MeshInstance3D.new()
		_pretzel_outside.mesh = mesh
		var look := StandardMaterial3D.new()
		look.vertex_color_use_as_albedo = true
		look.cull_mode = BaseMaterial3D.CULL_FRONT
		_pretzel_outside.material_override = look
		_pretzel_outside.layers = 0xFFFFF
		_world.add_child(_pretzel_outside)
		var light := DirectionalLight3D.new()
		light.layers = 0xFFFFF
		light.rotation = Vector3(-0.8, 0.7, 0.0)
		light.light_energy = 1.2
		_world.add_child(light)
	var args := OS.get_cmdline_user_args()
	var sides: Array[Vector3] = [Vector3(1.0, -1.0, 1.0), Vector3(0.0, 0.0, 1.0), Vector3(0.8, 0.9, 0.35)]
	var way := sides[int(args[6]) if args.size() > 6 else 0].normalized()
	var first: Ship = _world.game.players[0]
	first.position = way * 340.0
	first.basis = Basis.looking_at(-way, Vector3.UP if absf(way.y) < 0.9 else Vector3.BACK)
	first.velocity = Vector3.ZERO


## Holds the first player 90 m from a structure that moves, a little off its axis, facing it.
func _face_a_mover(number: int) -> void:
	var movers: Array[Node3D] = _world.game.structures.movers
	if number >= movers.size():
		return
	var first: Ship = _world.game.players[0]
	var mover := movers[number]
	var tunnel := int(OS.get_cmdline_user_args()[6]) if OS.get_cmdline_user_args().size() > 6 else 0
	var way := (mover.basis * Vector3(0.25, 0.3, 1.0)).normalized() * (1.0 if tunnel != 3 else -1.0)
	if tunnel < 2:
		# Look into the tunnel, from in front of its mouth.
		var kind: Dictionary = Game.ORBITERS[number]
		way = (mover.basis * kind.tunnels[tunnel][0]).normalized()
	first.position = mover.position + way * (60.0 if tunnel < 2 else 90.0)
	first.basis = Basis.looking_at(-way, Vector3.UP)
	first.velocity = Vector3.ZERO
