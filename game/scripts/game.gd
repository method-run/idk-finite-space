class_name Game
extends Node3D
## The game itself: the ships, the bots, the target drones, the bolts, the ribbons, the hue walls, and the pull of the
## black hole. It keeps the kills and the scores, and it knows when the game is paused.
## Each step, every pilot gives a command, every body moves, every ship fires, and every bolt flies. See step().
##
## The game shows nothing on its own: it has no views, cameras, HUD, or menus. World shows it to the players.
## World reads the game's lists, and the game tells World what happens through its signals.

## Where bolts leave the ship, in the ship's own directions.
const MUZZLE := Ship.MUZZLE
## How far ships come back from the centre in open space, in metres. The dust reaches as far.
const OPEN_DUST_REACH := 250.0
## How far apart along the noodle a vertical hue wall and the horizontal one after it are, in metres.
const WALL_GAP := 100.0
## Where the first player starts in a noodle: off the centre line, where the grid lines of every copy line up.
## The players start a little along the noodle, clear of the rock halfway between the walls. See Levels.
const NOODLE_START := Vector3(7.0, 45.0, -11.0)
## How far apart along the noodle the players start.
const START_SPACING := 60.0
## A body that moves further than this in one step has jumped, as when it comes back, and has no motion for the shift.
const MOST_MOTION := 500.0
## How far from the black hole the players start, each from another side, facing it.
const BLACK_HOLE_START_DISTANCE := 120.0
## How far from the hole the two big rocks orbit, in metres.
const ORBIT_RADIUS := 150.0
## How far the orbit tilts from the disk's plane.
const ORBIT_TILT := deg_to_rad(12.0)
## Where on the orbit the two big rocks start: between the players' starts, and opposite each other.
const ORBIT_STARTS := [PI * 0.25, PI * 1.25]
## How far above or below the accretion disk's plane the players start, seen from the hole.
const BLACK_HOLE_START_ABOVE := deg_to_rad(20.0)
## In a ball level, ships come back and drones and dust are placed no nearer the centre than this, away from the hole.
const BALL_CLEAR_CENTRE := 40.0
## How many random places a ship that comes back tries, to find the one furthest from the other ships.
const RESPAWN_TRIES := 24
## In Snake, a ship comes back at least this far from every tail, in metres, if it finds a place that far. Of those
## places, it takes the one furthest from the other ships.
const SNAKE_TAIL_CLEAR := 30.0
## A ship that hits a structure slower than this, in metres a second straight into it, takes no damage.
const CRASH_SAFE_SPEED := 25.0
## The share of health a crash takes for each metre a second over CRASH_SAFE_SPEED. Head-on at top speed, 45 m/s,
## takes 8%. Head-on on the afterburner, 90 m/s, takes 26%. Crashes are soft, so that players fly close to
## structures and use them as cover.
const CRASH_DAMAGE := 0.004
## How far a random place for a ship, a drone, or the dust keeps from structures, in metres.
const STRUCTURE_CLEARANCE := 5.0

## A new ship is about to enter the game. It is not in the tree yet, so World can add to its looks before it is drawn.
signal ship_made(ship: Ship)
## A body enters the game: a ship or a drone.
signal body_added(body: Body)
## A player's ship leaves the game, because the player drops out.
signal player_removed(ship: Ship)
## Online: a new player took the place of a player who left, with a new ship. See replace_player().
signal player_replaced(old: Ship, ship: Ship)
## A bot's ship leaves the game.
signal bot_removed(bot: Ship)
## A ship fires a bolt.
signal fired(ship: Ship)
## A bolt hits a body. The shooter is the ship that fired it.
signal body_hit(shooter: Ship, body: Body)
## A body is destroyed. The shooter is null when no ship did it, as when the accretion disk burns a ship.
signal body_destroyed(shooter: Ship, body: Body)
## The match is over: a ship won, or nobody did (winner is null). See Match.
signal match_over(winner: Ship)
## A drone bursts into shards.
signal drone_burst(drone: Drone)
## A ship touches the black sphere. It is still where it touched, and goes through the wormhole next.
signal passing_wormhole(ship: Ship)
## A structure that moves joined the level. Its picture is the node.
signal mover_added(picture: Node3D)
## The interior's rock was baked a frame or more after the level opened, so its picture is new in structures.
signal interior_baked

var bodies: Array[Body] = []
var ships: Array[Ship] = []
## The players' ships, in player order.
var players: Array[Ship] = []
## The first player.
var player: Ship:
	get:
		return players[0]
