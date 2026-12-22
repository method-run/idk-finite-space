extends SceneTree
## Times the frames of 4 views with many ships, and each part of the work in them. It runs windowed, with vsync off,
## so that the times are of the work itself and not held at the screen's rate. Run from the repository root:
##   sh scripts/godot.sh --path game -s tools/frame_timing.gd -- [kind] [burn] [frames] [ships] [level]
## - kind: the ships' kind, by its name in ShipKinds, such as wedge or cubes, or by its place in ShipKinds.ORDER: the
##   first kind in ShipKinds.ORDER if not given.
## - burn: 1 if the ships burn the afterburner, 0 if not: 1 if not given. Their power runs out and comes back, as in play.
## - frames: how many frames to time: 900 if not given.
## - ships: how many ships fly: 12 if not given.
## - level: the level's number in Levels.ALL: 0 if not given, the Noodleverse. In a top-down level, such as the Arena,
##   the 4 players fly in circles and burn the afterburner, 4 bots at the hardest difficulty fight everyone, and 6 drones
##   float. No other ships fly there, and the one shared view shows it all. See TopDownView.
## The ships fly side by side along the noodle. The 4 players watch the first ship: from its side, 20 m off, in the
## flat view; from behind and above, in the flat view; from its side, 60 m off, in the curved view; and from behind, in
## the curved view. The players fly the wedge, which costs little to draw, so that the kind of the ships alone changes
## the cost. The timing starts after the ships have flown for WARM_UP seconds.
##
## The tool runs the world's work itself, as World runs it, with a timer on each part. It works with the world as it
## was before the views and the ribbons' drawing moved to once a frame, too, so that one tool times both: it then times
## them in each step.
## With LOGFILE set, it writes one line for each frame: its time, its steps, the time of its steps, and the time of the
## views, of the sounds, and of the GPU, in ms, then the views' draw calls and triangles.

## Seconds that the ships fly before the timing starts.
const WARM_UP := 6.0
## The parts of the views' work. They are timed in each step before the views moved to once a frame.
const VIEW_PARTS: Array[String] = ["views: cameras and copies", "views: HUD", "views: aim reach", "views: aim", "views: map"]

var _kind := ShipKinds.ORDER[0]
var _burn := true
var _frames := 900
var _count := 12
var _world: World
## True when the world shows its views once a frame. See World._show_steps().
var _once_a_frame := false
var _ships: Array[Ship] = []
var _started_at := 0.0
var _done := false

var _last_tick := 0
var _last_physics := 0
## The time of each part in this frame, by name, in microseconds, and of the steps as a whole.
var _frame_parts := {}
var _frame_physics := 0
## The logs, one entry for each timed frame.
var _times := PackedFloat64Array()
var _steps := PackedInt32Array()
var _physics := PackedFloat64Array()
var _gpu := PackedFloat64Array()
## The draw calls and the triangles of the views in each frame.
var _draws := PackedFloat64Array()
var _primitives := PackedFloat64Array()
var _parts: Array[Dictionary] = []
## Each part of a step: its total time and its most in one step, over the steps after the warm-up, and its time in
## this step.
var _step_total := {}
var _step_most := {}
var _this_step := {}
var _timed_steps := 0
## True in a step after the warm-up, until the last frame is timed.
var _timing_step := false


## Flies straight ahead, with or without the afterburner.
class ForwardPilot:
	extends Pilot

	var boost := false
	## How hard the pilot turns left, from 0 to 1.
	var turn := 0.0

	func read(_ship: Ship) -> ShipCommand:
		var command := ShipCommand.new()
		command.thrust.z = -1.0
		command.boost = boost
		command.turn.y = turn
		return command


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_kind = ShipKinds.ORDER[int(args[0])] if args[0].is_valid_int() else args[0]
	_burn = args.size() <= 1 or args[1] != "0"
	_frames = int(args[2]) if args.size() > 2 else 900
	_count = int(args[3]) if args.size() > 3 else 12
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Levels.current = int(args[4]) if args.size() > 4 else 0
	if Levels.is_top_down():
		Setup.bots = 4
		Setup.bots_fight = true
		Setup.difficulty = Setup.DIFFICULTIES.size() - 1
		Setup.drones = 6
	# The world makes the first player's seat. It flies the wedge, as the other players do.
	Seat.ensure_first()
	Seat.all[0].ship_kind = ShipKinds.WEDGE
	_world = load("res://world.tscn").instantiate()
	root.add_child(_world)


