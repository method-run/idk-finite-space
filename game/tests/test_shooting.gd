extends SceneTree
## The shooting test: a host and a joiner in one Godot, without a window, with the lag tool between them. The joiner's
## bot leads its shots at the host's ship, as the joiner draws it. The host's bot dodges. The test measures how many
## hits count with lag, as a share of the hits with no lag. See the plan, "The shooting test, as built".
##
## The test compares each bolt with a ghost bolt from the same place at the same step. The shooter aims at the target
## that its machine draws. The ghost aims at the true target, in the host's game, with the same error of aim. The test
## flies both against the true target. So the share compares the same shots, and needs few of them.
##
## Run from the repository root: npm test

var _failures := 0
## The true time now, in milliseconds. Every lag tool in a test reads it.
var _now := 0.0
## The fewest bolts that each case fires.
const BOLTS := 500
## The longest that one case runs, in milliseconds of game time.
const LONGEST_MSEC := 1200000.0
## The shooter's bot fires when its aim passes this close to the lead point, as a share of the target's radius.
const AIM := 0.5
## The most steps that the test follows a bolt: farther than 120 m, at the bolt's speed.
const BOLT_STEPS := 60


## A pilot that picks a new thrust in a random direction every 0.2 to 0.6 s. It does not turn, boost, or fire.
class DodgePilot extends Pilot:
	var random := RandomNumberGenerator.new()
	var _thrust := Vector3.ZERO
	var _steps_left := 0

	func read(_ship: Ship) -> ShipCommand:
		if _steps_left <= 0:
			_steps_left = random.randi_range(12, 36)
			_thrust = Vector3(random.randfn(), random.randfn(), random.randfn()).normalized()
		_steps_left -= 1
		var command := ShipCommand.new()
		command.thrust = _thrust
		return command


## Where a shooter aimed for the shot of one step: the target's place and speed that it saw, the step that it saw
## them at, and the muzzle.
class Aim:
	var place := Vector3.ZERO
	var velocity := Vector3.ZERO
	var seen := 0
	var from := Vector3.ZERO


## A pilot that leads its shots at another player's ship, as its machine draws them at now. It aims where a bolt meets
## that ship, if that ship keeps its speed. It turns as fast as that point moves, and closes the rest of the angle.
## It keeps a distance that changes every 2 s, and it fires only from 20 to 120 m away.
class LeadPilot extends Pilot:
	var machine: Machine
	var target := 0
	var random := RandomNumberGenerator.new()
	## Where the pilot aimed, at each step that it fires, by step number. A bolt that the ship fires at a step has
	## that step's number.
	var aims := {}
	## True when the pilot stops firing, at the end of a case.
	var hold_fire := false
	var _distance := 40.0
	var _steps_left := 0
	## The direction to the lead point at the last step, in space, and its step.
	var _last_aim := Vector3.ZERO
	var _last_step := -1

	func read(ship: Ship) -> ShipCommand:
		var command := ShipCommand.new()
		var states := machine.now.states
		if states.size() <= maxi(target, machine.player_number):
			return command
		if _steps_left <= 0:
			_steps_left = 120
			_distance = random.randf_range(15.0, 125.0)
		_steps_left -= 1
		var own := states[machine.player_number]
		var other := states[target]
		var from := own.muzzle(ship)
		var place := machine.now.drawn(target).origin
		var velocity := other.velocity + other.fall
		var to_target := Space.offset(from, place)
		var aim := lead(to_target, velocity, ship.shot_speed)
		# How fast the lead point turns around the shooter, in the shooter's own frame.
		var aim_turn := Vector3.ZERO
		var direction := aim.normalized()
		if _last_step == machine.now.step - 1:
			aim_turn = own.basis.inverse() * (_last_aim.cross(direction) * 1000.0 / Machine.STEP_MSEC)
		_last_aim = direction
		_last_step = machine.now.step
		var to_aim := own.basis.inverse() * aim
		var ahead := -to_aim.z
		var close := Vector3(atan2(to_aim.y, ahead), atan2(-to_aim.x, ahead), 0.0) * 8.0
		command.turn = ((aim_turn + close) / ship.max_turn_rate).clampf(-1.0, 1.0)
		command.turn.z = 0.0
		var distance := to_target.length()
		command.thrust = Vector3(0.0, 0.0, -clampf((distance - _distance) / 8.0, -1.0, 1.0))
		command.boost = distance - _distance > 8.0
		command.fire = not hold_fire and ahead > 0.0 and Vector2(to_aim.x, to_aim.y).length() < other.radius * AIM \
				and distance >= 20.0 and distance <= 120.0
		if command.fire:
			var seen := Aim.new()
			seen.place = place
			seen.velocity = velocity
			seen.seen = machine.now.step
			seen.from = from
			aims[machine.step_now] = seen
		return command

	## The offset from the muzzle to where a bolt at speed meets a ship at offset that moves at velocity. The bolt does
	## not take the shooter's speed.
	static func lead(offset: Vector3, velocity: Vector3, speed: float) -> Vector3:
		var a := velocity.length_squared() - speed * speed
		var b := 2.0 * offset.dot(velocity)
		var c := offset.length_squared()
		var room := b * b - 4.0 * a * c
		if a >= 0.0 or room < 0.0:
			return offset
		return offset + velocity * (-b - sqrt(room)) / (2.0 * a)