## The ships that bots fly. See Setup.bots.
var bots: Array[Ship] = []
## The game stands still while this is true. World pauses it while half or more of the players, or player 1, have the menu open.
var paused := false
## The number of the last step. The first step is 1. A paused game does not step, so it does not count.
var step_number := 0
## True when the game plays online. Then each step rounds every ship's command to what a message carries, so that each
## ship flies with the same command on every machine. See ShipCommand.round_for_message().
var online := false
## Online, on a joiner: the host's game decides each drone's hits, bursts, and comebacks, and how many drones there
## are, and lays every ribbon. This game deals no damage of its own: not from bolts, shards, ribbons, hue walls,
## crashes, or the disk. It takes each ship's health from the host's pictures. If it dealt its own, a ship that it
## destroyed would come back at once at a new place, when the next picture said it was alive. See Machine.
var follows_host := false:
	set(value):
		follows_host = value
		ribbons.follows_host = value
		hue_walls.follows_host = value

## How the game is won, and the count toward it. Online, the host's game keeps it, and every joiner's game takes it from
## the host. See Machine.
var match_state := Match.new()
var bolts := Bolts.new()
var ribbons := Ribbons.new()
var hue_walls := HueWalls.new()
## The solid structures of the level, such as asteroids.
var structures := Structures.new()
## The rooms, tunnels, and wormholes of a level inside rock, or null. See Levels.interior().
var interior: Interior
## The portals of a strip level, or null. See Portals.
var portals: Portals
var _drones: Array[Drone] = []
## The level's own number of drones, before players join.
var _level_drones := 0
var _random := RandomNumberGenerator.new()
## How long the game has run, in seconds, not counting pauses. The orbits follow it.
var _clock := 0.0


## Gets the level ready: the size of space, the pull of the black hole, the bolts, the ribbons, and the hue walls.
## The game must be in the tree first, so that the bodies are ready when they are added.
func set_up_level() -> void:
	var level := Levels.level()
	Space.size = level["size"]
	Space.ball_radius = Levels.ball_radius()
	# The benchmark and the play tests can leave out the hole's picture, but its pull stays. See World.
	Space.hole_strength = BlackHole.PULL if Levels.has_black_hole() else 0.0
	Space.hole_radius = BlackHole.RADIUS
	Space.planar = Levels.is_top_down()
	if Strip.active():
		# Exactly the strip's way across the screen's loop, so that its far end meets its start on the screen too.
		Space.size.x = Strip.length()
		portals = Portals.for_strip()
		add_child(portals)
	_random.seed = 1
	add_child(bolts)
	add_child(ribbons)
	ribbons.body_destroyed.connect(_on_body_destroyed)
	if Snake.active():
		Snake.set_up_tails(ribbons)
	add_child(structures)
	if Levels.is_noodle():
		_add_hue_walls()
	var rock_radius: float = Levels.level().get("rocks_between_walls", 0.0)
	if rock_radius > 0.0:
		# The walls stand a quarter of the way round the ring from the middle, on each side. So the middle, and the
		# point opposite it, are each halfway between them.
		Asteroids.place(structures, [Vector3.ZERO, Vector3(0.0, Space.size.y / 2.0, 0.0)] as Array[Vector3], rock_radius, _random)
	# The rocks of a top-down level sit on its plane.
	Asteroids.place_on_plane(structures, Levels.level().get("rocks", []), _random)
	if Levels.level().get("orbiters", false):
		_start_orbiters()
	if Levels.interior() != "":
		interior = Interior.new(Levels.interior())
		add_child(interior)
		# Godot works the shapes out once they are in the tree. If it has not yet, the game tries each frame.
		if interior.bake(structures):
			_interior_baked = true
			_move_bodies_out_of_rock()
	bolts.body_destroyed.connect(_on_body_destroyed)
	bolts.body_hit.connect(body_hit.emit)


## Adds the bots and the drones that the level and the settings ask for. Call it after the first players join.
func add_bots_and_drones() -> void:
	Setup.read_command_line()
	_level_drones = Levels.level()["drones"]
	for i in Setup.bots:
		_add_bot()
	retire_drones()


## Online, on the host: adds the drones that the level and the settings ask for, and no bots. Bots online come later.
func add_drones() -> void:
	Setup.read_command_line()
	_level_drones = Levels.level()["drones"]
	retire_drones()


## The drones, retired ones too, in the order that every machine keeps them.
func drones() -> Array[Drone]:
	return _drones


## Online, on a joiner: makes drones until there are count. The host's game says where each is, and which are retired.
func keep_drones(count: int) -> void:
	while _drones.size() < count:
		_add_drone()


