class_name SnakeBotPilot
extends BotPilot
## A bot in Snake. Its ship always flies forward, as every ship does there, so the bot only steers and burns. See Snake.
##
## It steers clear of what would destroy it: the tails, its own too, the rocks, and the hole's accretion disk, and it
## keeps off the wall of a disc. It also keeps out of the way of each ship that burns: that ship's tail will lie along
## its way. The bot crosses that way only where it gets there well before the ship. See _blocked().
##
## Each time it looks, the bot follows the path that its ship would fly to its plan's way: a turn as tight as the ship
## turns, then straight on. When that path has less room than the bot's sight, it tries a fan of ways around its nose,
## and turns to the way with the most room, less a little for each radian off its plan. See _roomiest().
##
## Its plan: when a target is near, the bot heads for a point ahead of the target that it can reach well before the
## target does, and burns, so that its tail crosses the target's way. Else it wanders. It burns only while its path has
## room at burn speed, as a ship that burns turns wider. A better bot looks more often and further ahead, keeps less
## power back, and attacks from further away.

## How long one step of the game is, in seconds. A pilot reads once a step.
const STEP := 1.0 / 60.0
## How often the bot looks, in seconds: at the least skill, and at the most. Short of room, it looks sooner: see SHORT_LOOK.
const SLOWEST_LOOK := 0.15
const FASTEST_LOOK := 0.08
## How far ahead the bot looks, in seconds of flight: at the least skill, and at the most.
const SHORTEST_SIGHT := 1.0
const LONGEST_SIGHT := 1.5
## The fan of ways: this many on each side of the nose, evenly out to WIDEST radians from it.
const SIDE_WAYS := 7
const WIDEST := deg_to_rad(165.0)
## Each radian between a way and the plan's way costs this share of the bot's sight. So of ways with about as much room,
## the bot takes the one nearest its plan.
const OFF_PLAN := 0.1
## Each radian between a way and the way that the bot picked last time costs this share of its sight. So the bot keeps
## to one side of what is in its way, and does not swing from side to side.
const OFF_LAST := 0.1
## How many ways around each rock the bot measures the rock's edge, the first time that it looks. See _rocks_of().
const ROCK_WAYS := 24
## The bot attacks a target nearer than this, in metres: at the least skill, and at the most.
const LEAST_ATTACK := 40.0
const MOST_ATTACK := 90.0
## The leads that the bot tries, in seconds: it heads for where its target will be after the first of them that it can
## reach first. The long leads let a bot behind its target burn past it.
const LEADS: Array[float] = [0.4, 0.7, 1.0, 1.4, 2.0, 2.8]
## The bot heads this far past that point, in metres, so that its tail crosses the target's way.
const PAST := 12.0
## The bot burns only while its path at burn speed has room for its sight, times this.
const BURN_ROOM := 1.2
## The bot keeps this share of its power back: at the least skill, and at the most.
const MOST_KEPT := 0.5
const LEAST_KEPT := 0.15
## A bot that wanders heads a way that swings slowly, up to this many radians each side of where it started.
const WANDER_SWING := 1.2
## How far ahead the bot sees the way of a ship that burns, in seconds, and of one that does not: that ship can light
## its afterburner at any moment.
const FORESEE := 1.2
const FORESEE_RESTING := 0.5
## How far the bot keeps from the hole's accretion disk, in metres, past its ball. The pull bends its way inward.
const DISK_BERTH := 6.0
## The bot crosses the way of a ship that burns only where it gets there this many seconds before that ship.
const FIRST_BY := 0.35
## How wide a ship's tail is, from its spine to its edge, in metres, for the ways of ships that burn: a little more than
## the widest tail.
const TAIL_REACH := 3.5
## Below this share of its sight, the bot is short of room: it looks again after SHORT_LOOK seconds, and does not burn.
const SHORT := 0.6
const SHORT_LOOK := 0.04
## The bot looks along a path at points this far apart, in metres. A tail is wider than this, with a ship's ball around
## it.
const LOOK_STEP := 4.0
## In its last try for a way out, the bot keeps this share of its ball clear. See _roomiest().
const TIGHTEST := 0.6
## The bot keeps this much further from a rock's edge, in metres, as it measures the edge only at ROCK_WAYS ways.
const ROCK_MARGIN := 0.5

## The way that the bot steers to, and whether it burns, since it last looked.
var _way := Vector3.ZERO
var _burn := false
var _until_look := 0.0
## The way that a bot that wanders swings around, as an angle from the level's -z. How long it has flown, in seconds,
## sets the swing: BotPilot's _wander.
var _wander_from := 0.0
## Around the hole of the Gravity well, which way the bot goes: 1 for one way, -1 for the other. Every other bot goes
## the other way, so bots meet.
var _around := 1.0
## How many of these bots have been made. Bots look at different steps, so that they share the work.
static var _made := 0
## The rocks of the level, seen from above, for the structures that they are in: see _rocks_of().
static var _rocks := {}


