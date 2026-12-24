class_name Snake
extends RefCounted
## The rules of Snake, a mode for the top-down levels: the Arena, the Strip, and the Gravity well. Any player can choose
## it, on the start screen and in their menu: see Setup.snake. The other levels play Classic.
##
## In Snake, every ship always flies forward. Its pilot steers it, and can not stop it or brake. No ship has a shield or
## a laser, and the colour buttons do nothing. The afterburner speeds the ship up, and lays its tail: its ribbon, or its
## cube tail. Every tail has one colour, the same for every ship. A full afterburner burns four times as long as in
## Classic, and it refills as in Classic.
##
## A tail keeps at most TAIL_TIME of burn. While the ship burns longer, the far end of its tail fades as the ship lays
## more, so the tail follows the ship, as a snake's does. When the afterburner stops, the tail fades from its far end,
## as in Classic. See Ribbons.longest.
##
## A tail is solid to every ship. A ship that touches a tail is destroyed at once, and the tail's ship gets the kill. A
## ship's own tail destroys it too, and that is no one's kill. But a ship never touches the part of its own tail that it
## laid in the last Ribbons.OWN_SAFE_TIME, as in Classic: that part is right behind it. Nothing else hurts a ship: a
## rock deflects it, as a mirror does light, and turns it to face its new way (see deflect()). A wall only stops it, and the hole's accretion disk in the Gravity well does not burn it. Snake has no
## drones, as there are no shots. The portals, the hole's pull and its wormhole work as in Classic.
##
## Game holds every ship to these rules each step: see hold_to_rules(). Players steer with either stick: see
## TwinStickPilot. Bots steer clear of what destroys them, and burn to cut other ships off: see SnakeBotPilot.

## How fast every ship flies, in metres a second, except while its afterburner burns.
const CRUISE_SPEED := 30.0
## How fast a ship flies while its afterburner burns, in metres a second.
const BURN_SPEED := 50.0
## How fast a ship turns, in radians a second. A half turn takes about 0.9 seconds, so a ship must commit to a turn. At
## cruise speed, a ship turns in a circle about 17 m across, and while it burns, about 29 m across.
const TURN_RATE := 3.5
## How long a full afterburner burns, in seconds: four times as long as in Classic. See Ship.power_burn_time.
const BURN_TIME := 15.0
## How much of its burn a tail keeps, in seconds: 300 m of tail at burn speed. See Ribbons.longest.
const TAIL_TIME := 6.0
## The colour of every tail: white. It shows on the dark floor of each level, and it is unlike any player's colour, the
## Strip's bands, and the hole's disk. The tail's light and shade make it a silver band with a white line down it.
const TAIL_COLOUR := Color(1.0, 1.0, 1.0)
## How hard a ship's engines push, in metres a second per second, at cruise speed and while it burns. Enough that the way
## a ship moves follows its nose through the tightest turn, with a little to spare. See ShipState.move().
const ACCELERATION := CRUISE_SPEED * TURN_RATE * 1.25
const BURN_ACCELERATION := BURN_SPEED * TURN_RATE * 1.25
## room_ahead() looks at points this far apart, in metres. A tail with a ship's ball around it is wider than this.
const LOOK_STEP := 3.0
## room_ahead() keeps this much room, in metres, past the ship's ball.
const MARGIN := 1.0
## A ship that comes back faces the way with the most room, of this many ways around it, out to FACE_REACH metres.
const FACINGS := 16
const FACE_REACH := 60.0


## True in a top-down level while the game plays Snake.
static func active() -> bool:
	return Setup.snake and Levels.is_top_down()


## The name of a mode: "Snake", or "Classic".
static func mode_name(snake: bool) -> String:
	return "Snake" if snake else "Classic"


## Gives a ship Snake's numbers. ShipStats.apply() calls it in Snake, after the stats. Every ship flies alike, so a
## bot's difficulty changes only how well it plays.
static func fit(ship: Ship) -> void:
	ship.max_speed = CRUISE_SPEED
	ship.boost_speed = BURN_SPEED / CRUISE_SPEED
	ship.acceleration = ACCELERATION
	ship.boost_acceleration = BURN_ACCELERATION
	ship.max_turn_rate = TURN_RATE
	ship.turn_acceleration = TURN_RATE * TopDown.TURN_PICKUP
	ship.power_burn_time = BURN_TIME
	ship.has_shield = false
	ship.shield = 0.0