## Adds a player's ship, flown by pilot, in the colour and with the handicap of seat.
## Each new player means fewer drones. See retire_drones().
## Returns the new ship, or null when there are already Screens.MOST_PLAYERS players.
func add_player(seat: Seat, pilot: Pilot) -> Ship:
	if players.size() >= Screens.MOST_PLAYERS:
		return null
	var ship := _add_player_ship(players.size(), seat, pilot)
	players.append(ship)
	retire_drones()
	return ship


## Online: a new player takes the place of player number, who left, with a new ship in its seat. The ship can not
## change its kind, so it is a new ship, at the player's start.
func replace_player(number: int, seat: Seat, pilot: Pilot) -> Ship:
	var old := players[number]
	ships.erase(old)
	bodies.erase(old)
	bolts.forget(old)
	ribbons.forget(old)
	# A new player in a left player's place starts the match from 0.
	match_state.forget(old)
	var ship := _add_player_ship(number, seat, pilot)
	players[number] = ship
	player_replaced.emit(old, ship)
	old.queue_free()
	return ship


## Makes the ship of player number, at that player's start.
func _add_player_ship(number: int, seat: Seat, pilot: Pilot) -> Ship:
	var start := Vector3(0.0, number * START_SPACING, 0.0)
	var facing := Basis.IDENTITY
	if interior != null:
		var spawn := interior.spawns[number % interior.spawns.size()]
		start = spawn.origin
		facing = spawn.basis
	elif Levels.is_noodle():
		start += NOODLE_START
	elif Strip.active():
		start = Strip.start_of(number)
	elif Levels.is_top_down():
		start = TopDown.start_of(number)
	elif Levels.has_black_hole():
		var angle := number * TAU / Screens.MOST_PLAYERS
		# Above or below the disk's plane, in turn, so that each player sees the disk as an oval, not edge on.
		var up := BLACK_HOLE_START_ABOVE * (1.0 if number % 2 == 0 else -1.0)
		start = Vector3(sin(angle) * cos(up), sin(up), cos(angle) * cos(up)) * BLACK_HOLE_START_DISTANCE
	var ship := _add_ship(start, seat.colour_value(), Energy.hue_of(seat.colour_value()), pilot, 1.0, seat.ship_kind)
	ShipStats.for_player().with_handicap(seat.handicap).apply(ship)
	if Snake.active():
		# Every ship flies from the start, so no player faces the middle of the level.
		ship.basis = Basis.looking_at(Snake.start_way(start), Vector3.UP)
	elif Strip.active():
		# Along the strip, every player the same way.
		ship.basis = Basis.looking_at(Vector3.RIGHT, Vector3.UP)
	elif Levels.has_black_hole() or Levels.is_top_down():
		ship.basis = Basis.looking_at(-start, Vector3.UP)
	elif interior != null:
		ship.basis = facing
	return ship


## Takes a player's ship out of the game. The players after them move up a number.
func remove_player(ship: Ship) -> void:
	players.erase(ship)
	ships.erase(ship)
	bodies.erase(ship)
	bolts.forget(ship)
	ribbons.forget(ship)
	match_state.forget(ship)
	player_removed.emit(ship)
	ship.queue_free()
	retire_drones()


## How many drones are in the game with this many players: each extra player takes away a quarter of the level's drones,
## unless a player set the number. See Setup.drone_count().
static func drone_count(level_drones: int, player_count: int) -> int:
	return Setup.drone_count(level_drones, player_count)


## Makes as many drones as the game needs now, and retires the rest. A retired drone flies off and stays away.
func retire_drones() -> void:
	if follows_host:
		return
	var keep := drone_count(_level_drones, players.size())
	while _drones.size() < keep:
		_add_drone()
	for i in _drones.size():
		_drones[i].retire(i >= keep)


## Sets how many bots there are, adds bots or takes them out to match, and keeps the number in Setup.bots.
func set_bot_count(count: int) -> void:
	Setup.bots = count
	while bots.size() < count:
		_add_bot()
	while bots.size() > count:
		_remove_bot()


## Sets how hard every bot is. The bots start again with their new ships.
func set_difficulty(difficulty: int) -> void:
	Setup.difficulty = difficulty
	Setup.bot_difficulties.clear()
	for i in bots.size():
		_remove_bot()
	for i in Setup.bots:
		_add_bot()


## Sets whether bots attack every ship, other bots too, or only the players.
func set_bots_fight(fight: bool) -> void:
	Setup.bots_fight = fight
	for bot in bots:
		(bot.pilot as BotPilot).targets = ships if Setup.bots_fight else players


## Changes the number of drones by one step, up or down. See Setup.step_drones().
func step_drones(direction: int) -> void:
	Setup.step_drones(direction)
	retire_drones()


