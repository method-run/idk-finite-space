extends SceneTree
## Checks the level inside rock: its rooms and tunnels are solid, players start in the open, and the wormholes
## take ships through. In the running game, without a window. See Interior.
## Run from the repository root: npm test

const STEP := 1.0 / 60.0

var _failures := 0
var _world: World
var _started := 0


func _init() -> void:
	Levels.current = _level_named("Mine")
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
	_test_the_hall_has_no_straight_line_through()
	_test_a_wormhole_takes_a_ship_through()
	_test_every_mouth_has_a_partner()
	_test_every_tunnel_is_open()
	_test_the_minimap_shows_the_mine()
	_test_a_mouth_shows_the_other_end_when_near()
	_test_paths_join_every_room()
	_test_a_bot_finds_its_way("Vault", "Cistern", false)
	_test_a_bot_finds_its_way("Cistern", "Shaft top", true)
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


func _test_players_start_in_the_open() -> void:
	var structures: Structures = _world.game.structures
	for spawn in _world.game.interior.spawns:
		_check(structures.is_clear(spawn.origin, 4.0) and not structures.is_inside_faces(spawn.origin),
				"a start at %s is in the open" % spawn.origin)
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


func _test_the_rock_is_solid() -> void:
	var structures: Structures = _world.game.structures
	_check(structures.is_inside_faces(Vector3(100.0, 100.0, 100.0)), "a place between the rooms is inside rock")
	_check(not structures.is_inside_faces(Vector3(0.0, 15.0, 20.0)), "a place in the hall is not")
	# Fly straight up through the hall's dome, on the afterburner, for 3 s. The dome's top is 52 m up.
	var ship: Ship = _world.game.players[0]
	ship.position = Vector3(20.0, 20.0, 0.0)
	ship.velocity = Vector3(0.0, 90.0, 0.0)
	_take_control(ship)
	for n in 180:
		_world.game.step(STEP)
	_check(ship.position.y < 52.0 and not structures.is_inside_faces(ship.position),
			"a ship can not fly through the rock (it stopped at %.0f m up)" % ship.position.y)
	_check(ship.health == 1.0, "a crash into the rock does no damage in the Mine")
	ship.health = 1.0


## The hall's altar blocks the line from each spoke to the opposite one, so a player can not shoot straight across.
func _test_the_hall_has_no_straight_line_through() -> void:
	var structures: Structures = _world.game.structures
	_check(structures.first_hit(Vector3(0.0, 0.0, -60.0), Vector3.BACK, 120.0) < 120.0, "the altar blocks north to south")
	_check(structures.first_hit(Vector3(-60.0, 0.0, 0.0), Vector3.RIGHT, 120.0) < 120.0, "the altar blocks west to east")


func _test_a_wormhole_takes_a_ship_through() -> void:
	var game := _world.game
	var ship: Ship = game.players[0]
	_take_control(ship)
	var mouths: Array = game.interior.mouths
	for i in mouths.size():
		var mouth: Interior.Mouth = mouths[i]
		var out: Interior.Mouth = mouths[mouth.other]
		# Come at the mouth from 12 m away, at 30 m/s, along the mouth's own left: from the room it is in.
		var way: Vector3 = mouth.place.basis * Vector3(-1.0, 0.0, 0.0)
		ship.position = mouth.place.origin - way * 12.0
		ship.velocity = way * 30.0
		ship.fall = Vector3.ZERO
		ship.basis = Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.9 else Vector3.BACK)
		var passed := false
		for n in 60:
			game.step(STEP)
			if ship.position.distance_to(out.place.origin) < Interior.MOUTH_RADIUS + 6.0:
				passed = true
				break
		var turn: Basis = out.place.basis * mouth.place.basis.inverse()
		_check(passed, "a ship goes into the %s mouth %d and comes out of the other (it is at %s, the mouth at %s)" % [mouth.pair, i, ship.position, mouth.place.origin])
		_check(ship.velocity.normalized().dot(turn * way) > 0.95, "it keeps its speed, turned with the mouths")
		for n in 30:
			game.step(STEP)
		_check(ship.position.distance_to(out.place.origin) > Interior.MOUTH_RADIUS, "it goes on, away from the mouth")
		_check(not game.structures.is_inside_faces(ship.position), "it comes out in the open")


func _test_every_mouth_has_a_partner() -> void:
	for mouth: Interior.Mouth in _world.game.interior.mouths:
		_check(mouth.other >= 0, "the %s mouth has a partner" % mouth.pair)


## A ship fits all along each tunnel and the shaft: nothing that adds rock back blocks them.
## The tunnels are the cylinders that carve, read from the level's scene.
func _test_every_tunnel_is_open() -> void:
	var structures: Structures = _world.game.structures
	var carving: Node = (load(Levels.interior()) as PackedScene).instantiate()
	var tunnels := 0
	for shape in carving.get_children():
		if not (shape is CSGCylinder3D and shape.operation == CSGShape3D.OPERATION_SUBTRACTION):
			continue
		tunnels += 1
		var tube := shape as CSGCylinder3D
		var along := tube.basis.y.normalized()
		# A tunnel's cylinder is longer than its path by its radius, half at each end.
		var half := (tube.height - tube.radius) / 2.0 if tube.name != "Shaft" else tube.height / 2.0 - 10.0
		var blocked := []
		var at := -half
		while at <= half:
			var point := tube.position + along * at
			if not structures.is_clear(point, 3.0):
				blocked.append(point.round())
			at += 1.0
		_check(blocked.is_empty(), "a ship fits all along %s (blocked at %s)" % [tube.name, blocked.slice(0, 3)])
	_check(tunnels > 10, "the test finds the tunnels (%d)" % tunnels)
	carving.free()


