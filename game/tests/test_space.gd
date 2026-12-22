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
	_test_fade_curve()
	_test_beam_gets_weaker_with_distance()
	_test_beam_hits_a_copy_two_noodles_out()
	_test_a_point_stays_in_the_ball()
	_test_the_disk_burns()
	_test_a_bolt_hits_the_same_with_only_the_nearest_copy()
	_test_the_aim_hits_the_same_with_only_the_copies_near_its_line()
	Space.size = Vector3.ZERO
	Space.ball_radius = 0.0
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


func _test_a_point_stays_in_the_ball() -> void:
	Space.size = Vector3.ZERO
	Space.ball_radius = 170.0
	_check(not Space.outside_ball(Vector3(0.0, 0.0, 160.0), 5.0), "a point well inside the ball is inside")
	_check(Space.outside_ball(Vector3(0.0, 0.0, 168.0), 5.0), "a point within the margin of the wall is outside")
	var held := Space.into_ball(Vector3(300.0, 0.0, 0.0), 5.0)
	_check(held.is_equal_approx(Vector3(165.0, 0.0, 0.0)), "a point past the wall moves back onto it, toward the centre")
	_check(Space.into_ball(Vector3(10.0, 20.0, 30.0)) == Vector3(10.0, 20.0, 30.0), "a point inside the ball stays")
	Space.ball_radius = 0.0
	_check(not Space.outside_ball(Vector3(0.0, 0.0, 10000.0)), "outside a ball level, nothing is outside the ball")


func _test_the_disk_burns() -> void:
	var inside := BlackHole.RADIUS * (BlackHole.DISK_INNER + 0.5)
	var middle := BlackHole.RADIUS * (BlackHole.DISK_INNER + BlackHole.DISK_OUTER) / 2.0
	_check(BlackHole.disk_heat(Vector3(inside, 0.0, 0.0)) > 0.8, "the disk is hottest near its inside edge")
	_check(BlackHole.disk_heat(Vector3(0.0, 0.0, middle)) < BlackHole.disk_heat(Vector3(0.0, 0.0, inside)), "the disk is cooler further out")
	_check(BlackHole.disk_heat(Vector3(0.0, 0.0, middle)) > 0.0, "the middle of the disk burns")
	_check(BlackHole.disk_heat(Vector3(BlackHole.RADIUS * 2.0, 0.0, 0.0)) == 0.0, "inside the disk's inside edge, nothing burns")
	_check(BlackHole.disk_heat(Vector3(BlackHole.RADIUS * 8.0, 0.0, 0.0)) == 0.0, "past the disk's outside edge, nothing burns")
	_check(BlackHole.disk_heat(Vector3(inside, 2.0, 0.0)) == 0.0, "above the disk, nothing burns")
	_check(BlackHole.disk_heat(Vector3(inside, 2.0, 0.0), 2.0) > 0.0, "a ship whose ball touches the disk burns")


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


func _test_fade_curve() -> void:
	_check(Space.fade(0.0) == 1.0 and Space.fade(0.5) == 1.0, "things in your own noodle are fully visible")
	_check(is_equal_approx(Space.fade(1.0), 0.4), "the first copy out is 40% visible")
	_check(is_equal_approx(Space.fade(2.0), 0.12), "the second copy out is 12% visible")
	_check(Space.fade(2.5) == 0.0 and Space.fade(3.0) == 0.0, "the third copy out and beyond are invisible")
	var smooth := true
	var last := 1.0
	for i in 60:
		var now := Space.fade(i * 0.05)
		smooth = smooth and now <= last and last - now < 0.07
		last = now
	_check(smooth, "the fade gets weaker smoothly, with no jumps")


func _test_beam_gets_weaker_with_distance() -> void:
	Space.size = NOODLE
	_check(Space.shot_strength(30.0) == 1.0, "a beam is at full strength in your own noodle")
	_check(is_equal_approx(Space.shot_strength(80.0), 0.4), "a beam is 40% strong one short length away")
	_check(Space.shot_strength(200.0) == 0.0, "a beam has no strength at two and a half short lengths")
	Space.size = Vector3.ZERO
	_check(Space.shot_strength(250.0) == 1.0, "in open space a beam does not get weaker")