func _init() -> void:
	_until_look = FASTEST_LOOK * (_made % 4) / 4.0
	_wander_from = TAU * (_made % 7) / 7.0
	_around = 1.0 if _made % 2 == 0 else -1.0
	_made += 1


func read(ship: Ship) -> ShipCommand:
	var command := ShipCommand.new()
	command.thrust = Vector3.FORWARD
	if not ship.alive:
		_way = Vector3.ZERO
		_burn = false
		return command
	_wander += STEP
	_until_look -= STEP
	if _until_look <= 0.0 or _way == Vector3.ZERO:
		_look(ship)
	command.turn.y = TopDown.turn_toward(ship, _way)
	command.boost = _burn
	return command


## Looks around, and picks the way to steer to and whether to burn.
func _look(ship: Ship) -> void:
	_until_look = lerpf(SLOWEST_LOOK, FASTEST_LOOK, skill)
	var game := Game.of(ship)
	var heading := TopDown.flat(ship.forward()).normalized()
	var last := _way if _way != Vector3.ZERO else heading
	_way = heading
	_burn = false
	if game == null:
		return
	var seconds := lerpf(SHORTEST_SIGHT, LONGEST_SIGHT, skill)
	var speed := maxf(TopDown.flat(ship.velocity).length(), Snake.CRUISE_SPEED)
	var plan := _wander_way(ship)
	var attack := _attack_way(ship)
	if attack != Vector3.ZERO:
		plan = attack
	var sight := seconds * speed
	var picked := _roomiest(game, ship, heading, plan, last, speed, sight)
	_way = picked[0]
	if picked[1] < sight * SHORT:
		# Short of room: the bot looks again soon.
		_until_look = SHORT_LOOK
		return
	if attack == Vector3.ZERO or ship.power <= lerpf(MOST_KEPT, LEAST_KEPT, skill):
		return
	var burn_sight := seconds * Snake.BURN_SPEED * BURN_ROOM
	_burn = _room(game, ship, heading, _way, Snake.BURN_SPEED, burn_sight, ship.radius + Snake.MARGIN) >= burn_sight


## The way that a bot that does not attack heads. It swings slowly around a way of its own. Around the hole of the
## Gravity well, it goes around the hole, a way of its own, and out from the hole when it is near the disk.
func _wander_way(ship: Ship) -> Vector3:
	if Space.hole_strength <= 0.0:
		return Vector3.FORWARD.rotated(Vector3.UP, _wander_from + sin(_wander * 0.35) * WANDER_SWING)
	var out := TopDown.flat(ship.position)
	var distance := out.length()
	out = out / distance if distance > 0.001 else Vector3.RIGHT
	var around := Vector3.UP.cross(out) * _around
	var middle := (Snake.DISK_REACH + Space.ball_radius) / 2.0
	return (around + out * clampf((middle - distance) / 15.0, -0.6, 0.6)).normalized()


## The way to a point past where the nearest target will be, when the bot can get there well before the target does.
## Else zero.
func _attack_way(ship: Ship) -> Vector3:
	target = _nearest(ship) if not targets.is_empty() else null
	if target == null:
		return Vector3.ZERO
	var to_target := TopDown.flat(Space.offset(ship.position, target.position))
	if to_target.length() > lerpf(LEAST_ATTACK, MOST_ATTACK, skill):
		return Vector3.ZERO
	var moving := TopDown.flat(target.velocity)
	for lead in LEADS:
		var meet := to_target + moving * lead
		if meet.length() / Snake.BURN_SPEED < lead - FIRST_BY:
			var way := meet.normalized()
			return (meet + way * PAST).normalized()
	return Vector3.ZERO


## The plan's way when its path has room for the bot's sight. Else, of the way that the bot picked last time and a fan
## of ways around the nose, the one with the most room, less OFF_PLAN of the sight for each radian off the plan, and
## OFF_LAST for each radian off the last way. Returns the way and its room. When no way has room, as for a bot that
## flies close beside a tail, it tries again with less room around the ship, and then with no ways of other ships. So
## it still finds the way out.
func _roomiest(game: Game, ship: Ship, heading: Vector3, plan: Vector3, last: Vector3, speed: float, sight: float) -> Array:
	var clear := ship.radius + Snake.MARGIN
	var room := _room(game, ship, heading, plan, speed, sight, clear, true)
	if room >= sight:
		return [plan, room]
	# Each way with its cost, cheapest first. So once a way has room, the costlier ways need no look.
	var ways: Array = [[last, 0.0]]
	for i in range(-SIDE_WAYS, SIDE_WAYS + 1):
		ways.append([heading.rotated(Vector3.UP, WIDEST * i / SIDE_WAYS), 0.0])
	for each: Array in ways:
		each[1] = sight * (OFF_PLAN * (each[0] as Vector3).angle_to(plan) + OFF_LAST * (each[0] as Vector3).angle_to(last))
	ways.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	var best := plan
	var best_room := room
	for tries: Array in [[clear, true], [ship.radius, true], [ship.radius * TIGHTEST, false]]:
		# The first try starts from the plan's way. The others start afresh.
		var first: bool = tries[0] == clear
		best_room = room if first else -1.0
		var best_score := room - OFF_LAST * sight * plan.angle_to(last) if first else -INF
		for each: Array in ways:
			var way: Vector3 = each[0]
			var cost: float = each[1]
			if sight - cost <= best_score:
				# Even with all the room, this way would not win, and nor would any after it.
				break
			var score := _room(game, ship, heading, way, speed, sight, tries[0], tries[1]) - cost
			if score > best_score:
				best = way
				best_room = score + cost
				best_score = score
		if best_room >= LOOK_STEP:
			break
	return [best, best_room]