func _test_the_minimap_shows_the_mine() -> void:
	var map: Minimap = _world._minimap
	_check(map != null and _world._minimap_panel.visible, "the Mine has a minimap")
	if map != null:
		_check(map.has_cave(), "the minimap shows the rooms and tunnels")


## Each view has its own ball for each mouth. Far from every mouth, no camera draws the other end. Near one, its
## camera draws from the other mouth, and that ball alone shows the picture.
func _test_a_mouth_shows_the_other_end_when_near() -> void:
	var view: PlayerView = _world.views[0]
	var mouths: Array = _world.game.interior.mouths
	_check(view._mouth_balls.size() == mouths.size(), "the view has a ball for each mouth")
	var ship := view.ship
	ship.position = Vector3(0.0, 15.0, 20.0)  # in the hall, far from every mouth
	view.update(0.0)
	_check(view._mouth_viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED, "far from the mouths, no camera draws the other end")
	var mouth: Interior.Mouth = mouths[0]
	ship.position = mouth.place.origin + mouth.place.basis * Vector3(-1.0, 0.0, 0.0) * 12.0
	view.update(0.0)
	_check(view._mouth_viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "near a mouth, its camera draws the other end")
	_check(view._mouth_camera.global_position.distance_to(mouths[mouth.other].place.origin) < 0.01, "the camera is at the other mouth")
	var shows: float = (view._mouth_balls[0].material_override as ShaderMaterial).get_shader_parameter("shows")
	var other_shows: float = (view._mouth_balls[1].material_override as ShaderMaterial).get_shader_parameter("shows")
	_check(shows > 0.9 and other_shows == 0.0, "only the near mouth shows the picture, almost fully at 12 m (%.2f, %.2f)" % [shows, other_shows])
	_check(PlayerView.mouth_shows(PlayerView.MOUTH_STARTS_TO_SHOW) == 0.0 and PlayerView.mouth_shows(PlayerView.MOUTH_SHOWS_FULLY) == 1.0, "the picture fades in between the two distances")


## The ship flies by its velocity alone: a pilot that commands nothing.
## From each room's open place, a bot has a way to every other's, through the tunnels and wormholes.
func _test_paths_join_every_room() -> void:
	var paths: Paths = _world.game.interior.paths
	_check(paths != null and paths.points.size() > 50, "the Mine has paths for bots")
	if paths == null:
		return
	var rooms: Array[int] = []
	for place in _world.game.interior.open_places:
		if _world.game.structures.is_inside_faces(Vector3(place.x, place.y, place.z)):
			continue  # the cistern's centre is a ball of rock
		var seen := paths._seen_from(Vector3(place.x, place.y, place.z))
		_check(not seen.is_empty(), "a bot at %s sees a point of the paths" % Vector3(place.x, place.y, place.z))
		if not seen.is_empty():
			rooms.append(seen[0])
	for from in rooms:
		for to in rooms:
			_check(paths.reaches(from, to), "the paths go from %s to %s" % [paths.points[from], paths.points[to]])


const ROOM_PLACES := {"Vault": Vector3(-172.0, -35.0, 12.0), "Cistern": Vector3(0.0, -20.0, 152.0), "Shaft top": Vector3(0.0, 70.0, -180.0)}


## A bot that starts out of sight of its target flies to where it sees it, in time. The short way to the shaft's
## top from the cistern is through the cyan wormhole.
func _test_a_bot_finds_its_way(from: String, to: String, through_wormhole: bool) -> void:
	var game := _world.game
	var player: Ship = game.players[0]
	_take_control(player)
	player.position = ROOM_PLACES[to]
	player.velocity = Vector3.ZERO
	var bot: Ship = game.bots[0]
	var pilot := bot.pilot as BotPilot
	var targets := pilot.targets
	pilot.targets = []
	pilot.target = player
	bot.position = ROOM_PLACES[from]
	bot.velocity = Vector3.ZERO
	bot.alive = true
	var went_through := false
	var seen := false
	var seconds := 0.0
	while seconds < 40.0 and not seen:
		var before := bot.position
		player.position = ROOM_PLACES[to]
		player.velocity = Vector3.ZERO
		player.health = 1.0
		game.step(STEP)
		seconds += STEP
		went_through = went_through or bot.position.distance_to(before) > 20.0
		seen = pilot._sees and bot.position.distance_to(player.position) < 120.0
	_check(seen, "a bot in the %s finds its way to the %s (after %.0f s it is at %s)" % [from, to, seconds, bot.position])
	if through_wormhole:
		_check(went_through, "it goes through the wormhole on the way")
	pilot.targets = targets


func _take_control(ship: Ship) -> void:
	if ship.pilot.get_script() == Pilot:
		return
	var pilot := Pilot.new()
	ship.add_child(pilot)
	ship.pilot = pilot
