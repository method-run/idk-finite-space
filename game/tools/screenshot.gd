extends SceneTree
## Starts the game, adds players, waits, and saves a screenshot. Godot draws it itself,
## so the computer does not ask for permission to record the screen.
##
## Run from the repository root:
##   sh scripts/godot.sh --path game -s tools/screenshot.gd -- <file.png> [players] [stacked] [level] [frames] [outside]
## outside: 1 shows the first player's outside view. players: 1 to 4. stacked: 1 for stacked, 0 for side by side. level: the number in Levels.ALL.
## It also prints the frame rate over the last second, with vsync off, so that the number is not held at the screen's rate.

var _file := ""
var _frames := 90
var _players := 1
var _outside := false
var _world: World
var _last_second: Array[int] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	_file = args[0] if args.size() > 0 else "user://screenshot.png"
	_players = int(args[1]) if args.size() > 1 else 1
	var stacked := args.size() > 2 and args[2] == "1"
	Levels.current = int(args[3]) if args.size() > 3 else 0
	_frames = int(args[4]) if args.size() > 4 else 90
	_outside = args.size() > 5 and args[5] == "1"
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_world = load("res://main.tscn").instantiate()
	_world.side_by_side = not stacked
	root.add_child(_world)


func _process(_delta: float) -> bool:
	# The world is ready only once the tree runs, so the players join on the first frame.
	while _world.players.size() < _players:
		_world.add_player(Pilot.new())
	if _outside and not _world.views[0].is_outside():
		_world._use_outside_view(_world.views[0], true)
	var now := Time.get_ticks_msec()
	_last_second.append(now)
	while _last_second[0] < now - 1000:
		_last_second.pop_front()
	_frames -= 1
	if _frames > 0:
		return false
	root.get_texture().get_image().save_png(_file)
	print("saved %s, %d frames in the last second" % [_file, _last_second.size()])
	return true
