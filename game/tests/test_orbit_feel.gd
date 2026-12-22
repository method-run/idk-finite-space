extends SceneTree
## Checks how ships coast in the black hole level, in the running game without a window. See Game.set_frame().
## Run from the repository root: npm test

const STEP := 1.0 / 60.0

var _failures := 0
var _world: World
var _started := 0
## The last frame's time, and the longest frame while the level opens, in milliseconds.
var _last_frame := 0
var _longest_frame := 0
## How many frames ran before both big rocks were ready.
var _frames_before_rocks := 0


func _init() -> void:
	Levels.current = 2
	Setup.bots = 0
	Setup.drones = 0
	_started = Time.get_ticks_msec()
	_world = load("res://world.tscn").instantiate()
	root.add_child(_world)
	_last_frame = Time.get_ticks_msec()


## Other threads make the big rocks, and the game adds them when they are ready, so the checks wait for them.
func _process(_delta: float) -> bool:
	var now := Time.get_ticks_msec()
	_longest_frame = maxi(_longest_frame, now - _last_frame)
	_last_frame = now
	if _world.game.structures.movers.size() < 2 and now - _started < 20000:
		_frames_before_rocks += 1
		return false
	_world.set_physics_process(false)
	_check(_world.game.structures.movers.size() == 2, "two big rocks orbit the hole")
	# Making both rocks on this thread took about 1.3 s on a Mac, in one frame, and the rocks came at the next frame.
	# Other threads make them now, so many frames run while they are made. Frame times alone are not a fair check:
	# other programs on the machine, such as a second test run, can slow any frame. So the check counts frames, and
	# allows a long frame only up to a limit that a rock made on this thread would still pass.
	_check(_frames_before_rocks >= 10, "frames go on while the big rocks are made (%d frames ran first)" % _frames_before_rocks)
	_check(_longest_frame < 1000, "no frame waits long for the big rocks (the longest took %d ms)" % _longest_frame)
	_test_a_dropped_player_leaves_no_fall_image()
	_test_holding_still_falls_in()
	_test_a_rock_carries_a_ship()
	_test_real_inertia_keeps_an_orbit()
	Setup.real_inertia = false
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)
	return true


func _test_a_dropped_player_leaves_no_fall_image() -> void:
	var ship := _world.add_player(Seat.new(), Pilot.new())
	var image: Node3D = _world._fall_images.get(ship)
	_check(image != null, "a player in the black hole level has a fall image")
	_world.drop_out(_world.game.players.find(ship))
	var drawn := _world._drawn.any(func(entry: Array) -> bool: return entry[0] == image)
	_check(not _world._fall_images.has(ship) and not drawn and image.is_queued_for_deletion(),
			"a player who drops out leaves no fall image behind")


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


## Far from the rocks, a ship that coasts slows to a stop, and the hole pulls it in.
func _test_holding_still_falls_in() -> void:
	var ship := _ship_at(_on_the_orbit()[0])
	_run(10.0)
	_check(ship.position.length() < Game.ORBIT_RADIUS - 20.0, "a ship that holds still falls toward the hole (at %.0f m)" % ship.position.length())


## Where the ship is, seen from the rock: in the rock's own turning frame.
func _seen_from(rock: Node3D, ship: Ship) -> Vector3:
	return rock.basis.inverse() * (ship.position - rock.position)


func _test_a_rock_carries_a_ship() -> void:
	var rock: Node3D = _world.game.structures.movers[0]
	# Beside the rock, and then too far from it to be carried.
	for away in [45.0, Game.CARRY_FAR + 10.0]:
		var ship := _ship_at(rock.position + rock.basis * Vector3(0.0, away, 0.0), _world.game.structures.mover_velocity(0))
		var before := _seen_from(rock, ship)
		var facing_before := rock.basis.inverse() * ship.forward()
		_run(10.0)
		var moved := before.distance_to(_seen_from(rock, ship))
		var turned := rad_to_deg(facing_before.angle_to(rock.basis.inverse() * ship.forward()))
		if away < Game.CARRY_NEAR:
			_check(moved < 3.0, "a rock carries a ship that coasts beside it (moved %.1f m from it)" % moved)
			_check(turned < 2.0, "the ship turns with the rock, so it keeps its facing to it (turned %.1f degrees)" % turned)
		else:
			_check(moved > 10.0, "further from the rock, a ship drifts from it (moved %.1f m)" % moved)
			_check(turned > 20.0, "further from the rock, the rock turns in front of the ship (turned %.1f degrees)" % turned)


func _test_real_inertia_keeps_an_orbit() -> void:
	Setup.real_inertia = true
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