## A bolt that the shooter fired, as the host's game has it: its place at the end of the step fired, its direction, and
## its speed.
class Shot:
	var fired := 0
	var start := Vector3.ZERO
	var direction := Vector3.ZERO
	var speed := 0.0


var _started := false


## The machines play in the Mine. Godot bakes the Mine's rock only from the second frame, and each case runs in the
## first frame, so the ships fly in open space, as the plan's model does. The physics space of the structures answers
## questions only once the tree runs, so the cases start on the first frame.
func _process(_delta: float) -> bool:
	if _started:
		return true
	_started = true
	Levels.current = _level_named("Mine")
	_run_all()
	return true


func _level_named(name: String) -> int:
	for number in Levels.ALL.size():
		if Levels.ALL[number]["name"] == name:
			return number
	return 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


func _run_all() -> void:
	var bolts := BOLTS
	print("  %d bolts for each case" % bolts)
	for case in [[0.0, 0.0, 0.0], [50.0, 10.0, 1.0], [100.0, 10.0, 1.0], [150.0, 10.0, 1.0]]:
		var lag: float = case[0]
		var result := _shoot(lag, case[1], case[2], bolts)
		var share: float = result["counted"] / maxf(result["ghost_hits"], 1.0)
		var lost: int = result["claimed"] - result["all_counted"]
		print("  %3d ms: %d bolts. The ghosts hit %d times, and %d hits count: %.1f %%. %d hits claimed, %d refused, %d never checked. %d true hits miss on the shooter's screen. Widest hit %.2f m. %.0f s of game in %.0f s."
				% [lag, result["bolts"], result["ghost_hits"], result["counted"], share * 100.0, result["claimed"],
				result["refused"], lost - result["refused"], result["screen_misses"], result["widest"],
				result["game_seconds"], result["wall_seconds"]])
		_check(result["bolts"] >= bolts, "at %d ms of lag, the shooter fires at least %d bolts (%d)"
				% [lag, bolts, result["bolts"]])
		_check(result["ghost_hits"] >= bolts / 5, "at %d ms of lag, the ghosts hit often (%d)" % [lag, result["ghost_hits"]])
		# The test flies each bolt again against the target's true path. With no lag, the shooter's screen shows the
		# target within a few centimetres, so the test must find nearly the same hits as the host's game. With 3000
		# bolts, 3 of 943 true hits miss on the screen: each passes 4 to 22 cm inside the edge of the ship.
		if lag == 0.0:
			var most_misses := maxi(2, result["true_hits"] / 100)
			_check(result["screen_misses"] <= most_misses and result["counted"] <= result["true_hits"],
					"with no lag, the test finds the same hits as the host's game (%d true hits, %d count)"
					% [result["true_hits"], result["counted"]])
		# Only the shooter's machine claims hits, so every hit that counts hits on the shooter's screen.
		_check(result["all_counted"] + result["refused"] <= result["claimed"],
				"at %d ms of lag, the host counts only hits that the shooter claims" % lag)
		_check(result["widest"] <= Machine.HIT_MARGIN,
				"at %d ms of lag, no hit that counts passes more than %.1f m outside the ship (%.2f m)"
				% [lag, Machine.HIT_MARGIN, result["widest"]])
		var least := 0.99 if lag == 0.0 else (0.95 if lag <= 100.0 else 0.9)
		_check(share >= least, "at %d ms of lag, at least %d %% of the ghosts' hits hit (%.1f %%)"
				% [lag, roundi(least * 100.0), share * 100.0])
		var most := 0.01 if lag <= 100.0 else 0.02
		_check(lost <= most * result["claimed"], "at %d ms of lag, at most %d %% of the claimed hits do not count (%d of %d)"
				% [lag, roundi(most * 100.0), lost, result["claimed"]])
	Levels.current = 0
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