## Gives a player's ship the health and firepower of this handicap. See ShipStats.
func set_handicap(ship: Ship, steps: int) -> void:
	ShipStats.for_player().with_handicap(steps).apply(ship)


## Gives a ship a new colour: its body and its shots.
func paint(ship: Ship, colour: Color) -> void:
	ship.set_colour(colour)
	ship.set_hue(Energy.hue_of(colour))


## The seat of a player's ship. A ship that has none, such as a test's, gets a seat that belongs to no one.
func seat_of(ship: Ship) -> Seat:
	var pilot := ship.pilot as PlayerPilot
	if pilot != null:
		return pilot.seat
	if not ship.has_meta(&"seat"):
		ship.set_meta(&"seat", Seat.new())
	return ship.get_meta(&"seat")


## Starts the count of steps at number, as when a joiner's game starts in a game that has run that long. The game's
## clock, and the big rocks that orbit the hole with it, start there too.
func start_at(number: int, delta: float) -> void:
	step_number = number
	_clock = number * delta
	# The ribbons' times are the host's, from the host's first step.
	ribbons.time = number * delta
	_move_orbiters()


## Moves the game on by delta seconds: ships, drones, bolts, and ribbons. While the game is paused, nothing moves.
## Each step has a number, and each ship keeps its last quarter second of commands and states. See ShipHistory.
func step(delta: float) -> void:
	if paused:
		return
	step_number += 1
	_clock += delta
	_move_orbiters()
	var snake := Snake.active()
	for ship in ships:
		ship.command = ship.pilot.read(ship)
		if snake:
			Snake.hold_to_rules(ship.command)
		if online:
			ship.command.round_for_message()
	for body in bodies:
		structures.push_out(body)
		if body is Ship:
			set_frame(body, structures)
		var before := body.position
		body.step(delta)
		body.position = Space.wrap(body.position)
		if Space.planar and body is Ship:
			TopDown.hold_on_plane(body)
		_crash(body, structures.hold_out(body, before))
		hold_in_ball(body)
		_pass_through_hole(body)
		if interior != null and body is Ship and body.alive and interior.pass_through(body):
			ribbons.cut(body)
		if portals != null and body is Ship and body.alive and portals.pass_through(body):
			ribbons.cut(body)
		_burn_in_disk(body, delta)
		body.motion = Space.offset(before, body.position) / delta if body.alive else Vector3.ZERO
		if body.motion.length() > MOST_MOTION:
			body.motion = Vector3.ZERO
		body.show_motion()
	for drone in _drones:
		drone.sense(ships, delta, not follows_host)
		for ship in ships:
			Drone.bump(ship, drone)
	ribbons.step(delta, ships, bodies)
	hue_walls.step(delta, ships)
	# In Snake, no ship has a laser.
	if not snake:
		for ship in ships:
			_fire(ship, delta)
	# Online, the game never looks for a hit of a ship's bolt on a ship: the shooter's machine claims each hit, and
	# the host's game checks it. See Machine.
	bolts.step(delta, _bodies_for_bolts(), _barriers(), structures, _bodies_for_shards())
	var in_flight := bolts.in_flight()
	for ship in ships:
		ship.bolts_in_flight = in_flight.get(ship, 0)
		ship.update_shield()
		ship.history.record(step_number, ship)


## What bolts pass through or stop on, besides bodies and structures: ribbons and hue walls take a share of a bolt,
## and a portal stops it.
func _barriers() -> Array:
	return [ribbons, hue_walls] if portals == null else [ribbons, hue_walls, portals]


## The bodies that bolts can hit: all of them, but online, not the ships.
## How far a ship's shot flies before it stops on a body or a structure, up to its range: where the reticle's dot goes.
func aim_reach(ship: Ship) -> float:
	return shot_reach(ship, bodies, structures)


## Each view asks it every frame, so it tests only the copies of each body near the line. See Space.first_hit_near_line().
static func shot_reach(ship: Ship, targets: Array[Body], walls: Structures) -> float:
	var reach := ship.shot_range
	if walls != null:
		reach = minf(reach, walls.first_hit(ship.position, ship.forward(), reach))
	return Space.first_hit_near_line(ship.position, ship.forward(), reach, targets, ship).distance


## The bodies that a drone's shards can hit: all of them, on the host too, because no shooter's machine claims a
## shard's hit. On a joiner, none: the host's game decides.
func _bodies_for_shards() -> Array[Body]:
	if follows_host:
		var none: Array[Body] = []
		return none
	return bodies