func _process(_delta: float) -> bool:
	var tick := Time.get_ticks_usec()
	var frame_ms := (tick - _last_tick) / 1000.0
	_last_tick = tick
	var physics := Engine.get_physics_frames()
	var steps := physics - _last_physics
	_last_physics = physics
	if _ships.is_empty():
		_start()
		return false
	var game := _world.game
	if not _done and game.ribbons.time - _started_at >= WARM_UP:
		_log(frame_ms, steps)
	_frame_parts.clear()
	_frame_physics = 0
	_watch()
	if _once_a_frame:
		_show_steps_timed()
	if _done:
		_report()
		return true
	return false


## Adds the players and the ships, and starts to time the world's work.
func _start() -> void:
	while _world.game.players.size() < 4:
		var seat := Seat.join(-1)
		seat.ship_kind = ShipKinds.WEDGE
		_world.add_player(seat, Pilot.new())
	_once_a_frame = _world.has_method(&"_show_steps")
	# The tool runs the world's work itself, with timers.
	_world.set_physics_process(false)
	if _once_a_frame:
		_world.set_process(false)
	for view: PlayerView in _world.views:
		RenderingServer.viewport_set_measure_render_time(view._viewport.get_viewport_rid(), true)
	if _world._top_down != null:
		_start_top_down()
		return
	# Rows of 3 ships, spread evenly over the noodle's width and depth.
	var width := Space.size.x
	var rows := maxi(ceili(_count / 3.0), 3)
	for i in _count:
		var pilot := ForwardPilot.new()
		pilot.boost = _burn
		var hue := float(i) / _count
		var at := Vector3(-(i % 3) * width / 3.0, -300.0, -floori(i / 3.0) * width / rows)
		var ship := _world.game._add_ship(at, Energy.colour(hue), hue, pilot, 1.0, _kind)
		ship.basis = Basis.looking_at(Vector3.UP, Vector3.BACK)
		_ships.append(ship)
	_started_at = _world.game.ribbons.time
	for i in _world.views.size():
		var view: PlayerView = _world.views[i]
		view.curve_target = 1.0 if i >= 2 else 0.0
		view.curve = view.curve_target
	print("Frame timing: %d %s ships, %s, %d frames; views %s" % [_count, _kind, "burning" if _burn else "no afterburner",
			_frames, "once a frame" if _once_a_frame else "in each step"])


## In a top-down level: each player flies in a circle of their own and burns the afterburner. The bots and the drones
## are the level's own.
func _start_top_down() -> void:
	RenderingServer.viewport_set_measure_render_time(_world._top_down._viewport.get_viewport_rid(), true)
	for i in _world.game.players.size():
		var ship: Ship = _world.game.players[i]
		var pilot := ForwardPilot.new()
		pilot.boost = _burn
		pilot.turn = 0.25 + 0.1 * i
		ship.pilot.queue_free()
		ship.pilot = pilot
		ship.add_child(pilot)
		_ships.append(ship)
	_started_at = _world.game.ribbons.time
	print("Frame timing: the top-down level, 4 players %s, %d bots, %d drones, %d frames" % [
			"burning" if _burn else "with no afterburner", _world.game.bots.size(), _world.game.drones().size(), _frames])


## Holds each player still at their place to watch the first ship.
func _watch() -> void:
	if _world._top_down != null:
		return
	var first := _ships[0]
	var along := first.forward()
	var side := first.basis.x
	var up := first.basis.y
	for i in _world.game.players.size():
		var watcher: Ship = _world.game.players[i]
		var looked_at := first.position
		match i % 4:
			0, 2:
				# Square to the ship's way, a little behind it.
				looked_at = first.position - along * (40.0 if i % 4 == 2 else 14.0)
				watcher.position = looked_at + side * (60.0 if i % 4 == 2 else 20.0)
			1:
				watcher.position = first.position - along * 25.0 + up * 5.0
			3:
				watcher.position = first.position - along * 40.0 + up * 6.0
		watcher.basis = Basis.looking_at(looked_at - watcher.position, up)
		watcher.velocity = Vector3.ZERO
		watcher.fall = Vector3.ZERO


