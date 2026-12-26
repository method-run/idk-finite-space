extends SceneTree
## Checks the Pretzel: its ring of tunnel goes round the core as six petals, its tunnels keep a wall of rock between
## them, its walls have the right colours, and players and bots can fly in it. In the running game, without a window.
## See Pretzel.
## Run from the repository root: npm test

const STEP := 1.0 / 60.0
## How far apart the test takes places along the middle of each tunnel, in metres.
const SAMPLE := 1.0

var _failures := 0
var _world: World
var _started := 0


func _init() -> void:
	_test_the_ring_goes_round_the_faces_in_order()
	_test_the_level_is_about_400_m_across()
	_test_tunnels_keep_a_wall_of_rock_between_them()
	_test_the_strip_changes_colour_at_each_tip()
	_test_the_walls_show_the_colours()
	_test_the_scene_has_its_markers()
	_test_the_saved_walls_are_up_to_date()
	Levels.current = _level_named("Pretzel")
	Setup.bots = 1
	Setup.drones = -1
	_started = Time.get_ticks_msec()
	_world = load("res://world.tscn").instantiate()
	root.add_child(_world)


func _process(_delta: float) -> bool:
	if not _world.game._interior_baked and Time.get_ticks_msec() - _started < 20000:
		return false
	_world.set_physics_process(false)
	var game := _world.game
	_check(game._interior_baked and game.structures.count > 0, "the rock is baked into a solid")
	_test_players_start_in_the_open()
	_test_the_rock_is_solid()
	_test_every_tunnel_is_open()
	_test_the_minimap_shows_the_pretzel()
	_test_paths_join_every_room()
	_test_a_bot_finds_its_way()
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)
	return true


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


func _level_named(name: String) -> int:
	for i in Levels.ALL.size():
		if Levels.ALL[i]["name"] == name:
			return i
	return -1


## The ring runs from each room out to a tip at a face of the cube, and in to the next room. Each two faces in a row
## touch, so the ring winds round the core.
func _test_the_ring_goes_round_the_faces_in_order() -> void:
	var faces: Array[Vector3] = [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0),
		Vector3(0, -1, 0), Vector3(0, 0, -1)]
	for i in 6:
		_check(Pretzel.FACES[i] == faces[i], "petal %d points to the face %s" % [i, faces[i]])
		_check(Pretzel.ring_point(i + 0.5).distance_to(faces[i] * Pretzel.TIP) < 0.01, "the ring goes through tip %d" % i)
		_check(Pretzel.ring_point(i).distance_to(Pretzel.room_centre(i)) < 0.01, "the ring goes through room %d" % i)
		var between: Vector3 = (faces[posmod(i - 1, 6)] + faces[i]).normalized()
		_check(Pretzel.room_centre(i).normalized().distance_to(between) < 0.001,
				"room %d is between the faces of petals %d and %d" % [i, posmod(i - 1, 6), i])
		# The tip is the place of the petal that is furthest from the core.
		var furthest := 0.0
		var at := 0.0
		for n in 200:
			var t := i + n / 200.0
			if Pretzel.ring_point(t).length() > furthest:
				furthest = Pretzel.ring_point(t).length()
				at = t
		_check(absf(at - (i + 0.5)) < 0.01, "the tip is the place of petal %d furthest from the core" % i)
	# The ring has no gaps or sharp corners, also where the petals meet in the rooms.
	var worst_gap := 0.0
	var worst_turn := 0.0
	var steps := 6000
	for n in steps:
		var t := 6.0 * n / steps
		var t_next := 6.0 * (n + 1) / steps
		worst_gap = maxf(worst_gap, Pretzel.ring_point(t).distance_to(Pretzel.ring_point(t_next)))
		if fposmod(t, 1.0) > 0.01 and fposmod(t, 1.0) < 0.99:
			worst_turn = maxf(worst_turn, Pretzel.ring_way(t).angle_to(Pretzel.ring_way(t_next)))
	_check(worst_gap < 6.0 * Pretzel.petal_length() / steps + 0.01, "the ring has no gaps (%.2f m)" % worst_gap)
	# Away from the rooms, the tightest bend is the round end of each petal.
	var bend := 6.0 * Pretzel.petal_length() / steps / worst_turn
	_check(bend > Pretzel.BULB - 1.0, "the ring bends round a circle of %.0f m at least, away from the rooms" % bend)


## The level is about as big as the Mine: about 400 m across each way.
func _test_the_level_is_about_400_m_across() -> void:
	var furthest := 0.0
	for n in 3000:
		furthest = maxf(furthest, Pretzel.ring_point(6.0 * n / 3000).length())
	var across := 2.0 * (furthest + Pretzel.TUNNEL)
	_check(across > 360.0 and across < 440.0, "the Pretzel is about 400 m across (%.0f m)" % across)


