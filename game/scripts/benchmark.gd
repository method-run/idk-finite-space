class_name Benchmark
extends Node
## Times the game with the black hole in view, for 4 players. Start the game with the user argument "benchmark":
##   finite-space.x86_64 -- benchmark
## Add "no-hole" to time the same view without the black hole.
## Add "level=N" to time level N of Levels.ALL instead, counted from 0.
## Add "screen=1920x1080" to draw the 3D pictures with as many pixels as a screen of that size, as on a TV.
## It scales each view's 3D picture up, so that it works when the window can not be that big.
## It opens the level with the black hole, adds 4 players who face the hole from 30 m, waits for things to settle,
## then counts frames for MEASURE_SECONDS. It prints the result, saves it to user://benchmark.txt, and quits.

const SETTLE_SECONDS := 3.0
const MEASURE_SECONDS := 10.0
const DISTANCE := 30.0

var _world: World
var _elapsed := 0.0
var _frames := 0
var _slowest := 0.0


## True if the game was started to run the benchmark.
static func wanted() -> bool:
	return "benchmark" in OS.get_cmdline_user_args()


## The level that the benchmark runs in: the 3D black hole level. The top-down Gravity well has a black hole too, but
## it draws no 3D hole.
static func level() -> int:
	for i in Levels.ALL.size():
		if Levels.ALL[i].get("black_hole", false) and not Levels.ALL[i].get("top_down", false):
			return i
	return 0


## Starts the benchmark from the start screen.
static func start(tree: SceneTree) -> void:
	var args := OS.get_cmdline_user_args()
	Levels.current = level()
	for arg in args:
		if arg.begins_with("level="):
			Levels.current = clampi(arg.trim_prefix("level=").to_int(), 0, Levels.ALL.size() - 1)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	tree.change_scene_to_file("res://world.tscn")
	tree.root.add_child.call_deferred(Benchmark.new())


func _process(delta: float) -> void:
	_world = get_tree().current_scene as World
	if _world == null or _world.game.players.is_empty():
		return
	while _world.game.players.size() < Screens.MOST_PLAYERS:
		_world.add_player(Seat.join(-1), Pilot.new())
	for i in _world.game.players.size():
		var ship := _world.game.players[i]
		var angle := 0.35 + i * TAU / _world.game.players.size()
		ship.position = Vector3(sin(angle), 0.12, cos(angle)).normalized() * DISTANCE
		ship.basis = Basis.looking_at(-ship.position, Vector3.UP)
		ship.velocity = Vector3.ZERO
	_elapsed += delta
	if _elapsed < SETTLE_SECONDS:
		_scale_views()
		return
	_frames += 1
	_slowest = maxf(_slowest, delta)
	if _elapsed < SETTLE_SECONDS + MEASURE_SECONDS:
		return
	var size := get_viewport().get_visible_rect().size
	var report := "%d players at %dx%d%s: %.1f frames a second, %.1f ms a frame on average, slowest %.1f ms" % [
		_world.game.players.size(), size.x, size.y, _screen_text(), _frames / MEASURE_SECONDS, 1000.0 * MEASURE_SECONDS / _frames, 1000.0 * _slowest]
	print(report)
	print("In the last frame: %d draw calls, %d objects, %d primitives" % [
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	var file := FileAccess.open("user://benchmark.txt", FileAccess.WRITE)
	if file != null:
		file.store_line(report)
	get_tree().quit()


## Scales each player's 3D picture to the "screen=WxH" argument, if there is one.
func _scale_views() -> void:
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("screen="):
			continue
		var wanted := arg.trim_prefix("screen=").split("x")
		var screen := get_viewport().get_visible_rect().size
		var scale := sqrt(wanted[0].to_float() * wanted[1].to_float() / (screen.x * screen.y))
		for view in _world.views:
			for child in view.get_children():
				if child is SubViewport:
					child.scaling_3d_scale = scale


## The words for the report about the "screen=WxH" argument, if there is one.
func _screen_text() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("screen="):
			return " (3D drawn as on a %s screen)" % arg.trim_prefix("screen=")
	return ""