func _log(frame_ms: float, steps: int) -> void:
	var gpu := 0.0
	var draws := 0
	var primitives := 0
	var viewports: Array[RID] = []
	for view: PlayerView in _world.views:
		viewports.append(view._viewport.get_viewport_rid())
	if _world._top_down != null:
		viewports.append(_world._top_down._viewport.get_viewport_rid())
	for viewport in viewports:
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
		draws += RenderingServer.viewport_get_render_info(viewport, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
				RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		primitives += RenderingServer.viewport_get_render_info(viewport, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
				RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
	_times.append(frame_ms)
	_steps.append(steps)
	_physics.append(_frame_physics / 1000.0)
	_gpu.append(gpu)
	_draws.append(draws)
	_primitives.append(primitives)
	_parts.append(_frame_parts.duplicate())
	_done = _times.size() >= _frames


## Adds the time since since to a part, and returns the time now.
func _add(part: String, since: int, in_step := false) -> int:
	var now := Time.get_ticks_usec()
	var spent := now - since
	_frame_parts[part] = _frame_parts.get(part, 0) + spent
	if in_step and _timing_step:
		_this_step[part] = _this_step.get(part, 0) + spent
	return now


## A step of the world, as World._physics_process() and Game.step() take it, with a timer on each part.
func _physics_process(delta: float) -> bool:
	if _ships.is_empty():
		return false
	var game := _world.game
	_timing_step = not _done and game.ribbons.time - _started_at >= WARM_UP
	if _timing_step:
		_timed_steps += 1
	var start := Time.get_ticks_usec()
	var was_paused := game.paused
	game.paused = World.should_pause(_world.menus_open(), game.players.size(), _world.views[0].menu.is_open)
	if game.paused and not was_paused:
		Sounds.stop_engines()
	if not game.paused:
		_step_timed(game, delta)
	var t := Time.get_ticks_usec()
	if _once_a_frame:
		_world.call(&"_steer_views", delta)
		_world.set(&"_unshown_time", _world.get(&"_unshown_time") + delta)
	else:
		if not game.paused:
			Sounds.update_engines(game.ships, _world.views, delta)
		t = _add("sounds", t, true)
		t = _views_timed(game, delta, true)
	_frame_physics += Time.get_ticks_usec() - start
	for part: String in _this_step:
		_step_total[part] = _step_total.get(part, 0) + _this_step[part]
		_step_most[part] = maxi(_step_most.get(part, 0), _this_step[part])
	_this_step.clear()
	return false


## Game.step(), with a timer on each part.
func _step_timed(game: Game, delta: float) -> void:
	var t := Time.get_ticks_usec()
	game.step_number += 1
	game._clock += delta
	game._move_orbiters()
	for ship in game.ships:
		ship.command = ship.pilot.read(ship)
		if game.online:
			ship.command.round_for_message()
	t = _add("pilots", t, true)
	for body in game.bodies:
		game.structures.push_out(body)
		if body is Ship:
			Game.set_frame(body, game.structures)
		var before := body.position
		body.step(delta)
		body.position = Space.wrap(body.position)
		if Space.planar and body is Ship:
			TopDown.hold_on_plane(body)
		game._crash(body, game.structures.hold_out(body, before))
		Game.hold_in_ball(body)
		game._pass_through_hole(body)
		if game.interior != null and body is Ship and body.alive and game.interior.pass_through(body):
			game.ribbons.cut(body)
		game._burn_in_disk(body, delta)
		body.motion = Space.offset(before, body.position) / delta if body.alive else Vector3.ZERO
		if body.motion.length() > Game.MOST_MOTION:
			body.motion = Vector3.ZERO
		body.show_motion()
	t = _add("bodies", t, true)
	for drone in game._drones:
		drone.sense(game.ships, delta, not game.follows_host)
		for ship in game.ships:
			Drone.bump(ship, drone)
	t = _add("drones", t, true)
	game.ribbons.step(delta, game.ships, game.bodies)
	t = _add("ribbons", t, true)
	game.hue_walls.step(delta, game.ships)
	t = _add("hue walls", t, true)
	for ship in game.ships:
		game._fire(ship, delta)
	t = _add("fire", t, true)
	game.bolts.step(delta, game._bodies_for_bolts(), [game.ribbons, game.hue_walls], game.structures, game._bodies_for_shards())
	t = _add("bolts", t, true)
	var in_flight := game.bolts.in_flight()
	for ship in game.ships:
		ship.bolts_in_flight = in_flight.get(ship, 0)
		ship.update_shield()
		ship.history.record(game.step_number, ship)
	t = _add("shields", t, true)


## Once a frame, World._show_steps(), with a timer on each part.
func _show_steps_timed() -> void:
	var time: float = _world.get(&"_unshown_time")
	if time <= 0.0:
		return
	_world.set(&"_unshown_time", 0.0)
	var game := _world.game
	var t := Time.get_ticks_usec()
	if game.ribbons.drawn_by_caller:
		game.ribbons.redraw()
	t = _add("ribbons: drawing", t)
	if not game.paused:
		Sounds.update_engines(game.ships, _world.views, time)
	t = _add("sounds", t)
	_views_timed(game, time, false)


## The views' work, with a timer on each part: World._draw_views(), and before it was apart, World._show_views().
func _views_timed(game: Game, delta: float, in_step: bool) -> int:
	var t := Time.get_ticks_usec()
	if _world._top_down != null:
		# One shared view, and each player's HUD: World._draw_views() as it is.
		_world._draw_views(delta)
		return _add(VIEW_PARTS[0], t, in_step)
	var open_menus := _world.menus_open()
	for view in _world.views:
		if in_step:
			_world._circle_while_paused(view, delta)
		view.update(0.0 if game.paused else delta)
		t = _add(VIEW_PARTS[0], t, in_step)
		view.hud.show_status(view.ship, game.seat_of(view.ship), _world._pause_text(open_menus) + _world._where_text(view),
				game.match_state.status(view.ship))
		view.hud.show_hit_bars(delta, view.camera(), view.ship.position, view.curve)
		t = _add(VIEW_PARTS[1], t, in_step)
		var reach := game.aim_reach(view.ship)
		t = _add(VIEW_PARTS[2], t, in_step)
		view.hud.show_aim(view.camera(), view.ship, view.curve, not view.is_outside() and not view.circling, view.tracking, reach)
		if view.circling:
			view.hud.reticle.visible = false
		if in_step:
			var pilot := _world._view_pilot(view)
			if pilot != null:
				pilot.menu_open = view.menu.is_open
		view.hud.visible = not view.menu.is_open
		if view.menu.is_open:
			_world._show_menu_items(view)
		t = _add(VIEW_PARTS[3], t, in_step)
	if _world._minimap != null:
		_world._minimap.show_ships(game.ships, game.players)
	t = _add(VIEW_PARTS[4], t, in_step)
	return t


func _sorted(values: PackedFloat64Array) -> PackedFloat64Array:
	var sorted := values.duplicate()
	sorted.sort()
	return sorted


func _report() -> void:
	var n := _times.size()
	var times := _sorted(_times)
	var over_16 := 0
	var over_33 := 0
	var steps := 0
	for i in n:
		over_16 += 1 if _times[i] > 1000.0 / 60.0 else 0
		over_33 += 1 if _times[i] > 100.0 / 3.0 else 0
		steps += _steps[i]
	var physics := _sorted(_physics)
	var gpu := _sorted(_gpu)
	print("FRAMES %d: median %.2f ms, p95 %.2f, p99 %.2f, worst %.2f; over 16.7 ms: %d, over 33 ms: %d; steps a frame %.2f" % [
			n, times[n / 2], times[int(n * 0.95)], times[int(n * 0.99)], times[n - 1], over_16, over_33, float(steps) / n])
	print("PHYSICS a frame: median %.2f ms, p95 %.2f, worst %.2f; GPU of the 4 views: median %.2f ms, p95 %.2f" % [
			physics[n / 2], physics[int(n * 0.95)], physics[n - 1], gpu[n / 2], gpu[int(n * 0.95)]])
	print("DRAWN in the views a frame: median %d draw calls, %d triangles" % [_sorted(_draws)[n / 2], _sorted(_primitives)[n / 2]])
	# Each part's mean time in a frame, and its most in one frame.
	var totals := {}
	var most := {}
	for parts: Dictionary in _parts:
		var views := 0
		for part: String in parts:
			totals[part] = totals.get(part, 0) + parts[part]
			most[part] = maxi(most.get(part, 0), parts[part])
			if part in VIEW_PARTS:
				views += parts[part]
		totals["views"] = totals.get("views", 0) + views
		most["views"] = maxi(most.get("views", 0), views)
	var names := totals.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return totals[a] > totals[b])
	var line := "PARTS a frame, mean / most ms:"
	for part: String in names:
		line += " %s %.2f / %.1f," % [part, totals[part] / 1000.0 / n, most[part] / 1000.0]
	print(line)
	names = _step_total.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return _step_total[a] > _step_total[b])
	line = "PARTS a step, over %d steps, mean / most ms:" % _timed_steps
	for part: String in names:
		line += " %s %.2f / %.1f," % [part, _step_total[part] / 1000.0 / maxi(_timed_steps, 1), _step_most[part] / 1000.0]
	print(line)
	var path := OS.get_environment("LOGFILE")
	if path == "":
		return
	var lines := PackedStringArray()
	for i in n:
		var views := 0
		for part: String in VIEW_PARTS:
			views += _parts[i].get(part, 0)
		lines.append("%.3f %d %.3f %.3f %.3f %.3f %d %d" % [_times[i], _steps[i], _physics[i], views / 1000.0,
				_parts[i].get("sounds", 0) / 1000.0, _gpu[i], _draws[i], _primitives[i]])
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