## One stretch of tunnel: points along its middle, how wide it is, and the rooms that it opens into. The core is room 6.
class Stretch:
	var name := ""
	var points := PackedVector3Array()
	var radius := 0.0
	var opens: Array[int] = []
	## A room or the core: a ball, not a tunnel.
	var is_room := false
	var room := -1


## Each two tunnels have a wall of rock at least Pretzel.WALL thick between them: the least distance between their
## middle lines, less their radii. The rooms and the core count too. Tunnels that open into the same room meet in it,
## so the test takes their places outside the rooms only. A room does not need a wall between it and a tunnel that
## opens into it. One tunnel must not fold back near itself either.
func _test_tunnels_keep_a_wall_of_rock_between_them() -> void:
	var stretches := _stretches()
	var least := INF
	var least_what := ""
	for a in stretches.size():
		for b in range(a, stretches.size()):
			var first: Stretch = stretches[a]
			var second: Stretch = stretches[b]
			if first.is_room and second.opens.has(first.room) or second.is_room and first.opens.has(second.room):
				continue
			var found := _least_wall(first, second)
			if found < least:
				least = found
				least_what = "%s and %s" % [first.name, second.name]
	# Places are SAMPLE metres apart, so the true wall can be up to SAMPLE thinner than the one found.
	_check(least - SAMPLE >= Pretzel.WALL, "each two tunnels have %.0f m of rock between them at least (%.1f m, between %s)" % [Pretzel.WALL, least, least_what])
	print("the least rock between two tunnels is %.1f m, between %s" % [least, least_what])


## The least wall between two stretches. Two places of one stretch count only when they are far apart along it.
func _least_wall(first: Stretch, second: Stretch) -> float:
	var least := INF
	var near_along := ceili(2.0 * (2.0 * first.radius + Pretzel.WALL) / SAMPLE)
	for i in first.points.size():
		for j in second.points.size():
			if first == second and j - i <= near_along:
				continue
			least = minf(least, first.points[i].distance_to(second.points[j]) - first.radius - second.radius)
	return least


## The tunnels, rooms, and core, for the wall test. A tunnel's places inside a room or the core are left out.
func _stretches() -> Array[Stretch]:
	var stretches: Array[Stretch] = []
	var steps := ceili(Pretzel.petal_length() / SAMPLE)
	for i in 6:
		var petal := Stretch.new()
		petal.name = "petal %d" % i
		petal.radius = Pretzel.TUNNEL
		petal.opens = [i, (i + 1) % 6]
		for n in steps + 1:
			var point := Pretzel.ring_point(i + float(n) / steps)
			if not _in_a_room(point):
				petal.points.append(point)
		stretches.append(petal)
		var spoke := Stretch.new()
		spoke.name = "spoke %d" % i
		spoke.radius = Pretzel.SPOKE
		spoke.opens = [i, 6]
		var room := Pretzel.room_centre(i)
		var spoke_steps := ceili(room.length() / SAMPLE)
		for n in spoke_steps + 1:
			var point := room * n / spoke_steps
			if not _in_a_room(point):
				spoke.points.append(point)
		stretches.append(spoke)
		stretches.append(_ball("room %d" % i, room, Pretzel.ROOM, i))
	stretches.append(_ball("the core", Vector3.ZERO, Pretzel.CORE, 6))
	return stretches


func _ball(ball_name: String, centre: Vector3, radius: float, room: int) -> Stretch:
	var ball := Stretch.new()
	ball.name = ball_name
	ball.points = [centre]
	ball.radius = radius
	ball.is_room = true
	ball.room = room
	return ball


func _in_a_room(point: Vector3) -> bool:
	if point.length() < Pretzel.CORE:
		return true
	for i in 6:
		if point.distance_to(Pretzel.room_centre(i)) < Pretzel.ROOM:
			return true
	return false