## A rock deflects a ship that hits it: the ship comes off as fast as it went in, at the same angle on the other side of
## normal, the way out of the rock's surface. The ship turns to face its new way, so that its always-forward thrust
## carries it on that way. speed is how fast it hit, straight into the surface. The rock has already taken that speed
## away: see Structures.hold_out().
static func deflect(ship: Ship, normal: Vector3, speed: float) -> void:
	var out := TopDown.flat(normal)
	if out.length() < 0.001:
		return
	ship.velocity += out.normalized() * speed
	var way := TopDown.flat(ship.velocity)
	if way.length() > 0.001:
		ship.basis = Basis.looking_at(way.normalized(), Vector3.UP)
		ship.turn_rate = Vector3.ZERO


## Holds a pilot's command to the rules: the ship flies forward at full thrust, does not fire, and keeps its colour.
## The pilot only steers, and burns the afterburner. Game calls it for every ship, each step.
static func hold_to_rules(command: ShipCommand) -> void:
	command.thrust = Vector3.FORWARD
	command.fire = false
	command.hue = 0.0


## Gives the game's tails Snake's rules: they destroy ships, they keep at most TAIL_TIME of burn, and they have one
## colour. Game calls it as the level starts.
static func set_up_tails(ribbons: Ribbons) -> void:
	ribbons.deadly = true
	ribbons.longest = TAIL_TIME
	ribbons.tail_colour = TAIL_COLOUR


## The way that a player faces where they start: around the middle of the level. So no player flies straight into the
## rock at the middle of the Arena, or into the hole in the Gravity well. In a strip level, along the strip, as
## in Classic.
static func start_way(start: Vector3) -> Vector3:
	var around := Vector3.UP.cross(TopDown.flat(start))
	if Strip.active() or around.length() < 0.001:
		return Vector3.RIGHT
	return around.normalized()


## Turns a ship at a point to face the way that has the most room ahead: see room_ahead(). It tries FACINGS ways around,
## from first. Of ways with as much room, it takes the first.
static func face_open(game: Game, ship: Ship, at: Vector3, first: Vector3) -> void:
	var start := TopDown.flat(first).normalized() if TopDown.flat(first).length() > 0.001 else Vector3.FORWARD
	var best := start
	var best_room := -1.0
	for i in FACINGS:
		var way := start.rotated(Vector3.UP, TAU * i / FACINGS)
		var room := room_ahead(game, ship, at, way, FACE_REACH)
		if room > best_room + 0.001:
			best_room = room
			best = way
	ship.basis = Basis.looking_at(best, Vector3.UP)


## How far a ship can fly from a point along a way before its ball meets what destroys or stops it, up to reach, in
## metres: a tail, a rock, or the wall of a disc. The part of the ship's own tail that it laid
## just now does not count, as it does not for a crash.
static func room_ahead(game: Game, ship: Ship, from: Vector3, way: Vector3, reach: float) -> float:
	var along := TopDown.flat(way)
	if along.length() < 0.001:
		return 0.0
	along = along.normalized()
	var clear := ship.radius + MARGIN
	var room := minf(reach, _rock_room(game, from, along, reach, clear))
	var distance := LOOK_STEP
	while distance <= room:
		if blocked(game, ship, Space.wrap(from + along * distance), clear):
			return maxf(distance - LOOK_STEP, 0.0)
		distance += LOOK_STEP
	return room


## How far a ball of radius clear goes from a point along a way before it meets a rock, up to reach. It checks three
## lines: one down the middle, and one at each side of the ball.
static func _rock_room(game: Game, from: Vector3, along: Vector3, reach: float, clear: float) -> float:
	var side := along.cross(Vector3.UP) * clear
	var hit := INF
	for offset: Vector3 in [Vector3.ZERO, side, -side]:
		hit = minf(hit, game.structures.first_hit(from + offset, along, reach))
	return reach if hit == INF else maxf(hit - clear, 0.0)


## True when a ball of radius clear at a point would meet a tail, or the wall of a disc.
static func blocked(game: Game, ship: Ship, point: Vector3, clear: float) -> bool:
	if Space.outside_ball(point, clear):
		return true
	return game.ribbons.touches(point, clear, ship)
