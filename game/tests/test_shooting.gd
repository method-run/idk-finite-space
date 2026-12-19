extends SceneTree
## The shooting test: a host and a joiner in one Godot, without a window, with the lag tool between them. The joiner's
## bot leads its shots at the host's ship, as the joiner draws it. The host's bot dodges. The test measures how many
## hits count with lag, as a share of the hits with no lag. See the plan, "The shooting test".
##
## npm test runs a short test: SHORT_BOLTS bolts for each case. It checks that the parts work, but it fires too few
## bolts to measure the shares. npm run test:shooting runs the whole test: BOLTS bolts for each case, in about 3
## minutes. It also checks the shares in the plan's table.

var _failures := 0
## The true time now, in milliseconds. Every lag tool in a test reads it.
var _now := 0.0
## The fewest bolts that each case fires, in the whole test and in the short test.
const BOLTS := 2000
const SHORT_BOLTS := 300
## The short test fires too few bolts to measure the plan's shares. But each run gives the same result, so it checks
## looser shares, to find a large fault: at least 75 % of the hits with no lag count, and the host refuses at most 5 %
## of the hits. A shooter that aims at the target's place in its own game, behind now, makes 17 to 42 %.
const SHORT_LEAST := 0.75
const SHORT_MOST := 0.05
## The shooter fires from 20 to 120 m away. The test compares the hit rates in each band of distance, because the
## shooter flies a different path in each case. Close shots hit more often, so a case with more close shots would
## seem to hit better.
const BANDS: Array[float] = [20.0, 45.0, 70.0, 95.0, 120.0]
## The longest that one case runs, in milliseconds of game time.
const LONGEST_MSEC := 600000.0
## The shooter's bot fires when its aim passes this close to the lead point, as a share of the target's radius.
const AIM := 0.5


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


## A pilot that leads its shots at another player's ship, as its machine draws them at now. It aims where a bolt meets
## that ship, if that ship keeps its speed. It turns as fast as that point moves, and closes the rest of the angle.
## It keeps a distance that changes every 2 s, and it fires only from 20 to 120 m away.
class LeadPilot extends Pilot:
	var machine: Machine
	var target := 0
	var random := RandomNumberGenerator.new()
	## The distance from the target, in metres, at each step that the pilot fires, by step number. A bolt that
	## the ship fires at a step has that step's number.
	var fire_distances := {}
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
		var to_target := Space.offset(from, machine.now.drawn(target).origin)
		var aim := to_target + (other.velocity + other.fall) * _meet_time(to_target, other.velocity + other.fall,
				ship.shot_speed)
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
		command.fire = ahead > 0.0 and Vector2(to_aim.x, to_aim.y).length() < other.radius * AIM \
				and distance >= 20.0 and distance <= 120.0
		if command.fire:
			fire_distances[machine.step_now] = distance
		return command

	## The time for a bolt at speed to meet a ship at offset that moves at velocity. The bolt does not take the
	## shooter's speed.
	static func _meet_time(offset: Vector3, velocity: Vector3, speed: float) -> float:
		var a := velocity.length_squared() - speed * speed
		var b := 2.0 * offset.dot(velocity)
		var c := offset.length_squared()
		var room := b * b - 4.0 * a * c
		if a >= 0.0 or room < 0.0:
			return 0.0
		return (-b - sqrt(room)) / (2.0 * a)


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
	var full := OS.get_cmdline_user_args().has("full")
	var bolts := BOLTS if full else SHORT_BOLTS
	var cases := [[0.0, 0.0, 0.0], [50.0, 10.0, 1.0], [100.0, 10.0, 1.0], [150.0, 10.0, 1.0]]
	var no_lag: Dictionary = {}
	print("  %d bolts for each case. Hit rate by distance: %s m" % [bolts, " | ".join(_band_names())])
	for case in cases:
		var lag: float = case[0]
		var result := _shoot(lag, case[1], case[2], bolts)
		if lag == 0.0:
			no_lag = result
		var share := _share(result, no_lag)
		var refused_share: float = result["refused"] / float(maxi(result["claimed"], 1))
		var rates: Array[String] = []
		for band in BANDS.size() - 1:
			rates.append("%4.1f %%" % (100.0 * result["hits"][band] / maxf(result["fired"][band], 1.0)))
		print("  %3d ms: %d bolts, %d hits claimed, %d counted, %d refused. Hit rate %s. Share of no lag %.1f %%. Widest hit %.2f m. %.0f s of game in %.0f s."
				% [lag, result["bolts"], result["claimed"], result["counted"], result["refused"], " | ".join(rates),
				share * 100.0, result["widest"], result["game_seconds"], result["wall_seconds"]])
		_check(result["bolts"] >= bolts, "at %d ms of lag, the shooter fires at least %d bolts (%d)"
				% [lag, bolts, result["bolts"]])
		for band in BANDS.size() - 1:
			_check(result["fired"][band] >= bolts / 10, "at %d ms of lag, the shooter fires many bolts from %s m (%d)"
					% [lag, _band_names()[band], result["fired"][band]])
		# Only the shooter's machine claims hits, so every hit that counts hits on the shooter's screen.
		_check(result["counted"] + result["refused"] <= result["claimed"],
				"at %d ms of lag, the host counts only hits that the shooter claims" % lag)
		_check(result["widest"] <= Machine.HIT_MARGIN,
				"at %d ms of lag, no hit that counts passes more than %.1f m outside the ship (%.2f m)"
				% [lag, Machine.HIT_MARGIN, result["widest"]])
		if lag > 0.0 and (lag >= 100.0 or not full):
			var least := (0.95 if lag <= 100.0 else 0.9) if full else SHORT_LEAST
			var most := (0.01 if lag <= 100.0 else 0.02) if full else SHORT_MOST
			_check(share >= least, "at %d ms of lag, at least %d %% of the hits with no lag count (%.1f %%)"
					% [lag, roundi(least * 100.0), share * 100.0])
			_check(refused_share <= most, "at %d ms of lag, the host refuses at most %d %% of the hits (%.1f %%)"
					% [lag, roundi(most * 100.0), refused_share * 100.0])
	Levels.current = 0
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


