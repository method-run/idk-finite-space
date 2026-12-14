extends SceneTree
## Checks the looping-space math without a window.
## Run from the repository root: npm test

const NOODLE := Vector3(80.0, 1500.0, 80.0)
const STEP := 1.0 / 60.0

var _failures := 0


func _init() -> void:
	_test_open_space_does_not_loop()
	_test_wrap_moves_a_point_to_the_opposite_side()
	_test_offset_takes_the_shortest_way()
	_test_beam_hits_through_the_side_of_the_noodle()
	_test_beam_stops_after_one_short_length()
	_test_beam_hits_along_the_noodle_across_the_edge()
	_test_bot_takes_the_shortest_way()
	Space.size = Vector3.ZERO
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


func _drone_at(at: Vector3) -> Drone:
	var drone := Drone.new()
	drone.position = at
	return drone


func _test_open_space_does_not_loop() -> void:
	Space.size = Vector3.ZERO
	var far := Vector3(5000.0, -3000.0, 900.0)
	_check(Space.wrap(far) == far, "open space does not move a far point")
	_check(Space.offset(Vector3.ZERO, far) == far, "in open space the way to a point is straight")


func _test_wrap_moves_a_point_to_the_opposite_side() -> void:
	Space.size = NOODLE
	var wrapped := Space.wrap(Vector3(41.0, 760.0, -45.0))
	_check(wrapped.is_equal_approx(Vector3(-39.0, -740.0, 35.0)), "a point past an edge comes back on the opposite side")
	var inside := Vector3(10.0, -200.0, 39.0)
	_check(Space.wrap(inside) == inside, "a point inside the noodle does not move")


func _test_offset_takes_the_shortest_way() -> void:
	Space.size = NOODLE
	var way := Space.offset(Vector3(35.0, 700.0, 0.0), Vector3(-35.0, -700.0, 0.0))
	_check(way.is_equal_approx(Vector3(10.0, 100.0, 0.0)), "the shortest way crosses the edges")


func _test_beam_hits_through_the_side_of_the_noodle() -> void:
	Space.size = NOODLE
	var shooter := Ship.new()
	var target := _drone_at(Vector3(35.0, 0.0, 0.0))
	var bodies: Array[Body] = [shooter, target]
	# Fire out through the -x wall. The target is 10 m away on the other side of the +x wall.
	var hit := Space.first_hit(Vector3(-35.0, 0.0, 0.0), Vector3.LEFT, 80.0, bodies, shooter)
	_check(hit.body == target, "a beam through the side of the noodle hits a target on the opposite side")
	_check(is_equal_approx(hit.distance, 10.0 - target.radius), "the beam stops at the near surface of the copy")
	shooter.free()
	target.free()


func _test_beam_stops_after_one_short_length() -> void:
	Space.size = NOODLE
	var shooter := Ship.new()
	# Straight ahead, but 100 m away along the noodle: further than the beam goes.
	var target := _drone_at(Vector3(0.0, 100.0, 0.0))
	var bodies: Array[Body] = [shooter, target]
	var hit := Space.first_hit(Vector3.ZERO, Vector3.UP, 80.0, bodies, shooter)
	_check(hit.body == null and hit.distance == 80.0, "the beam stops after one short length")
	shooter.free()
	target.free()


func _test_beam_hits_along_the_noodle_across_the_edge() -> void:
	Space.size = NOODLE
	var shooter := Ship.new()
	var target := _drone_at(Vector3(0.0, -730.0, 0.0))
	var bodies: Array[Body] = [shooter, target]
	var hit := Space.first_hit(Vector3(0.0, 730.0, 0.0), Vector3.UP, 80.0, bodies, shooter)
	_check(hit.body == target, "a beam along the noodle hits a target across the end of the loop")
	shooter.free()
	target.free()


func _test_bot_takes_the_shortest_way() -> void:
	Space.size = NOODLE
	var target := _drone_at(Vector3(0.0, 700.0, 0.0))
	var bot := Ship.new()
	bot.position = Vector3(0.0, -700.0, 0.0)
	var pilot := BotPilot.new()
	pilot.target = target
	bot.pilot = pilot
	for i in 60:
		bot.command = pilot.read(bot)
		bot.step(STEP)
	# The long way round is up. The short way is down, across the edge.
	_check(bot.forward().dot(Vector3.DOWN) > 0.9, "the bot turns the short way round the loop, across the edge")
	target.free()
	pilot.free()
	bot.free()
