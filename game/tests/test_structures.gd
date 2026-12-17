extends SceneTree
## Checks that structures are solid: ships slide along them, and bolts stop on them. Without a window.
## Run from the repository root: npm test

const STEP := 1.0 / 60.0

var _failures := 0
var _structures: Structures


func _init() -> void:
	Space.size = Vector3(80.0, 1500.0, 80.0)
	_structures = Structures.new()
	root.add_child(_structures)
	# A rock of radius 10 at the centre: a ball, so that the checks are simple. Its hull has flat faces, so its
	# surface is a little under 10 m in places.
	var random := RandomNumberGenerator.new()
	random.seed = 3
	var ball := SphereMesh.new()
	ball.radius = 10.0
	ball.height = 20.0
	var hull := PackedVector3Array()
	for i in 400:
		hull.append(Vector3(random.randf_range(-1.0, 1.0), random.randf_range(-1.0, 1.0), random.randf_range(-1.0, 1.0)).normalized() * 10.0)
	_structures.add(ball, hull, Transform3D.IDENTITY, Looks.solid(Color.GRAY))


var _started := false


## The physics space answers questions only once the tree runs, so the checks start on the first frame.
func _process(_delta: float) -> bool:
	if _started:
		return false
	_started = true
	_test_a_bolt_stops_on_a_structure()
	_test_a_ship_cannot_fly_into_a_structure()
	_test_a_ship_slides_along_a_structure()
	_test_a_fast_ship_cannot_pass_through()
	_test_asteroids_are_lumpy_rocks()
	_test_a_hard_crash_hurts()
	_check(not _structures.is_clear(Vector3(0.0, 0.0, 11.0), 2.0) and _structures.is_clear(Vector3(0.0, 0.0, 14.0), 2.0),
			"a place touching the rock is not clear, and one beside it is")
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)
	return false


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


func _ship_at(place: Vector3) -> Ship:
	var ship := Ship.new()
	ship.position = place
	root.add_child(ship)
	return ship


func _test_a_bolt_stops_on_a_structure() -> void:
	var distance := _structures.first_hit(Vector3(0.0, 0.0, 30.0), Vector3.FORWARD, 50.0)
	_check(absf(distance - 20.0) < 0.6, "a bolt 30 m from the rock's centre meets it about 20 m on (got %.2f)" % distance)
	_check(_structures.first_hit(Vector3(0.0, 15.0, 30.0), Vector3.FORWARD, 50.0) == INF, "a bolt that passes by goes on")


func _test_a_ship_cannot_fly_into_a_structure() -> void:
	var ship := _ship_at(Vector3(0.0, 0.0, 14.0))
	ship.velocity = Vector3(0.0, 0.0, -45.0)
	var before := ship.position
	ship.position += ship.velocity * 0.2
	var speed := _structures.hold_out(ship, before)
	_check(absf(speed - 45.0) < 6.0, "a ship that flies at the rock at 45 m/s hits it at about that speed (got %.1f)" % speed)
	_check(ship.position.length() >= 10.0 + ship.radius - 0.8, "the ship stops at the rock's surface (at %.2f m)" % ship.position.length())
	var inward := -ship.velocity.dot(ship.position.normalized())
	_check(inward < 1.0, "the ship loses the speed that took it into the rock (still %.2f m/s inward)" % inward)
	ship.free()


func _test_a_ship_slides_along_a_structure() -> void:
	var ship := _ship_at(Vector3(0.0, 0.0, 12.5))
	ship.velocity = Vector3(20.0, 0.0, -20.0)
	var before := ship.position
	ship.position += ship.velocity * STEP * 6.0
	_structures.hold_out(ship, before)
	_check(ship.position.x > 0.5, "a ship that meets the rock at an angle slides along it")
	_check(ship.velocity.x > 10.0, "it keeps its speed along the surface")
	ship.free()


func _test_a_fast_ship_cannot_pass_through() -> void:
	var ship := _ship_at(Vector3(0.0, 0.0, 15.0))
	var before := ship.position
	# One step on the afterburner, far longer than usual: it would jump right over the rock.
	ship.position = Vector3(0.0, 0.0, -15.0)
	_structures.hold_out(ship, before)
	_check(ship.position.z > 10.0, "a ship that would jump over the rock in one step stops on its near side")
	ship.free()


func _test_asteroids_are_lumpy_rocks() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var rock := Asteroids.make(10.0, random)
	var nearest := INF
	var furthest := 0.0
	for point: Vector3 in rock["hull"]:
		nearest = minf(nearest, point.length())
		furthest = maxf(furthest, point.length())
	_check(furthest - nearest > 2.0, "a rock is lumpy, not a ball")
	_check(rock["mesh"].get_surface_count() == 1, "a rock is one mesh")


func _test_a_hard_crash_hurts() -> void:
	var game := Game.new()
	var ship := _ship_at(Vector3.ZERO)
	game._crash(ship, 14.0)
	_check(ship.health == 1.0, "a slow bump does no damage")
	game._crash(ship, 45.0)
	_check(absf(ship.health - 0.75) < 0.01, "a head-on crash at top speed takes a quarter of health (left %.2f)" % ship.health)
	game._crash(ship, 90.0)
	_check(absf(ship.health - 0.125) < 0.01, "a head-on crash on the afterburner takes 62.5%% more (left %.2f)" % ship.health)
	game._crash(ship, 45.0)
	_check(not ship.alive, "one more crash at top speed destroys the ship")
	ship.free()
	game.free()
