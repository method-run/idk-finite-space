extends SceneTree
## Checks each way to coast in the black hole level, in the running game without a window. See Setup.orbit_feel.
## Run from the repository root: npm test

const STEP := 1.0 / 60.0

var _failures := 0
var _world: World
var _frames := 0


func _init() -> void:
	Levels.current = 3
	Setup.bots = 0
	Setup.drones = 0
	_world = load("res://world.tscn").instantiate()
	root.add_child(_world)


## The big rocks come just after the first frame, so the checks wait for them.
func _process(_delta: float) -> bool:
	_frames += 1
	if _world.game.structures.movers.size() < 2 and _frames < 120:
		return false
	_world.set_physics_process(false)
	_check(_world.game.structures.movers.size() == 2, "two big rocks orbit the hole")
	_test_holding_still_falls_in()
	_test_a_rock_carries_a_ship()
	_test_space_flows_round_the_hole()
	_test_real_inertia_keeps_an_orbit()
	Setup.orbit_feel = Setup.HOLD_STILL
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)
	return true


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


## The first player's ship, with no pilot's commands, still, at this place.
func _ship_at(place: Vector3, velocity := Vector3.ZERO) -> Ship:
	var ship: Ship = _world.game.players[0]
	if not ship.pilot.get_script() == Pilot:
		var pilot := Pilot.new()
		ship.add_child(pilot)
		ship.pilot = pilot
	ship.position = place
	ship.velocity = velocity
	ship.fall = Vector3.ZERO
	ship.health = 1.0
	return ship


func _run(seconds: float) -> void:
	for n in roundi(seconds / STEP):
		_world.game.step(STEP)


## A place on the big rocks' orbit, away from both rocks, and the speed of an orbit there.
func _on_the_orbit() -> Array[Vector3]:
	var plane := Basis(Vector3.RIGHT, Game.ORBIT_TILT)
	var angle := PI * 0.75 + sqrt(Space.hole_strength / pow(Game.ORBIT_RADIUS, 3.0)) * _world.game._clock
	var place := plane * Vector3(cos(angle), 0.0, sin(angle)) * Game.ORBIT_RADIUS
	var speed := sqrt(Space.hole_strength / Game.ORBIT_RADIUS)
	return [place, plane * Vector3(-sin(angle), 0.0, cos(angle)) * speed]


func _test_holding_still_falls_in() -> void:
	Setup.orbit_feel = Setup.HOLD_STILL
	var ship := _ship_at(_on_the_orbit()[0])
	_run(10.0)
	_check(ship.position.length() < Game.ORBIT_RADIUS - 20.0, "a ship that holds still falls toward the hole (at %.0f m)" % ship.position.length())


## Where the ship is, seen from the rock: in the rock's own turning frame.
func _seen_from(rock: Node3D, ship: Ship) -> Vector3:
	return rock.basis.inverse() * (ship.position - rock.position)


func _test_a_rock_carries_a_ship() -> void:
	var rock: Node3D = _world.game.structures.movers[0]
	for feel in [Setup.ROCKS_CARRY, Setup.HOLD_STILL]:
		Setup.orbit_feel = feel
		var ship := _ship_at(rock.position + rock.basis * Vector3(0.0, 45.0, 0.0), _world.game.structures.mover_velocity(0))
		var before := _seen_from(rock, ship)
		var facing_before := rock.basis.inverse() * ship.forward()
		_run(10.0)
		var moved := before.distance_to(_seen_from(rock, ship))
		var turned := rad_to_deg(facing_before.angle_to(rock.basis.inverse() * ship.forward()))
		if feel == Setup.ROCKS_CARRY:
			_check(moved < 3.0, "a rock carries a ship that coasts beside it (moved %.1f m from it)" % moved)
			_check(turned < 2.0, "the ship turns with the rock, so it keeps its facing to it (turned %.1f degrees)" % turned)
		else:
			_check(moved > 10.0, "without the carrying, the same ship drifts from the rock (moved %.1f m)" % moved)
			_check(turned > 20.0, "without the carrying, the rock turns in front of the ship (turned %.1f degrees)" % turned)


func _test_space_flows_round_the_hole() -> void:
	Setup.orbit_feel = Setup.SPACE_FLOWS
	var ship := _ship_at(_on_the_orbit()[0])
	_run(3.0)
	var start := ship.position
	_run(20.0)
	var distance := ship.position.length()
	_check(absf(distance - Game.ORBIT_RADIUS) < 8.0, "a ship that coasts flows round the hole, and keeps its distance (%.0f m)" % distance)
	_check(start.distance_to(ship.position) > 100.0, "it goes round with the flow (%.0f m on)" % start.distance_to(ship.position))


func _test_real_inertia_keeps_an_orbit() -> void:
	Setup.orbit_feel = Setup.REAL_INERTIA
	var orbit := _on_the_orbit()
	var ship := _ship_at(orbit[0], orbit[1])
	var nearest := INF
	var furthest := 0.0
	for n in 30:
		_run(1.0)
		nearest = minf(nearest, ship.position.length())
		furthest = maxf(furthest, ship.position.length())
	_check(nearest > Game.ORBIT_RADIUS - 8.0 and furthest < Game.ORBIT_RADIUS + 8.0,
			"with real inertia, a ship at orbit speed stays in orbit (from %.0f to %.0f m)" % [nearest, furthest])
	ship.velocity = Vector3.ZERO
	_run(10.0)
	_check(ship.position.length() < Game.ORBIT_RADIUS - 20.0, "with real inertia, a ship that stops falls in")
