extends SceneTree
## Checks how bolts fly and hit, without a window.
## Run from the repository root: npm test

const NOODLE := Vector3(80.0, 1500.0, 80.0)
const STEP := 1.0 / 60.0

var _failures := 0


func _init() -> void:
	_test_a_bolt_flies_at_its_speed()
	_test_a_bolt_hits_after_its_travel_time()
	_test_a_bolt_is_weaker_far_away()
	_test_a_bolt_crosses_the_wall()
	_test_a_bolt_stops_at_its_range()
	_test_a_bolt_does_not_hit_its_ship_as_it_leaves()
	_test_a_bolt_hits_its_own_ship_after_going_round()
	_test_a_bolt_ends_at_the_ball_wall()
	_test_the_hole_bends_a_bolt()
	_test_a_bolt_ends_at_the_black_sphere()
	_test_a_bolt_can_come_back_round_the_hole()
	Space.hole_strength = 0.0
	Space.size = Vector3.ZERO
	Space.ball_radius = 0.0
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


## A ship that points along -z, at the origin.
func _shooter(shot_range := 300.0) -> Ship:
	var ship := Ship.new()
	ship.shot_range = shot_range
	ship.shot_speed = 100.0
	ship.fire_rate = 10.0
	ship.damage_per_second = 10.0  # one bolt does 1.0, enough to destroy a drone
	return ship


func _drone_at(at: Vector3) -> Drone:
	var drone := Drone.new()
	drone.position = at
	return drone


func _steps(bolts: Bolts, bodies: Array[Body], count: int) -> void:
	for i in count:
		bolts.step(STEP, bodies)


func _test_a_bolt_flies_at_its_speed() -> void:
	Space.size = Vector3.ZERO
	var bolts := Bolts.new()
	var ship := _shooter()
	var bodies: Array[Body] = [ship]
	bolts.fire(ship, Vector3.ZERO)
	_steps(bolts, bodies, 30)
	_check(bolts.bolts.size() == 1, "a bolt is still flying after half a second")
	_check(bolts.bolts[0].position.is_equal_approx(Vector3(0.0, 0.0, -50.0)), "a bolt flies at its speed, in the direction the ship points")
	bolts.free()
	ship.free()


func _test_a_bolt_ends_at_the_ball_wall() -> void:
	Space.size = Vector3.ZERO
	Space.ball_radius = 40.0
	var bolts := Bolts.new()
	var ship := _shooter()
	var bodies: Array[Body] = [ship]
	bolts.fire(ship, Vector3.ZERO)
	_steps(bolts, bodies, 18)
	_check(bolts.bolts.size() == 1, "a bolt flies inside the ball")
	_steps(bolts, bodies, 12)
	_check(bolts.bolts.is_empty(), "a bolt that reaches the ball's wall is gone, long before its range")
	Space.ball_radius = 0.0
	bolts.free()
	ship.free()


func _test_the_hole_bends_a_bolt() -> void:
	Space.size = Vector3.ZERO
	Space.hole_strength = BlackHole.PULL
	Space.hole_radius = BlackHole.RADIUS
	var bolts := Bolts.new()
	var ship := _shooter()
	ship.shot_speed = 160.0
	ship.position = Vector3(25.0, 0.0, 60.0)
	var bodies: Array[Body] = [ship]
	bolts.fire(ship, ship.position)
	_steps(bolts, bodies, 40)
	_check(bolts.bolts.size() == 1, "a bolt that passes the hole flies on")
	_check(bolts.bolts[0].position.x < 20.0, "the hole bends a passing bolt toward it")
	_check(is_equal_approx(bolts.bolts[0].speed, 160.0), "the hole does not change a bolt's speed")
	Space.hole_strength = 0.0
	bolts.free()
	ship.free()


func _test_a_bolt_ends_at_the_black_sphere() -> void:
	Space.size = Vector3.ZERO
	Space.hole_strength = BlackHole.PULL
	Space.hole_radius = BlackHole.RADIUS
	var bolts := Bolts.new()
	var ship := _shooter()
	ship.position = Vector3(0.0, 0.0, 40.0)
	var bodies: Array[Body] = [ship]
	bolts.fire(ship, ship.position)
	_steps(bolts, bodies, 30)
	_check(bolts.bolts.is_empty(), "a bolt that reaches the black sphere is gone")
	Space.hole_strength = 0.0
	bolts.free()
	ship.free()


func _test_a_bolt_can_come_back_round_the_hole() -> void:
	Space.size = Vector3.ZERO
	Space.hole_strength = BlackHole.PULL
	Space.hole_radius = BlackHole.RADIUS
	var bolts := Bolts.new()
	var ship := _shooter()
	ship.shot_speed = 160.0
	var bodies: Array[Body] = []
	var came_back := false
	# Sweep the distance that a bolt passes the hole at, and look for one that turns round within its range.
	for i in 300:
		ship.position = Vector3(14.0 + i * 0.02, 0.0, 100.0)
		bolts.fire(ship, ship.position)
		_steps(bolts, bodies, 100)
		for bolt in bolts.bolts:
			came_back = came_back or bolt.direction.z > 0.9
		bolts.bolts.clear()
	_check(came_back, "a bolt that passes just outside the hole can come back the way it went")
	Space.hole_strength = 0.0
	bolts.free()
	ship.free()


