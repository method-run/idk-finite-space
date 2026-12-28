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
	_test_the_aim_stops_where_a_shot_would()
	_test_a_ship_cannot_fly_into_a_structure()
	_test_a_ship_slides_along_a_structure()
	_test_a_ship_skims_along_a_curved_wall()
	_test_a_fast_ship_cannot_pass_through()
	_test_asteroids_are_lumpy_rocks()
	_test_a_hard_crash_hurts()
	_test_a_moving_structure_pushes_a_ship()
	_test_a_ship_can_fly_through_the_big_rocks()
	_test_the_noodleverse_has_two_rocks_between_its_walls()
	_test_a_rock_across_a_looping_edge_is_solid_on_both_sides()
	_check(not _structures.is_clear(Vector3(0.0, 0.0, 11.0), 2.0) and _structures.is_clear(Vector3(0.0, 0.0, 14.0), 2.0),
			"a place touching the rock is not clear, and one beside it is")
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)
	return false


## A rock that sits across a looping edge is solid on both sides of it: on the far side a ship stops at it, a place
## is not clear, and a shot meets it. A shot that crosses the edge meets a rock on the far side. The test uses its
## own structures, so that the rock at the centre does not get in the way.
func _test_a_rock_across_a_looping_edge_is_solid_on_both_sides() -> void:
	var edges := Structures.new()
	root.add_child(edges)
	var cube := PackedVector3Array()
	for corner in 8:
		cube.append(Vector3(1 if corner & 1 else -1, 1 if corner & 2 else -1, 1 if corner & 4 else -1) * 5.0)
	# The cross-section is 80 m wide, so its edges are at x = ±40. This rock reaches from x = 34 to 44: past the edge,
	# to x = -36 on the far side.
	edges.add_solid(cube, Transform3D(Basis.IDENTITY, Vector3(39.0, 0.0, 0.0)))
	_check(not edges.is_clear(Vector3(-37.0, 0.0, 0.0), 2.0), "a place on the far side of the edge, inside the rock's far part, is not clear")
	_check(edges.is_clear(Vector3(-30.0, 0.0, 0.0), 2.0), "a place beyond the rock's far part is clear")
	var near := edges.first_hit(Vector3(-20.0, 0.0, 0.0), Vector3.LEFT, 50.0)
	_check(absf(near - 16.0) < 0.1, "a shot toward the edge meets the rock's far part, 16 m on (got %.2f)" % near)
	var across := edges.first_hit(Vector3(-20.0, 1.0, 20.0), Vector3.LEFT, 100.0)
	_check(across == INF, "a shot that passes by the rock goes on, across the edge")
	var ship := _ship_at(Vector3(-28.0, 0.0, 0.0))
	ship.velocity = Vector3(-45.0, 0.0, 0.0)
	var before := ship.position
	ship.position = Space.wrap(ship.position + Vector3(-12.0, 0.0, 0.0))
	edges.hold_out(ship, before)
	_check(absf(ship.position.x - (-36.0 + ship.radius)) < 0.6, "a ship that flies at the edge stops at the rock's far part (at x = %.2f)" % ship.position.x)
	ship.free()
	# A rock near the opposite edge, but not across it: a shot that crosses the edge meets it from the far side.
	edges.add_solid(cube, Transform3D(Basis.IDENTITY, Vector3(-28.0, 0.0, 20.0)))
	var wrapped := edges.first_hit(Vector3(30.0, 0.0, 20.0), Vector3.RIGHT, 50.0)
	_check(absf(wrapped - 17.0) < 0.1, "a shot that crosses the edge meets a rock on the far side, 17 m on (got %.2f)" % wrapped)
	edges.free()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


## The Noodleverse has two rocks on its centre line: each halfway between the hue walls, on opposite sides of the
## ring. The players start clear of them.
func _test_the_noodleverse_has_two_rocks_between_its_walls() -> void:
	var size_before := Space.size
	Levels.current = 0
	var game := Game.new()
	root.add_child(game)
	game.set_up_level()
	var balls: Array[Vector4] = game.structures.balls
	_check(Levels.level()["name"] == "Noodleverse" and balls.size() == 2, "the Noodleverse has two rocks (%d)" % balls.size())
	var walls: Array[float] = []
	for wall in game.hue_walls.walls:
		walls.append(wall.y)
	for ball in balls:
		var centre := Vector3(ball.x, ball.y, ball.z)
		var nearest := INF
		var furthest := 0.0
		for side in [1.0, -1.0]:
			# The nearest wall on each side, along the ring.
			var gap := INF
			for y in walls:
				var along := posmod(side * (y - ball.y), Space.size.y)
				gap = minf(gap, along)
			nearest = minf(nearest, gap)
			furthest = maxf(furthest, gap)
		_check(absf(furthest - nearest) < 1.0, "a rock at y %.0f is halfway between the walls (%.0f m and %.0f m)" % [ball.y, nearest, furthest])
		_check(Vector2(ball.x, ball.z).length() < 0.01, "the rock is on the centre line")
		for number in Screens.MOST_PLAYERS:
			var start := Space.wrap(Game.NOODLE_START + Vector3(0.0, number * Game.START_SPACING, 0.0))
			_check(Space.offset(start, centre).length() > ball.w + 15.0, "player %d starts clear of the rock" % (number + 1))
	if balls.size() == 2:
		_check(absf(absf(Space.offset(Vector3(0.0, balls[0].y, 0.0), Vector3(0.0, balls[1].y, 0.0)).y) - Space.size.y / 2.0) < 1.0,
				"the two rocks are on opposite sides of the ring")
	game.free()
	Space.size = size_before