## The bodies that bolts can hit. Online, not the ships: see Machine. On a joiner, none: the host's game decides every
## hit on a drone.
func _bodies_for_bolts() -> Array[Body]:
	if not online:
		return bodies
	var targets: Array[Body] = []
	if follows_host:
		return targets
	for body in bodies:
		if not body is Ship:
			targets.append(body)
	return targets


## A place for a ship that comes back: of a few random places in the level, the one furthest from the other ships.
## In Snake, a place clear of the tails comes first: see SNAKE_TAIL_CLEAR. The ship also turns to the way with the most
## room, as it starts to fly at once.
func respawn_place(ship: Ship) -> Vector3:
	var snake := Snake.active()
	var best := ship.home
	var best_distance := -1.0
	# In Snake, room from the tails comes first, and places with as much room compare by the other ships.
	var best_room := -1.0
	for i in RESPAWN_TRIES:
		# Inside rock, ships come back only where players start: places known to be open.
		var place := interior.spawns[i % interior.spawns.size()].origin if interior != null \
				else random_point(OPEN_DUST_REACH * 0.5)
		var nearest := INF
		for other in ships:
			if other != ship and other.alive:
				nearest = minf(nearest, Space.offset(place, other.position).length())
		var room := ribbons.room_at(place, SNAKE_TAIL_CLEAR) if snake else 0.0
		if room > best_room or (room == best_room and nearest > best_distance):
			best = place
			best_distance = nearest
			best_room = room
	if snake:
		Snake.face_open(self, ship, best, ship.forward())
	return best


## A random point in the noodle. In open space, a random point in a box that reaches open_reach each way.
## In a ball level, a random point in the ball, within open_reach of the centre and at least clear from it. In a disc,
## such as the Gravity well, a random point on its plane, clear of the hole's accretion disk too.
## The game's own random numbers give it, so that the drones and the dust are in the same places each time.
## It is never inside a structure: it keeps STRUCTURE_CLEARANCE from them.
func random_point(open_reach: float, clear := BALL_CLEAR_CENTRE) -> Vector3:
	for i in 50:
		var point := _random_point(open_reach, clear)
		if structures.is_clear(point, STRUCTURE_CLEARANCE) and not structures.is_inside_faces(point):
			return point
	return _random_point(open_reach, clear)


func _random_point(open_reach: float, clear: float) -> Vector3:
	if interior != null:
		return interior.random_point(_random)
	if Space.ball_radius > 0.0:
		var reach := minf(open_reach, Space.ball_radius - 5.0)
		if Space.planar:
			# A disc. Its points keep clear of the hole's accretion disk too, which burns all of the plane there.
			return GravityWell.random_point(_random, maxf(clear, GravityWell.CLEAR), reach)
		while true:
			var inside := Vector3(_random.randf_range(-reach, reach), _random.randf_range(-reach, reach), _random.randf_range(-reach, reach))
			if inside.length() <= reach and inside.length() >= clear:
				return inside
	var point := Vector3.ZERO
	for axis in 3:
		var half := Space.size[axis] / 2.0 if Space.loops(axis) else open_reach
		point[axis] = _random.randf_range(-half, half)
	if Space.planar:
		point.y = 0.0
	return point


func _add_drone() -> void:
	var drone := Drone.new()
	if online:
		drone.pick_with(_random)
	drone.position = _random_drone_position(drone)
	drone.burst.connect(_on_drone_burst)
	_add_body(drone)
	_drones.append(drone)


## Adds a bot, with its own difficulty: see Setup.difficulty_of(). The first starts at a fixed place, and the others
## at random places, away from other ships.
## For tests of the black hole, "divers" makes bots dive into the hole again and again. See DiverPilot. A diver flies
## in 3D, so a top-down level has none.
func _add_bot() -> void:
	var diving := Levels.has_black_hole() and not Levels.is_top_down() and "divers" in OS.get_cmdline_user_args()
	var pilot: BotPilot
	if diving:
		pilot = DiverPilot.new()
	elif Snake.active():
		pilot = SnakeBotPilot.new()
	elif Levels.is_top_down():
		pilot = PlanarBotPilot.new()
	else:
		pilot = BotPilot.new()
	pilot.targets = ships if Setup.bots_fight else players
	pilot.interior = interior
	var skill := Setup.skill_of(bots.size())
	pilot.skill = skill
	# In Snake, every ship flies alike, a bot's too: its difficulty changes only how well it plays.
	var stats := ShipStats.for_player() if Snake.active() else ShipStats.for_bot(skill)
	if diving:
		# A diver flies as fast as a player, to fall in at any speed.
		var player := ShipStats.for_player()
		stats.max_speed = player.max_speed
		stats.max_turn_rate = player.max_turn_rate
	var start := Vector3(0.0, NOODLE_START.y + 90.0, 10.0) if Levels.is_noodle() else Vector3(30.0, 10.0, -80.0)
	var bot := _add_ship(start, Palette.BOT, Palette.BOT_HUE, pilot, stats.size, ShipKinds.BOT)
	stats.apply(bot)
	if not bots.is_empty() or interior != null or Levels.is_top_down():
		bot.position = respawn_place(bot)
	bots.append(bot)