## The hits that count in a case, as a share of the hits that the same bolts would make at the hit rate with no lag,
## band by band.
func _share(result: Dictionary, no_lag: Dictionary) -> float:
	var hits := 0.0
	var expected := 0.0
	for band in BANDS.size() - 1:
		hits += result["hits"][band]
		expected += result["fired"][band] * no_lag["hits"][band] / maxf(no_lag["fired"][band], 1.0)
	return hits / expected if expected > 0.0 else 0.0


func _band_names() -> Array[String]:
	var names: Array[String] = []
	for band in BANDS.size() - 1:
		names.append("%d to %d" % [BANDS[band], BANDS[band + 1]])
	return names


## The band of a distance, or -1 outside the bands.
func _band(distance: float) -> int:
	for band in BANDS.size() - 1:
		if distance >= BANDS[band] and distance <= BANDS[band + 1]:
			return band
	return -1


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
	var counted := host.hits_counted
	var refused := host.hits_refused
	# The step of each bolt that the shooter fires from now on, and of each of those bolts that hits and counts.
	var shots := {}
	var hits := {}
	host.hit_counted.connect(func(_by: int, fired: int, _target: int) -> void: hits[fired] = true)
	var first := joiner.step_now
	while shots.size() < bolts and _now < LONGEST_MSEC:
		_now += 1.0
		for machine in machines:
			machine.tick(_now)
		for bolt in joiner.now_bolts.bolts:
			if bolt.shooter == joiner.ship and bolt.fired_at > first:
				shots[bolt.fired_at] = true
	# Lets the last bolts land, and the host check their hits.
	_run(machines, _now + 2000.0)
	var fired: Array[int] = []
	var hit: Array[int] = []
	fired.resize(BANDS.size() - 1)
	hit.resize(BANDS.size() - 1)
	for step: int in shots:
		var band := _band(aim.fire_distances.get(step, -1.0))
		if band < 0:
			continue
		fired[band] += 1
		if hits.has(step):
			hit[band] += 1
	var result := {
		"bolts": shots.size(),
		"fired": fired,
		"hits": hit,
		"claimed": joiner.hits_claimed - claimed,
		"counted": host.hits_counted - counted,
		"refused": host.hits_refused - refused,
		"widest": host.widest_hit,
		"game_seconds": _now / 1000.0,
		"wall_seconds": (Time.get_ticks_msec() - wall) / 1000.0,
	}
	for machine in machines:
		machine.leave()
	return result


## Moves the true time on to until_msec, 1 ms at a time. Both machines' clocks are the true time.
func _run(machines: Array[Machine], until_msec: float) -> void:
	while _now < until_msec:
		_now += 1.0
		for machine in machines:
			machine.tick(_now)