func _ship_at(place: Vector3) -> Ship:
	var ship := Ship.new()
	ship.position = place
	root.add_child(ship)
	return ship


func _test_a_bolt_stops_on_a_structure() -> void:
	var distance := _structures.first_hit(Vector3(0.0, 0.0, 30.0), Vector3.FORWARD, 50.0)
	_check(absf(distance - 20.0) < 0.6, "a bolt 30 m from the rock's centre meets it about 20 m on (got %.2f)" % distance)
	_check(_structures.first_hit(Vector3(0.0, 15.0, 30.0), Vector3.FORWARD, 50.0) == INF, "a bolt that passes by goes on")


## The reticle's dot goes where the ship's shot would stop: on a structure, or on a body in front of it.
func _test_the_aim_stops_where_a_shot_would() -> void:
	var ship := _ship_at(Vector3(0.0, 0.0, 30.0))
	var none: Array[Body] = []
	var reach := Game.shot_reach(ship, none, _structures)
	_check(absf(reach - 20.0) < 0.6, "a ship aimed at the rock 30 m away aims at its surface, about 20 m on (got %.2f)" % reach)
	ship.basis = Basis.looking_at(Vector3.UP)
	_check(Game.shot_reach(ship, none, _structures) == ship.shot_range, "a ship aimed past it aims at its full range")
	ship.basis = Basis.IDENTITY
	var drone := Body.new()
	drone.position = Vector3(0.0, 0.0, 22.0)
	root.add_child(drone)
	var bodies: Array[Body] = [drone, ship]
	reach = Game.shot_reach(ship, bodies, _structures)
	_check(reach < 8.0, "a body in front of the rock takes the aim first, and the ship's own body does not (got %.2f)" % reach)
	drone.free()
	ship.free()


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


## A ship skims along the inside of a round tunnel made of small flat faces, as a cave's walls are, with its nose a
## little into the wall and full thrust. It goes on smoothly: it moves as far each step, and keeps its speed along
## the wall. A new flat face meets it every few steps, and none stops it.
func _test_a_ship_skims_along_a_curved_wall() -> void:
	var noodle := Space.size
	Space.size = Vector3.ZERO
	var structures := Structures.new()
	root.add_child(structures)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _tunnel_of_flat_faces(9.0, 200.0, 2.0)
	var tunnel := ArrayMesh.new()
	tunnel.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	structures.add_faces(tunnel, Looks.solid(Color.GRAY))
	for degrees: float in [5.0, 10.0, 20.0]:
		var angle := deg_to_rad(degrees)
		var ship := _ship_at(Vector3(9.0 - 2.0 - 0.3, 0.0, -90.0))
		var nose := Vector3(sin(angle), 0.0, cos(angle))
		ship.velocity = Vector3(0.0, 0.0, ship.max_speed * cos(angle))
		var slowest_move := INF
		var slowest_along := INF
		var touched := 0
		for n in 150:
			# Each step as the game takes it: out of any wall, then the move, then held out of the walls. The ship's
			# thrust turns its velocity toward the nose, at full speed, as its flight does.
			structures.push_out(ship)
			ship.velocity = ship.velocity.move_toward(nose * ship.max_speed, ship.acceleration * STEP)
			var before := ship.position
			ship.position += ship.velocity * STEP
			structures.hold_out(ship, before)
			if n >= 10:
				slowest_move = minf(slowest_move, (ship.position.z - before.z) / STEP)
				slowest_along = minf(slowest_along, ship.velocity.z)
				if Vector2(ship.position.x, ship.position.y).length() > 9.0 - ship.radius - 0.3:
					touched += 1
		var steady := 0.9 * ship.max_speed * cos(angle)
		_check(touched > 120, "a ship skims along a round wall of flat faces, nose %.0f deg in (it was at the wall on %d of 140 steps)" % [degrees, touched])
		_check(slowest_move >= steady and slowest_along >= steady,
				"a ship that skims along a round wall of flat faces, nose %.0f deg in, goes on smoothly: slowest move %.1f m/s, slowest speed along the wall %.1f m/s (want at least %.1f)" % [
				degrees, slowest_move, slowest_along, steady])
		_check(Vector2(ship.position.x, ship.position.y).length() < 9.0, "the ship stays inside the tunnel")
		ship.free()
	structures.free()
	Space.size = noodle


