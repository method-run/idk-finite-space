extends SceneTree
## Checks the wait to get ready at the start of a level: the rule of steady frames, and an offline level that stands
## still behind its dark screen until its frames are steady.
## Run from the repository root: npm test

var _failures := 0


func _init() -> void:
	_check_rule()
	await _check_world()
	World.waits_to_get_ready = null
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


func _check_rule() -> void:
	var waiting := GettingReady.new(0.0)
	var now := 0.0
	for i in GettingReady.STEADY_FRAMES - 1:
		now += 16.0
		waiting.frame(now)
	_check(not waiting.ready, "fewer steady frames than STEADY_FRAMES are not enough")
	now += 500.0
	waiting.frame(now)
	now += 16.0
	waiting.frame(now)
	_check(not waiting.ready, "a long frame starts the count again")
	for i in GettingReady.STEADY_FRAMES - 1:
		now += 16.0
		waiting.frame(now)
	_check(waiting.ready, "STEADY_FRAMES steady frames in a row make the level ready")

	var slow := GettingReady.new(0.0)
	now = 0.0
	while now < GettingReady.LONGEST_MSEC - 100.0:
		now += 100.0
		slow.frame(now)
	_check(not slow.ready, "slow frames keep the level waiting")
	now += 200.0
	_check(slow.frame(now), "but not past LONGEST_MSEC")


func _check_world() -> void:
	World.waits_to_get_ready = true
	Seat.all.clear()
	Seat.join(9)
	var world: World = load("res://world.tscn").instantiate()
	root.add_child(world)
	for i in 3:
		await process_frame
	var ship: Ship = world.game.ships[0]
	var start := ship.position
	_check(world.is_getting_ready() and world._ready_screen != null, "a new level gets ready behind its dark screen")
	for i in 5:
		await physics_frame
	_check(world.game.paused and ship.position == start, "and nothing moves while it gets ready")
	var frames := 0
	while world.is_getting_ready() and frames < 600:
		await process_frame
		frames += 1
	_check(not world.is_getting_ready(), "the level is ready once its frames are steady (%d frames)" % frames)
	for i in 3:
		await process_frame
	_check(world._ready_screen == null, "then the dark screen goes")
	for i in 10:
		await physics_frame
	_check(not world.game.paused, "and the game goes on")
	world.queue_free()
	await process_frame
	Seat.all.clear()