func _test_beam_hits_a_copy_two_noodles_out() -> void:
	Space.size = NOODLE
	var shooter := Ship.new()
	var target := _drone_at(Vector3.ZERO)
	var bodies: Array[Body] = [shooter, target]
	# Fire from the target's own place, at a slant across the noodle.
	# The beam misses the copies one noodle out, and meets the copy at x = 160, z = 80.
	var slant := Vector3(160.0, 0.0, 80.0)
	var hit := Space.first_hit(Vector3.ZERO, slant.normalized(), 200.0, bodies, shooter)
	_check(hit.body == target, "a beam hits a copy of a target two noodles out")
	_check(is_equal_approx(hit.distance, slant.length() - target.radius), "the beam stops at the surface of that copy")
	hit = Space.first_hit(Vector3(0.0, 0.0, 10.0), Vector3.BACK, 200.0, bodies, shooter)
	_check(hit.body == target and is_equal_approx(hit.distance, 70.0 - target.radius), "a beam that starts past a target hits its copy one noodle out")
	shooter.free()
	target.free()


## A bolt checks only the nearest copy of each body. It must hit the same body, at the same distance, as when it
## checks every copy. The lines aim at bodies, often across an edge, with a bolt's step and with longer lines.
func _test_a_bolt_hits_the_same_with_only_the_nearest_copy() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 11
	for space_size in [Vector3(40.0, 1000.0, 40.0), NOODLE, Vector3(160.0, 2400.0, 160.0), Vector3.ZERO]:
		Space.size = space_size
		var bodies: Array[Body] = []
		for i in 6:
			# Near the edges, where a line crosses to the opposite side.
			var at := Vector3(random.randf_range(-1.0, 1.0), random.randf_range(-1.0, 1.0), random.randf_range(-1.0, 1.0)) * 40.0
			for axis in 3:
				if Space.loops(axis) and random.randf() < 0.7:
					at[axis] = signf(at[axis]) * (space_size[axis] / 2.0 - random.randf_range(0.0, 6.0))
			var drone := _drone_at(Space.wrap(at))
			drone.radius = random.randf_range(1.0, 5.0)
			bodies.append(drone)
		var differ := 0
		var hits := 0
		var across := 0
		for n in 20000:
			var length := Ship.SHOT_SPEED * STEP
			if n % 10 == 0:
				length = random.randf_range(0.5, 300.0)
			var direction := Vector3(random.randfn(), random.randfn(), random.randfn()).normalized()
			var target: Body = bodies[random.randi_range(0, bodies.size() - 1)]
			# Start just before the target, a little to one side, so that many lines hit it, some across an edge.
			var side := direction.cross(Vector3(random.randfn(), random.randfn(), random.randfn())).normalized()
			var origin := target.position - direction * random.randf_range(0.0, target.radius + length * 1.5) \
				+ side * random.randf_range(0.0, target.radius * 1.2)
			if n % 3 == 0:
				origin = Vector3(random.randf_range(-1.0, 1.0), random.randf_range(-1.0, 1.0), random.randf_range(-1.0, 1.0)) * 60.0
			origin = Space.wrap(origin)
			var hit := Space.first_hit(origin, direction, length, bodies, null)
			var every := _first_hit_on_every_copy(origin, direction, length, bodies)
			if hit.body != every.body or not is_equal_approx(hit.distance, every.distance):
				differ += 1
			if hit.body != null:
				hits += 1
				if not (hit.body.position - origin).is_equal_approx(Space.offset(origin, hit.body.position)):
					across += 1
		_check(differ == 0, "in space of size %s, a bolt hits the same with only the nearest copy (%d of 20000 differ)" % [space_size, differ])
		_check(hits > 5000, "in space of size %s, the lines hit often enough to test (%d hits)" % [space_size, hits])
		if space_size != Vector3.ZERO:
			_check(across > 500, "in space of size %s, many hits cross an edge (%d)" % [space_size, across])
		for body in bodies:
			body.free()