## The faces of a round tunnel along z, of this radius and length, made of flat faces about cell across. Each ring of
## corners turns by half a face from the last, and each corner is a little off the circle, as a surface net's are.
static func _tunnel_of_flat_faces(radius: float, length: float, cell: float) -> PackedVector3Array:
	var random := RandomNumberGenerator.new()
	random.seed = 9
	var around := roundi(TAU * radius / cell)
	var rings := roundi(length / cell)
	var corners: Array[PackedVector3Array] = []
	for k in rings + 1:
		var ring := PackedVector3Array()
		for i in around:
			var turn := TAU * (i + 0.5 * (k % 2)) / around
			var r := radius + random.randf_range(-0.05, 0.05)
			ring.append(Vector3(cos(turn) * r, sin(turn) * r, -length / 2.0 + k * cell))
		corners.append(ring)
	var faces := PackedVector3Array()
	for k in rings:
		for i in around:
			var a := corners[k][i]
			var b := corners[k][(i + 1) % around]
			var c := corners[k + 1][i]
			var d := corners[k + 1][(i + 1) % around]
			faces.append_array([a, b, c, b, d, c])
	return faces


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
	game._crash(ship, 24.0)
	_check(ship.health == 1.0, "a slow bump does no damage")
	game._crash(ship, 45.0)
	_check(absf(ship.health - 0.92) < 0.01, "a head-on crash at top speed takes 8%% of health (left %.2f)" % ship.health)
	game._crash(ship, 90.0)
	_check(absf(ship.health - 0.66) < 0.01, "a head-on crash on the afterburner takes 26%% more (left %.2f)" % ship.health)
	ship.free()
	game.free()


func _test_a_moving_structure_pushes_a_ship() -> void:
	# Rocks that move orbit the black hole, in a level that does not loop.
	var noodle := Space.size
	Space.size = Vector3.ZERO
	var structures := Structures.new()
	root.add_child(structures)
	var number := structures.add_mover(BigRock.make(5), Looks.solid(Color.GRAY))
	structures.move(number, Transform3D.IDENTITY, Vector3.ZERO)
	# A ship rests just in front of the rock, and the rock moves 1 m toward it.
	var surface := 80.0 - structures.first_hit(Vector3(0.0, 0.0, 80.0), Vector3.FORWARD, 200.0)
	var ship := _ship_at(Vector3(0.0, 0.0, surface + 1.6 + 0.5))
	structures.move(number, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 1.0)), Vector3(0.0, 0.0, 12.0))
	structures.push_out(ship)
	_check(ship.position.z >= surface + 1.0 + ship.radius - 0.3, "the rock pushes the ship out of its way (at z %.2f)" % ship.position.z)
	_check(ship.velocity.z >= 6.0, "the ship takes the rock's speed away from it (%.1f m/s)" % ship.velocity.z)
	ship.free()
	structures.free()
	Space.size = noodle


func _test_a_ship_can_fly_through_the_big_rocks() -> void:
	for kind: Dictionary in [BigRock.FIRST, BigRock.SECOND]:
		var name := "first" if kind == BigRock.FIRST else "second"
		var structures := Structures.new()
		root.add_child(structures)
		var number := structures.add_mover(BigRock.make(5, kind), Looks.solid(Color.GRAY))
		structures.move(number, Transform3D.IDENTITY, Vector3.ZERO)
		for path in BigRock.paths(kind, 40):
			var ship := _ship_at(path[0])
			var touched := false
			for n in range(1, path.size()):
				var before := ship.position
				ship.position = path[n]
				if structures.hold_out(ship, before) > 0.0 or ship.position.distance_to(path[n]) > 0.01:
					touched = true
			_check(not touched, "a ship can fly along each of the %s big rock's tunnels without touching it" % name)
			ship.free()
			# Straight lines from anywhere in front of one mouth to anywhere beyond the other.
			var random := RandomNumberGenerator.new()
			random.seed = 1
			var clear := 0
			for n in 1500:
				var from := path[random.randi_range(0, 8)] + _somewhere_in(random, kind.tunnel_radius * 0.8)
				var to := path[random.randi_range(32, 40)] + _somewhere_in(random, kind.tunnel_radius * 0.8)
				if structures.first_hit(from, (to - from).normalized(), from.distance_to(to)) == INF:
					clear += 1
			if kind == BigRock.FIRST:
				_check(clear > 0, "a player sees light through each of the first big rock's tunnels")
			else:
				_check(clear == 0, "no straight line goes through the second big rock's tunnels (%d did)" % clear)
		var outside := structures.first_hit(Vector3(0.0, 0.0, 80.0), Vector3.FORWARD, 200.0)
		_check(outside < 80.0, "a bolt aimed at the %s big rock away from the tunnels hits it" % name)
		structures.free()
	var first := BigRock.paths(BigRock.SECOND, 100)
	var nearest := INF
	for a in first[0]:
		for b in first[1]:
			nearest = minf(nearest, a.distance_to(b))
	_check(nearest > 2.0 * BigRock.SECOND.tunnel_radius + 4.0, "the second big rock's tunnels do not meet (%.1f m apart)" % nearest)


## A point no further than reach from the centre, in any direction.
func _somewhere_in(random: RandomNumberGenerator, reach: float) -> Vector3:
	return Vector3(random.randf_range(-1.0, 1.0), random.randf_range(-1.0, 1.0), random.randf_range(-1.0, 1.0)).limit_length(1.0) * reach