## The strip leaves room i in colour i. At tip i it blends into colour i + 1, which it keeps to room i + 1.
func _test_the_strip_changes_colour_at_each_tip() -> void:
	for i in 6:
		var own: Color = Pretzel.COLOURS[i]
		var next: Color = Pretzel.COLOURS[(i + 1) % 6]
		_check(_near(Pretzel.ring_colour(i + 0.05), own), "the strip leaves room %d in its colour" % i)
		_check(_near(Pretzel.ring_colour(i + 0.4), own), "the strip keeps colour %d until near tip %d" % [i, i])
		_check(_near(Pretzel.ring_colour(i + 0.5), own.lerp(next, 0.5)), "at tip %d the strip is between colours %d and %d" % [i, i, (i + 1) % 6])
		_check(_near(Pretzel.ring_colour(i + 0.6), next), "after tip %d the strip has the next colour" % i)
		_check(_near(Pretzel.ring_colour(i + 0.95), next), "the strip comes into room %d in its colour" % ((i + 1) % 6))
	# Each two colours are easy to tell apart, and each stands out from the dark walls.
	for i in 6:
		var colour: Color = Pretzel.COLOURS[i]
		_check(_difference(colour, Pretzel.DARK) > 0.6, "colour %d stands out from the dark walls" % i)
		for j in range(i + 1, 6):
			_check(_difference(colour, Pretzel.COLOURS[j]) > 0.3, "colours %d and %d are easy to tell apart" % [i, j])


## The wall's colour at places on it: the strip on the side away from the core, dark on the side toward it, each room
## and spoke in its own colour, and the core dark.
func _test_the_walls_show_the_colours() -> void:
	for i in 6:
		for t in [i + 0.25, i + 0.75]:
			var on := Pretzel.ring_point(t)
			var way := Pretzel.ring_way(t)
			var out := (on - way * on.dot(way)).normalized()
			var strip: Color = Pretzel.COLOURS[i if t < i + 0.5 else (i + 1) % 6]
			_check(_near(Pretzel.colour_at(on + out * Pretzel.TUNNEL), strip), "the strip at %.2f along the ring has its colour" % t)
			_check(_near(Pretzel.colour_at(on - out * Pretzel.TUNNEL), Pretzel.DARK), "the wall toward the core at %.2f is dark" % t)
			var side := way.cross(out)
			_check(_near(Pretzel.colour_at(on + side * Pretzel.TUNNEL), Pretzel.DARK), "the wall beside the strip at %.2f is dark" % t)
		var tint := Pretzel.DARK.lerp(Pretzel.COLOURS[i], Pretzel.ROOM_TINT)
		var room := Pretzel.room_centre(i)
		# The side of the room furthest from its tunnels: the middle of the two ways out to the petals, turned back.
		var ways_out := Pretzel.ring_way(i + 0.01) - Pretzel.ring_way(i - 0.01)
		var back := room.normalized().cross(ways_out).normalized()
		_check(_near(Pretzel.colour_at(room + back * Pretzel.ROOM), tint), "room %d has its colour" % i)
		var spoke_side := room.normalized().cross(back).normalized()
		_check(_near(Pretzel.colour_at(room * 0.55 + spoke_side * Pretzel.SPOKE), tint), "spoke %d has its colour" % i)
	_check(_near(Pretzel.colour_at(Vector3(Pretzel.CORE, 0.0, 0.0).rotated(Vector3(1, 1, 1).normalized(), 0.3)), Pretzel.DARK), "the core is dark")


func _near(a: Color, b: Color) -> bool:
	return _difference(a, b) < 0.05


