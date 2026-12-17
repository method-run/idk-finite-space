class_name Benchmark
extends Node
## Times the game with the black hole in view, for 4 players. Start the game with the user argument "benchmark":
##   finite-space.x86_64 -- benchmark
## Add "no-hole" to time the same view without the black hole.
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


## Starts the benchmark from the start screen.
static func start(tree: SceneTree) -> void:
	for i in Levels.ALL.size():
		if Levels.ALL[i].get("black_hole", false):
			Levels.current = i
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
		return
	_frames += 1
	_slowest = maxf(_slowest, delta)
	if _elapsed < SETTLE_SECONDS + MEASURE_SECONDS:
		return
	var size := get_viewport().get_visible_rect().size
	var report := "%d players at %dx%d: %.1f frames a second, %.1f ms a frame on average, slowest %.1f ms" % [
		_world.game.players.size(), size.x, size.y, _frames / MEASURE_SECONDS, 1000.0 * MEASURE_SECONDS / _frames, 1000.0 * _slowest]
	print(report)
	var file := FileAccess.open("user://benchmark.txt", FileAccess.WRITE)
	if file != null:
		file.store_line(report)
	get_tree().quit()