func _test_a_bolt_hits_after_its_travel_time() -> void:
	Space.size = Vector3.ZERO
	var bolts := Bolts.new()
	var ship := _shooter()
	var target := _drone_at(Vector3(0.0, 0.0, -60.0))
	var bodies: Array[Body] = [ship, target]
	bolts.fire(ship, Vector3.ZERO)
	_steps(bolts, bodies, 30)
	_check(target.alive, "the target is not hit before the bolt reaches it")
	_steps(bolts, bodies, 6)
	_check(not target.alive, "the target is hit when the bolt reaches it")
	_check(bolts.bolts.is_empty(), "a bolt that hits stops")
	bolts.free()
	ship.free()
	target.free()


func _test_a_bolt_is_weaker_far_away() -> void:
	Space.size = NOODLE
	var bolts := Bolts.new()
	var ship := _shooter(200.0)
	ship.damage_per_second = 1.0  # one bolt does 0.1 at full strength
	var near := _drone_at(Vector3(0.0, 0.0, -20.0))
	var far := _drone_at(Vector3(0.0, 300.0, -10.0))
	var bodies: Array[Body] = [ship, near]
	bolts.fire(ship, Vector3.ZERO)
	_steps(bolts, bodies, 30)
	_check(is_equal_approx(near.health, 1.0 - 0.1 * Drone.FRAGILE), "a bolt does full damage in your own noodle")
	# Fire along the noodle at a target 80 m away, where a shot is 40% strong.
	ship.basis = Basis.looking_at(Vector3.UP)
	far.position = Vector3(0.0, 80.0 + far.radius, 0.0)
	bodies = [ship, far]
	bolts.fire(ship, Vector3.ZERO)
	_steps(bolts, bodies, 60)
	_check(is_equal_approx(far.health, 1.0 - 0.1 * 0.4 * Drone.FRAGILE), "a bolt one short length away does 40% damage")
	bolts.free()
	ship.free()
	near.free()
	far.free()


func _test_a_bolt_crosses_the_wall() -> void:
	Space.size = NOODLE
	var bolts := Bolts.new()
	var ship := _shooter(200.0)
	var target := _drone_at(Vector3(0.0, 0.0, 10.0))
	var bodies: Array[Body] = [ship, target]
	# Fire along -z from z = -30. The wall is 10 m away. Past it, the bolt comes in at z = 40 and meets the target 26 m later.
	bolts.fire(ship, Vector3(0.0, 0.0, -30.0))
	_steps(bolts, bodies, 10)
	_check(bolts.bolts.size() == 1 and bolts.bolts[0].position.z > 0.0, "a bolt that crosses the wall comes back in on the other side")
	_steps(bolts, bodies, 15)
	_check(target.health < 1.0, "a bolt hits a target past the wall")
	bolts.free()
	ship.free()
	target.free()


func _test_a_bolt_stops_at_its_range() -> void:
	Space.size = Vector3.ZERO
	var bolts := Bolts.new()
	var ship := _shooter(50.0)
	var bodies: Array[Body] = [ship]
	bolts.fire(ship, Vector3.ZERO)
	_steps(bolts, bodies, 29)
	_check(bolts.bolts.size() == 1, "a bolt flies until its range")
	_steps(bolts, bodies, 2)
	_check(bolts.bolts.is_empty(), "a bolt stops at its range")
	bolts.free()
	ship.free()


func _test_a_bolt_does_not_hit_its_ship_as_it_leaves() -> void:
	Space.size = Vector3.ZERO
	var bolts := Bolts.new()
	var ship := _shooter()
	var bodies: Array[Body] = [ship]
	# Fire from just behind the ship's centre, so that the bolt starts inside the ship and flies through it.
	bolts.fire(ship, Vector3(0.0, 0.0, 1.0))
	_steps(bolts, bodies, 10)
	_check(ship.health == 1.0 and bolts.bolts.size() == 1, "a bolt does not hit its own ship as it leaves")
	bolts.free()
	ship.free()


func _test_a_bolt_hits_its_own_ship_after_going_round() -> void:
	Space.size = NOODLE
	var bolts := Bolts.new()
	var ship := _shooter(200.0)
	ship.damage_per_second = 1.0  # one bolt does 0.1 at full strength
	var bodies: Array[Body] = [ship]
	# Fire across the noodle. The bolt goes through the wall, comes back in behind the ship, and hits it.
	bolts.fire(ship, Vector3(0.0, 0.0, -1.5))
	_steps(bolts, bodies, 60)
	_check(ship.health < 1.0, "a bolt that goes round a short axis hits its own ship")
	_check(ship.health > 0.9, "it does less than full damage, because it has flown one short length")
	_check(bolts.bolts.is_empty(), "the bolt stops when it hits")
	bolts.free()
	ship.free()