func _difference(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


## The scene adds its starts, open places, power-up places, and the black hole's place.
func _test_the_scene_has_its_markers() -> void:
	var scene: Node = (load(Levels.ALL[_level_named("Pretzel")]["interior"]) as PackedScene).instantiate()
	var spawns: Array[Vector3] = []
	var power_ups: Array[Vector3] = []
	var black_holes: Array[Vector3] = []
	for child in scene.get_children():
		var marker := child as Marker3D
		if marker == null:
			continue
		if marker.is_in_group("spawn"):
			spawns.append(marker.position)
			var t := Pretzel.ring_nearest(marker.position)[1]
			_check(marker.basis.z.dot(-Pretzel.ring_way(t)) > 0.99, "the start at %s faces along its tunnel" % marker.position)
		if marker.is_in_group("powerup"):
			power_ups.append(marker.position)
		if marker.is_in_group("black_hole"):
			black_holes.append(marker.position)
	_check(spawns.size() == 6, "there is a start in each petal (%d)" % spawns.size())
	# The first starts are far apart, so that 2, 3, or 4 players start far from each other. Four players can not all
	# be in petals that are not next to each other.
	for players: int in [2, 3, 4]:
		var closest := INF
		for a in players:
			for b in range(a + 1, players):
				closest = minf(closest, spawns[a].distance_to(spawns[b]))
		_check(closest > (150.0 if players < 4 else 100.0), "%d players start far apart (%.0f m)" % [players, closest])
	_check(power_ups.size() == 6, "there is a power-up place at each tip (%d)" % power_ups.size())
	for i in 6:
		_check(power_ups.has(Pretzel.tip(i)), "a power-up place is at tip %d" % i)
	_check(black_holes == [Vector3.ZERO], "the black hole's place is the core's centre")
	scene.free()


## The saved walls were made with the numbers that the Pretzel has now. If not, run tools/pretzel_bake.gd.
func _test_the_saved_walls_are_up_to_date() -> void:
	var rock := Pretzel.rock()
	_check(rock != null and rock.get_surface_count() == 1, "the Pretzel's walls are saved")
	if rock == null:
		return
	_check(rock.get_meta("layout", "") == Pretzel.layout_key(),
			"the saved walls have the Pretzel's shape and colours now (run tools/pretzel_bake.gd)")
	var arrays := rock.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var strips: PackedByteArray = arrays[Mesh.ARRAY_CUSTOM0] if arrays[Mesh.ARRAY_CUSTOM0] != null else PackedByteArray()
	_check(colours.size() == points.size() and strips.size() == 4 * points.size(), "each point of the walls has its colours")
	if colours.size() != points.size() or strips.size() != 4 * points.size():
		return
	# Each point of the walls is on the skin of the tunnels, rooms, and core: the field is about 0 there. Its colour,
	# with the strip as the game draws it, is the colour of the wall there. On the strip's edge, the game blends the
	# colours in linear light, so the test leaves the edge out.
	var field := Pretzel.Field.new()
	var worst := 0.0
	var worst_colour := 0.0
	var on_strips := 0
	for n in range(0, points.size(), 37):
		worst = maxf(worst, absf(field.value_at(points[n])))
		var added := Color(strips[4 * n], strips[4 * n + 1], strips[4 * n + 2]) / 255.0
		var share := Pretzel.strip_share(strips[4 * n + 3] / 255.0)
		if share > 0.01 and share < 0.99:
			continue
		var drawn := colours[n] + added * share
		worst_colour = maxf(worst_colour, _difference(drawn, Pretzel.colour_at(points[n]).srgb_to_linear()))
		on_strips += 1 if share >= 0.99 else 0
	_check(worst < Pretzel.CELL / 2.0, "the walls are where the field puts them (%.2f m off at most)" % worst)
	_check(worst_colour < 0.03, "the walls have the colours of the walls (%.3f off at most)" % worst_colour)
	_check(on_strips > 10, "some points of the walls are on the strip (%d)" % on_strips)
	# The walls have no holes: each edge of a triangle is an edge of another triangle too.
	var triangles: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var edges := {}
	for n in range(0, triangles.size(), 3):
		for side in 3:
			var a := triangles[n + side]
			var b := triangles[n + (side + 1) % 3]
			var key := mini(a, b) * points.size() + maxi(a, b)
			edges[key] = edges.get(key, 0) + 1
	var open_edges := 0
	for key: int in edges:
		open_edges += edges[key] % 2
	_check(open_edges == 0, "the walls have no holes (%d edges are open)" % open_edges)


func _test_players_start_in_the_open() -> void:
	var structures: Structures = _world.game.structures
	var spawns: Array[Transform3D] = _world.game.interior.spawns
	for spawn in spawns:
		_check(structures.is_clear(spawn.origin, 4.0) and not structures.is_inside_faces(spawn.origin),
				"a start at %s is in the open" % spawn.origin)
		for other in spawns:
			var apart := other.origin - spawn.origin
			if apart != Vector3.ZERO:
				_check(structures.first_hit(spawn.origin, apart.normalized(), apart.length()) < apart.length(),
						"rock is between the starts at %s and %s" % [spawn.origin.round(), other.origin.round()])
	var ship: Ship = _world.game.players[0]
	_check(ship.position == _world.game.interior.spawns[0].origin, "player 1 starts at the first start")
	for body in _world.game.bodies:
		if body.alive and not body.retired:
			_check(not structures.is_inside_faces(body.position), "a %s starts in the open (at %s)" % [body.name, body.position])
	var inside := 0
	for i in 200:
		if structures.is_inside_faces(_world.game.random_point(0.0)):
			inside += 1
	_check(inside == 0, "random places for drones and dust are in the open (%d of 200 were in rock)" % inside)
	# A drone sways round its home, so each open place leaves room for that.
	var drone := Drone.new()
	_check(drone.radius + drone.wander * sqrt(2.0) <= Pretzel.DRONE_ROOM, "a drone fits in the room that the Pretzel leaves for it")
	drone.free()
	for place in _world.game.interior.open_places:
		var centre := Vector3(place.x, place.y, place.z)
		_check(structures.is_clear(centre, place.w + Pretzel.DRONE_ROOM - 1.0), "a drone at the open place %s does not touch the walls" % centre)


func _test_the_rock_is_solid() -> void:
	var structures: Structures = _world.game.structures
	_check(structures.is_inside_faces(Vector3(100.0, 100.0, 100.0)), "a place between the tunnels is inside rock")
	_check(not structures.is_inside_faces(Vector3.ZERO), "the core is open")
	_check(not structures.is_inside_faces(Pretzel.tip(2)), "a tip is open")
	# Fly from the middle of a tunnel toward its wall, on the afterburner, for 3 s.
	var ship: Ship = _world.game.players[0]
	var t := 0.25
	var on := Pretzel.ring_point(t)
	var way := Pretzel.ring_way(t)
	var toward_core := -(on - way * on.dot(way)).normalized()
	ship.position = on
	ship.velocity = toward_core * 90.0
	_take_control(ship)
	for n in 180:
		_world.game.step(STEP)
	_check(Pretzel.ring_nearest(ship.position)[0] < Pretzel.TUNNEL and not structures.is_inside_faces(ship.position),
			"a ship can not fly through the rock (it is %.1f m from the tunnel's middle)" % Pretzel.ring_nearest(ship.position)[0])
	_check(ship.health == 1.0, "a crash into the rock does no damage in the Pretzel")
	ship.health = 1.0


## A ship fits all along the ring and each spoke: the walls do not close in anywhere.
func _test_every_tunnel_is_open() -> void:
	var structures: Structures = _world.game.structures
	var blocked := []
	var steps := ceili(6.0 * Pretzel.petal_length())
	for n in steps:
		var point := Pretzel.ring_point(6.0 * n / steps)
		if not structures.is_clear(point, 3.0):
			blocked.append(point.round())
	_check(blocked.is_empty(), "a ship fits all along the ring (blocked at %s)" % [blocked.slice(0, 3)])
	blocked.clear()
	for i in 6:
		var room := Pretzel.room_centre(i)
		for n in 81:
			var point := room * n / 80.0
			if not structures.is_clear(point, 3.0):
				blocked.append(point.round())
	_check(blocked.is_empty(), "a ship fits all along each spoke (blocked at %s)" % [blocked.slice(0, 3)])


func _test_the_minimap_shows_the_pretzel() -> void:
	var map: Minimap = _world._minimap
	_check(map != null and _world._minimap_panel.visible, "the Pretzel has a minimap")
	if map != null:
		_check(map.has_cave(), "the minimap shows the tunnels")


## From each room, the core, and each tip, a bot has a way to every other.
func _test_paths_join_every_room() -> void:
	var paths: Paths = _world.game.interior.paths
	_check(paths != null and paths.points.size() > 100, "the Pretzel has paths for bots")
	if paths == null:
		return
	var places: Array[Vector3] = [Vector3.ZERO]
	for i in 6:
		places.append_array([Pretzel.room_centre(i), Pretzel.tip(i)])
	var seen_points: Array[int] = []
	for place in places:
		var seen := paths._seen_from(place)
		_check(not seen.is_empty(), "a bot at %s sees a point of the paths" % place)
		if not seen.is_empty():
			seen_points.append(seen[0])
	for from in seen_points:
		for to in seen_points:
			_check(paths.reaches(from, to), "the paths go from %s to %s" % [paths.points[from], paths.points[to]])


## A bot in a room flies to the tip of the petal on the far side of the core, out of its sight, in time.
func _test_a_bot_finds_its_way() -> void:
	var game := _world.game
	var player: Ship = game.players[0]
	_take_control(player)
	var target := Pretzel.tip(3)
	var bot: Ship = game.bots[0]
	var pilot := bot.pilot as BotPilot
	var targets := pilot.targets
	pilot.targets = []
	pilot.target = player
	bot.position = Pretzel.room_centre(0)
	bot.velocity = Vector3.ZERO
	bot.alive = true
	var seen := false
	var seconds := 0.0
	while seconds < 40.0 and not seen:
		player.position = target
		player.velocity = Vector3.ZERO
		player.health = 1.0
		game.step(STEP)
		seconds += STEP
		seen = pilot._sees and bot.position.distance_to(player.position) < 120.0
	_check(seen, "a bot in room 0 finds its way to tip 3 (after %.0f s it is at %s)" % [seconds, bot.position])
	print("a bot in room 0 found tip 3 in %.1f s" % seconds)
	pilot.targets = targets


func _take_control(ship: Ship) -> void:
	if ship.pilot.get_script() == Pilot:
		return
	var pilot := Pilot.new()
	ship.add_child(pilot)
	ship.pilot = pilot