## The aim's line tests only the copies of each body near the line. It must hit the same body, at exactly the same
## distance, as first_hit(), which tests every copy in reach. The lines are as long as a shot and longer, and many
## aim at a far copy of a body, across one or more edges. Some bodies are dead, and the line ignores one of them.
func _test_the_aim_hits_the_same_with_only_the_copies_near_its_line() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 23
	for space_size in [Vector3(40.0, 1000.0, 40.0), NOODLE, Vector3(160.0, 2400.0, 160.0), Vector3.ZERO]:
		Space.size = space_size
		var bodies: Array[Body] = []
		for i in 10:
			var at := Vector3(random.randf_range(-1.0, 1.0), random.randf_range(-1.0, 1.0), random.randf_range(-1.0, 1.0)) * 120.0
			for axis in 3:
				if Space.loops(axis) and random.randf() < 0.5:
					at[axis] = signf(at[axis]) * (space_size[axis] / 2.0 - random.randf_range(0.0, 6.0))
			var drone := _drone_at(Space.wrap(at))
			drone.radius = random.randf_range(0.5, 5.0)
			drone.alive = i != 3
			bodies.append(drone)
		var ignored := bodies[5]
		var longest := 300.0 if space_size.x != 40.0 else 120.0
		var differ := 0
		var hits := 0
		var far := 0
		for n in 1500:
			var length := Space.SHOT_RANGE if n % 4 == 0 else random.randf_range(0.5, longest)
			var direction := Vector3(random.randfn(), random.randfn(), random.randfn()).normalized()
			# Aim at a copy of a body, up to the line's length away, often across an edge, a little to one side.
			var target: Body = bodies[random.randi_range(0, bodies.size() - 1)]
			var steps := Space.copy_steps(length)
			var aimed_at := target.position + steps[random.randi_range(0, steps.size() - 1)]
			var side := direction.cross(Vector3(random.randfn(), random.randfn(), random.randfn())).normalized()
			var origin := aimed_at - direction * random.randf_range(0.0, length + target.radius) \
				+ side * random.randf_range(0.0, target.radius * 1.2)
			if n % 5 == 0:
				origin = Vector3(random.randf_range(-1.0, 1.0), random.randf_range(-1.0, 1.0), random.randf_range(-1.0, 1.0)) * 100.0
			origin = Space.wrap(origin)
			var hit := Space.first_hit_near_line(origin, direction, length, bodies, ignored)
			var every := Space.first_hit(origin, direction, length, bodies, ignored)
			if hit.body != every.body or hit.distance != every.distance:
				differ += 1
			if hit.body != null:
				hits += 1
				# A hit that the nearest copy does not give is on a far copy.
				if Space._ball_distance(Space.offset(origin, hit.body.position), direction, hit.body.radius) != hit.distance:
					far += 1
		_check(differ == 0, "in space of size %s, the aim hits the same with only the copies near its line (%d of 1500 differ)" % [space_size, differ])
		_check(hits > 500, "in space of size %s, the aim's lines hit often enough to test (%d hits)" % [space_size, hits])
		if space_size != Vector3.ZERO:
			_check(far > 100, "in space of size %s, many of the aim's hits are on a far copy (%d)" % [space_size, far])
		for body in bodies:
			body.free()


## What Space.first_hit() did before it checked only the nearest copy: every copy of every body in reach.
func _first_hit_on_every_copy(origin: Vector3, direction: Vector3, max_range: float, bodies: Array[Body]) -> Space.Hit:
	var hit := Space.Hit.new()
	hit.distance = max_range
	for body in bodies:
		var nearest := Space.offset(origin, body.position)
		for step in Space.copy_steps(max_range):
			var distance := Space._ball_distance(nearest + step, direction, body.radius)
			if distance < hit.distance:
				hit.body = body
				hit.distance = distance
	return hit