## Takes the last bot out of the game.
func _remove_bot() -> void:
	if bots.is_empty():
		return
	var bot: Ship = bots.pop_back()
	ships.erase(bot)
	bodies.erase(bot)
	bolts.forget(bot)
	ribbons.forget(bot)
	bot_removed.emit(bot)
	bot.queue_free()


## Nothing can leave a ball level. A body that reaches the wall stops there, and a ship loses the speed that takes it
## outward, so it slides along the wall. body is a Body, or a ShipState that a machine steps by itself.
static func hold_in_ball(body: Object) -> void:
	if not Space.outside_ball(body.position, body.radius):
		return
	var outward: Vector3 = body.position.normalized()
	body.position = Space.into_ball(body.position, body.radius)
	if body is Ship or body is ShipState:
		var ship = body
		ship.velocity -= outward * maxf(ship.velocity.dot(outward), 0.0)
		ship.fall -= outward * maxf(ship.fall.dot(outward), 0.0)
	elif body is Drone:
		body.home = Space.into_ball(body.home, body.radius)


## A ship that reaches the black sphere goes through the wormhole at the centre. See Wormhole.
func _pass_through_hole(body: Body) -> void:
	if body is Ship and body.alive and Space.in_hole(body.position):
		ribbons.cut(body)
		passing_wormhole.emit(body)
		Wormhole.pass_through(body)


## A ship that touches the accretion disk burns, more near its inside edge. A ship that it destroys counts as no kill.
## The kinds of big rock that orbit the hole, in the order of structures.movers.
const ORBITERS := [BigRock.FIRST, BigRock.SECOND]
## The big rocks' surfaces, as mesh arrays, in the order of ORBITERS: null until made. Each takes most of a second
## to make, so other threads make them, and the game keeps them for the next time the level opens.
static var _orbiter_surfaces: Array = []
## The other threads' tasks that make the surfaces.
var _orbiter_tasks: Array[int] = []
## Drones and dust can be placed before the interior's rock is baked, so some can be inside it. Drones move out.
func _move_bodies_out_of_rock() -> void:
	for body in bodies:
		if structures.is_inside_faces(body.position):
			body.position = random_point(0.0)
			body.home = body.position


## True once the interior's rock is in structures.
var _interior_baked := false
## The frame on which the level asked for the big rocks, or -1 when they are added or not wanted.
var _orbiters_asked_on := -1


## Starts to make the big rocks on other threads. The game adds them when they are ready: see _process().
func _start_orbiters() -> void:
	_orbiter_surfaces.resize(ORBITERS.size())
	_orbiters_asked_on = Engine.get_process_frames()
	for n in ORBITERS.size():
		if _orbiter_surfaces[n] == null:
			_orbiter_tasks.append(WorkerThreadPool.add_task(func() -> void:
				_orbiter_surfaces[n] = BigRock.surface(5, ORBITERS[n])))


## Adds the big rocks when their surfaces are ready. On a Mac, with Metal, making their meshes before the first frame
## turns the hole's bent light black. So the game waits at least until the frame after the level asked for them.
## Vulkan, as on the Steam Deck, does not need this.
func _process(_delta: float) -> void:
	if interior != null and not _interior_baked:
		_interior_baked = interior.bake(structures)
		if _interior_baked:
			_move_bodies_out_of_rock()
			interior_baked.emit()
	if _orbiters_asked_on < 0 or Engine.get_process_frames() <= _orbiters_asked_on:
		return
	for task in _orbiter_tasks:
		if not WorkerThreadPool.is_task_completed(task):
			return
	_add_orbiters()


## A task that is not waited for leaks, so a game that ends before the rocks are made waits for them.
func _exit_tree() -> void:
	_wait_for_orbiter_tasks()


func _wait_for_orbiter_tasks() -> void:
	for task in _orbiter_tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	_orbiter_tasks.clear()