## How far the ship can fly to a way before it meets what would destroy it, up to reach, in metres: first a turn as
## tight as the ship turns at a speed, then straight on. clear is the room that the ship keeps around it, and foresee
## says whether the ways of other ships count. See _blocked().
func _room(game: Game, ship: Ship, heading: Vector3, way: Vector3, speed: float, reach: float, clear: float,
		foresee := true) -> float:
	var turn := heading.signed_angle_to(TopDown.flat(way), Vector3.UP)
	var radius := speed / Snake.TURN_RATE
	var arc := absf(turn) * radius
	var side := Vector3.UP.cross(heading) * signf(turn)
	var middle := ship.position + side * radius
	var after := heading.rotated(Vector3.UP, turn)
	# The hole's pull moves the ship too: its fall now, and what the pull here adds.
	var fall := TopDown.flat(ship.fall)
	var pull := TopDown.flat(Space.pull(ship.position))
	var distance := LOOK_STEP
	while distance <= reach:
		var time := distance / speed
		var point: Vector3
		if distance < arc:
			point = middle + (ship.position - middle).rotated(Vector3.UP, signf(turn) * distance / radius)
		else:
			point = middle + (ship.position - middle).rotated(Vector3.UP, turn) + after * (distance - arc)
		point += fall * time + pull * (0.5 * time * time)
		if _blocked(game, ship, Space.wrap(point), clear, time, foresee):
			return maxf(distance - LOOK_STEP, 0.0)
		distance += LOOK_STEP
	return reach


## True when the ship's ball, clear around it, at a point after a time in seconds, would meet a tail, a rock, the hole's
## disk, or the wall of a disc. With foresee, also the way of another ship where that ship gets first, or less than
## FIRST_BY after: its tail lies there, or will, if it burns. The way of a ship that burns counts for FORESEE seconds,
## and of one that does not, for FORESEE_RESTING.
func _blocked(game: Game, ship: Ship, point: Vector3, clear: float, time: float, foresee: bool) -> bool:
	if Snake.blocked(game, ship, point, clear):
		return true
	# A ship that is in the berth already looks for the way out of it.
	var berth := Snake.DISK_REACH + clear + DISK_BERTH
	if Space.hole_strength > 0.0 and TopDown.flat(point).length() < berth and TopDown.flat(ship.position).length() >= berth:
		return true
	for rock: Array in _rocks_of(game):
		var from_rock := TopDown.flat(Space.offset(rock[0], point))
		var edges: PackedFloat32Array = rock[1]
		var slot := posmod(floori(atan2(from_rock.z, from_rock.x) / TAU * ROCK_WAYS), ROCK_WAYS)
		if from_rock.length() < maxf(edges[slot], edges[(slot + 1) % ROCK_WAYS]) + ROCK_MARGIN + clear:
			return true
	if not foresee:
		return false
	for other in game.ships:
		if other == ship or not other.alive:
			continue
		var moving := TopDown.flat(other.velocity)
		var from_other := TopDown.flat(Space.offset(other.position, point))
		var speed := moving.length_squared()
		var ahead := FORESEE if other.boosting else FORESEE_RESTING
		var when := clampf(from_other.dot(moving) / speed, 0.0, ahead) if speed > 1.0 else 0.0
		if when < time + FIRST_BY and (from_other - moving * when).length() < clear + TAIL_REACH:
			return true
	return false


## The rocks of the game's level, seen from above: for each, its centre, and how far its edge is from the centre at each
## of ROCK_WAYS ways around it, from +x toward +z. The bot measures them the first time that it looks in a level, with
## lines toward each rock's centre.
static func _rocks_of(game: Game) -> Array:
	var key := game.structures.get_instance_id()
	if _rocks.has(key):
		return _rocks[key]
	var found := []
	for ball in game.structures.balls:
		var centre := Vector3(ball.x, 0.0, ball.z)
		var reach := ball.w + 1.0
		var edges := PackedFloat32Array()
		for i in ROCK_WAYS:
			var way := Vector3(cos(TAU * i / ROCK_WAYS), 0.0, sin(TAU * i / ROCK_WAYS))
			var hit := game.structures.first_hit(Space.wrap(centre + way * reach), -way, reach)
			edges.append(reach - hit if hit < INF else 0.0)
		found.append([centre, edges])
	# One level at a time.
	_rocks.clear()
	_rocks[key] = found
	return found