## Plays one case: the joiner shoots at the host's ship, which dodges, until the joiner fires bolts bolts. Returns
## what the case measures.
func _shoot(lag: float, shake: float, lost: float, bolts: int) -> Dictionary:
	_now = 0.0
	var wall := Time.get_ticks_msec()
	var clock := func() -> float: return _now
	var network := LocalNetwork.new()
	var dodge := DodgePilot.new()
	dodge.random.seed = 7
	var host := Machine.host(root, network.join(), dodge, _now)
	var link := Lag.new(network.join(), lag, shake, lost)
	link.clock = clock
	link.random.seed = 1
	var aim := LeadPilot.new()
	aim.random.seed = 3
	var joiner := Machine.join(root, link, aim)
	aim.machine = joiner
	var machines: Array[Machine] = [host, joiner]
	_run(machines, 600.0)
	# Puts the joiner's ship behind the host's, facing it, in the host's game. Every machine takes it from the
	# pictures. The ships have opposite colours, so that no shield blocks a bolt. The target lives through every hit.
	var target := host.game.players[0]
	target.toughness = 1.0e9
	target.hue = 0.5
	var shooter := host.game.players[1]
	shooter.position = target.position + target.basis.z * 40.0
	shooter.basis = target.basis
	shooter.hue = 0.0
	_run(machines, 1200.0)
	var claimed := joiner.hits_claimed
	var all_counted := host.hits_counted
	var refused := host.hits_refused
	# The target's true state at each step, and each bolt that the shooter fires from now on, by step.
	var truth := {}
	var shots := {}
	var counted_hits := {}
	host.hit_counted.connect(func(_by: int, fired: int, _target: int) -> void: counted_hits[fired] = true)
	var first := host.game.step_number
	var last_truth := first
	var shooting := true
	var stop_msec := LONGEST_MSEC
	while _now < stop_msec:
		_now += 1.0
		for machine in machines:
			machine.tick(_now)
		while last_truth < host.game.step_number:
			last_truth += 1
			var state := target.history.state_at(last_truth)
			if state != null:
				truth[last_truth] = state.copy()
		for bolt in host.game.bolts.bolts:
			if bolt.shooter == shooter and bolt.fired_at > first and not shots.has(bolt.fired_at):
				var shot := Shot.new()
				shot.fired = bolt.fired_at
				shot.direction = bolt.direction
				shot.speed = bolt.speed
				shot.start = bolt.position - bolt.direction * _step_length(bolt.speed) \
						* (host.game.step_number - bolt.fired_at)
				shots[bolt.fired_at] = shot
		# Once the shooter fires enough bolts, it stops. The last bolts land, and the host checks their hits.
		if shooting and shots.size() >= bolts:
			shooting = false
			aim.hold_fire = true
			stop_msec = _now + 2000.0
	var true_hits := 0
	var ghost_hits := 0
	var screen_misses := 0
	var counted_shots := 0
	for fired: int in shots:
		var shot: Shot = shots[fired]
		var seen: Aim = aim.aims.get(fired)
		var true_state: ShipState = truth.get(seen.seen) if seen != null else null
		if true_state == null:
			continue
		var hit := _hits(shot.start, shot.direction, shot.speed, fired, truth)
		# The ghost turns the bolt by the angle between the lead point that the shooter saw and the true one.
		var seen_lead := LeadPilot.lead(Space.offset(seen.from, seen.place), seen.velocity, shot.speed)
		var true_lead := LeadPilot.lead(Space.offset(seen.from, true_state.position),
				true_state.velocity + true_state.fall, shot.speed)
		var turn := Quaternion(seen_lead.normalized(), true_lead.normalized())
		var ghost_hit := _hits(shot.start, turn * shot.direction, shot.speed, fired, truth)
		true_hits += int(hit)
		ghost_hits += int(ghost_hit)
		counted_shots += int(counted_hits.has(fired))
		if hit and not counted_hits.has(fired):
			screen_misses += 1
	var result := {
		"bolts": shots.size(),
		"true_hits": true_hits,
		"ghost_hits": ghost_hits,
		"screen_misses": screen_misses,
		"claimed": joiner.hits_claimed - claimed,
		"counted": counted_shots,
		# Every hit that the host counts, also of bolts fired before the test starts to count them, to compare with
		# every claim.
		"all_counted": host.hits_counted - all_counted,
		"refused": host.hits_refused - refused,
		"widest": host.widest_hit,
		"game_seconds": _now / 1000.0,
		"wall_seconds": (Time.get_ticks_msec() - wall) / 1000.0,
	}
	for machine in machines:
		machine.leave()
	return result


## True when a bolt that ends the step fired at start, and flies in direction at speed, passes through the target's
## true hit ball, step by step.
func _hits(start: Vector3, direction: Vector3, speed: float, fired: int, truth: Dictionary) -> bool:
	var length := _step_length(speed)
	for steps in BOLT_STEPS:
		var state: ShipState = truth.get(fired + steps)
		if state == null:
			return false
		var end := start + direction * length * steps
		var to_ship := Space.offset(end - direction * length, state.position)
		var along := clampf(to_ship.dot(direction), 0.0, length)
		if (to_ship - direction * along).length() <= state.radius:
			return true
	return false


func _step_length(speed: float) -> float:
	return speed * Machine.STEP_MSEC / 1000.0


## Moves the true time on to until_msec, 1 ms at a time. Both machines' clocks are the true time.
func _run(machines: Array[Machine], until_msec: float) -> void:
	while _now < until_msec:
		_now += 1.0
		for machine in machines:
			machine.tick(_now)