## Adds the two big rocks that orbit the hole, at once: it waits for the other threads, or makes a surface itself if
## no thread has. A ship or a drone inside either rock moves away.
func _add_orbiters() -> void:
	_wait_for_orbiter_tasks()
	_orbiters_asked_on = -1
	_orbiter_surfaces.resize(ORBITERS.size())
	for n in ORBITERS.size():
		if _orbiter_surfaces[n] == null:
			_orbiter_surfaces[n] = BigRock.surface(5, ORBITERS[n])
		structures.add_mover(BigRock.mesh_of(_orbiter_surfaces[n]), Looks.solid(Asteroids.ROCK))
	_move_orbiters()
	for picture in structures.movers:
		mover_added.emit(picture)
	for body in bodies:
		if not structures.is_clear(body.position, body.radius):
			body.position = random_point(OPEN_DUST_REACH * 0.5)


## Moves the structures that orbit the hole to where they are at this time. Each keeps one face to the hole.
## They go as fast as the hole's pull asks for their distance.
func _move_orbiters() -> void:
	var turn_rate := sqrt(Space.hole_strength / pow(ORBIT_RADIUS, 3.0))
	var plane := Basis(Vector3.RIGHT, ORBIT_TILT)
	for number in structures.movers.size():
		var angle: float = ORBIT_STARTS[number % ORBIT_STARTS.size()] + turn_rate * _clock
		var place := plane * Vector3(cos(angle), 0.0, sin(angle)) * ORBIT_RADIUS
		var velocity := plane * Vector3(-sin(angle), 0.0, cos(angle)) * ORBIT_RADIUS * turn_rate
		structures.move(number, Transform3D(Basis.looking_at(-place, plane.y), place), velocity)


## How near a big rock's centre a ship rides along with it fully, and how far from it the
## carrying stops, in metres.
const CARRY_NEAR := 50.0
const CARRY_FAR := 110.0


## Sets how a ship coasts. In the black hole level, a ship near a big rock rides along with it, so that the player
## can hold still beside it: see CARRY_NEAR. Elsewhere, and far from the rocks, a ship that coasts slows to a stop.
## With Setup.real_inertia, a ship in the black hole level keeps its speed instead.
## The ship is a Ship or a ShipState, so that a machine that steps a ship again sets its frame the same way.
static func set_frame(ship: Object, structures: Structures) -> void:
	ship.frame = Vector3.ZERO
	ship.frame_hold = 0.0
	ship.frame_spin = Vector3.ZERO
	ship.inertia = Space.hole_strength > 0.0 and Setup.real_inertia
	if Space.hole_strength <= 0.0 or ship.inertia:
		return
	for number in structures.movers.size():
		var centre := structures.movers[number].position
		var hold := 1.0 - smoothstep(CARRY_NEAR, CARRY_FAR, ship.position.distance_to(centre))
		if hold > ship.frame_hold:
			# The rock turns as it orbits, to keep one face to the hole, so a ship beside it moves with that turn too.
			ship.frame = (structures.mover_velocity(number) + _orbit_spin(ORBIT_RADIUS).cross(ship.position - centre)) * hold
			ship.frame_hold = hold
			# The ship turns with the rock too, so that the rock does not slowly turn in front of the player.
			ship.frame_spin = _orbit_spin(ORBIT_RADIUS) * hold


## The spin of an orbit this far from the hole, in the big rocks' plane: its axis, as long as its turn rate in radians
## a second.
static func _orbit_spin(distance: float) -> Vector3:
	var turn_rate := sqrt(Space.hole_strength / pow(maxf(distance, 1.0), 3.0))
	return Basis(Vector3.RIGHT, ORBIT_TILT) * Vector3.DOWN * turn_rate


## A ship that hits a structure hard takes damage. Only the speed straight into the surface counts, so a ship that
## slides along a structure at a shallow angle takes little. Nobody gets the kill. Some levels have no crash damage.
## In Snake, a crash does no harm: the rock deflects the ship. See Snake.deflect().
func _crash(body: Body, speed: float) -> void:
	if follows_host:
		return
	if Snake.active():
		if body is Ship and body.alive and speed > 0.0:
			Snake.deflect(body, structures.last_normal, speed)
		return
	if Levels.crash_damage() and body is Ship and body.alive and speed > CRASH_SAFE_SPEED:
		var damage := (speed - CRASH_SAFE_SPEED) * CRASH_DAMAGE
		if body.take_damage(damage):
			_on_body_destroyed(null, body)


## A ship that touches the hole's accretion disk burns. Nobody gets the kill. In Snake, the disk does no harm.
func _burn_in_disk(body: Body, delta: float) -> void:
	if follows_host or Snake.active() or not (body is Ship and body.alive and Space.hole_strength > 0.0):
		return
	var heat := BlackHole.disk_heat(body.position, body.radius)
	if heat <= 0.0:
		return
	var damage := BlackHole.DISK_BURN * heat * delta
	if body.take_damage(damage):
		_on_body_destroyed(null, body)


## While the pilot holds fire, the ship fires a bolt each time it has reloaded.
func _fire(ship: Ship, delta: float) -> void:
	ship.reload = maxf(ship.reload - delta, 0.0)
	if not (ship.alive and ship.command.fire) or ship.reload > 0.0:
		return
	if ship.laser_range() < Ship.SPUTTER_RANGE:
		# The laser sputters: it glows softly, and throws sparks, so that the pilot sees that it goes nowhere.
		ship.sputter = 1.0
		bolts.sparks(ship.position + ship.basis * MUZZLE * ship.size, ship.forward(), ship.velocity, ship.hue)
	if ship.laser_range() < 1.0:
		return  # with no power, there is no laser
	bolts.fire(ship, ship.position + ship.basis * MUZZLE * ship.size, step_number)
	fired.emit(ship)
	ship.reload = 1.0 / ship.fire_rate


## Counts kills: a ship that a player destroys is a kill for them, and destroying yourself takes one away.
## A drone counts on its own.
func _on_body_destroyed(shooter: Ship, body: Body) -> void:
	body_destroyed.emit(shooter, body)
	if not follows_host and match_state.note_destroyed(shooter, body, ships):
		match_over.emit(match_state.winner)
	if not shooter in players:
		return
	var seat := seat_of(shooter)
	if body is Drone:
		seat.drones += 1
	elif body == shooter:
		seat.kills -= 1
	elif body is Ship:
		seat.kills += 1


## A drone bursts: it throws shards of its colour.
func _on_drone_burst(drone: Drone) -> void:
	drone_burst.emit(drone)
	bolts.spray(drone.position, drone.hue, drone.pieces(), Drone.SHARD_SPEED, Drone.SHARD_REACH, Drone.SHARD_DAMAGE,
			_random if online else null)


## Hue walls across the noodle, for testing how ships and bolts meet energy of a colour. Each covers the middle
## half of the noodle's width. A quarter of the way around the hoop each way there is a vertical wall, and
## WALL_GAP further on, a horizontal one of the same colour: red one way, and the opposite colour the other.
func _add_hue_walls() -> void:
	add_child(hue_walls)
	hue_walls.body_destroyed.connect(_on_body_destroyed)
	for way in [1.0, -1.0]:
		var hue := 0.0 if way > 0.0 else 0.5
		var y: float = way * Space.size.y / 4.0
		hue_walls.add(y, hue, 2, 0.0, Space.size.z / 4.0)
		hue_walls.add(y + way * WALL_GAP, hue, 0, 0.0, Space.size.x / 4.0)


func _add_ship(at: Vector3, colour: Color, hue: float, pilot: Pilot, size := 1.0, kind := ShipKinds.DEFAULT) -> Ship:
	var ship := Ship.new()
	ship.kind = kind
	ship.size = size
	ship.position = at
	ship.colour = colour
	ship.set_hue(hue)
	ship.pilot = pilot
	if Levels.is_noodle():
		ship.shot_range = Space.SHOT_RANGE
		# Face along the noodle, with the middle of the hoop above.
		ship.basis = Basis.looking_at(Vector3.UP, Vector3.LEFT)
	elif Levels.is_top_down():
		ship.shot_range = TopDown.shot_range()
	ship.add_child(pilot)
	ship.respawn_place = respawn_place.bind(ship)
	ship_made.emit(ship)
	_add_body(ship)
	ships.append(ship)
	return ship


## The game that a node is in, such as a ship, or null.
static func of(node: Node) -> Game:
	while node != null and not node is Game:
		node = node.get_parent()
	return node as Game


func _add_body(body: Body) -> void:
	add_child(body)
	bodies.append(body)
	body_added.emit(body)


func _random_drone_position(drone: Drone) -> Vector3:
	if GravityWell.active():
		# Clear of the wall, of the hole's disk, and of where players start, by as far as the drone sways, and its
		# radius.
		var keep := drone.wander + drone.radius
		var point := Vector3.ZERO
		for i in 20:
			point = random_point(Space.ball_radius - keep - 2.0, GravityWell.CLEAR + keep)
			if GravityWell.clear_of_starts(point, GravityWell.START_CLEAR + keep):
				break
		return point
	if Levels.is_noodle() or interior != null or Levels.is_top_down():
		return random_point(0.0)
	return _random_direction() * _random.randf_range(30.0, 120.0)


func _random_direction() -> Vector3:
	var direction := Vector3(_random.randfn(), _random.randfn(), _random.randfn())
	return direction.normalized() if direction.length() > 0.001 else Vector3.FORWARD
