extends SceneTree
## Checks the colours of energy: how shields, ribbons, and hue walls block by colour, how pilots sweep their
## colour, and how drones tick, burst, throw shards, and bounce ships.
## Run from the repository root: npm test

const NOODLE := Vector3(80.0, 1500.0, 80.0)
const STEP := 1.0 / 60.0

var _failures := 0


func _init() -> void:
	Space.size = Vector3.ZERO
	_test_the_colour_rule()
	_test_a_pilot_sweeps_the_colour()
	_test_a_shield_blocks_bolts_by_colour()
	_test_a_drone_pops_in_a_few_shots()
	_test_a_drone_ticks_dings_and_bursts()
	_test_shards_hurt_and_shields_block_them_by_colour()
	_test_a_ship_bounces_off_a_drone()
	_test_a_drone_is_a_d20()
	_test_hue_walls()
	_test_a_bot_sweeps_to_attack_or_defend()
	Space.size = Vector3.ZERO
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


func _test_the_colour_rule() -> void:
	_check(Energy.block(0.1, 0.1) == 1.0, "a colour blocks itself")
	_check(Energy.block(0.0, Energy.SAME_ARC / 2.0) == 1.0, "a colour at the edge of the same-colour arc is blocked")
	_check(Energy.block(0.97, 0.02) == 1.0, "the colour wheel wraps around")
	_check(Energy.block(0.0, 0.5) == 0.0, "the opposite colour is not blocked")
	var quarter := Energy.block(0.0, 0.25)
	_check(quarter > 0.5 and quarter < 0.6, "a quarter of the wheel away, a little over half is blocked")
	_check(Energy.block(0.0, 0.3) > Energy.block(0.0, 0.4), "the further apart, the less is blocked")


func _test_a_pilot_sweeps_the_colour() -> void:
	var ship := Ship.new()
	ship.set_hue(0.2)
	ship.command.hue = 1.0
	for i in 60:
		ship.step(STEP)
	_check(is_equal_approx(ship.hue, 0.2 + 1.0 / Energy.SWEEP_TIME), "holding a sweep for a second turns the colour half way round the wheel")
	_check(ship.shot_colour.is_equal_approx(Energy.colour(ship.hue)), "the ship's shots take its colour")
	ship.command.hue = -1.0
	for i in 120:
		ship.step(STEP)
	_check(absf(ship.hue - (0.2 + 1.0 / Energy.SWEEP_TIME)) < 0.001, "sweeping back for two seconds goes once round the wheel")
	ship.free()


## A ship at the origin that faces +z, with a full shield, hit by bolts from in front.
func _test_a_shield_blocks_bolts_by_colour() -> void:
	var damage := {}
	for apart in [0.0, 0.25, 0.5]:
		var target := Ship.new()
		target.basis = Basis.looking_at(Vector3.BACK, Vector3.UP)
		target.set_hue(0.3)
		target.update_shield()
		var shooter := Ship.new()
		shooter.position = Vector3(0.0, 0.0, 30.0)
		shooter.basis = Basis.looking_at(Vector3.FORWARD, Vector3.UP)
		shooter.set_hue(0.3 + apart)
		var bolts := Bolts.new()
		bolts.fire(shooter, shooter.position + Vector3.FORWARD * 3.0)
		var bodies: Array[Body] = [target]
		for i in 30:
			bolts.step(STEP, bodies)
		damage[apart] = 1.0 - target.health
		for node in [target, shooter, bolts]:
			node.free()
	_check(damage[0.0] == 0.0, "a shield blocks all of a bolt of its own colour")
	_check(damage[0.25] > 0.0 and damage[0.25] < damage[0.5], "a shield blocks part of a bolt of a near colour")
	_check(is_equal_approx(damage[0.5], 0.1), "a bolt of the opposite colour goes through a shield whole")


func _test_a_drone_pops_in_a_few_shots() -> void:
	var drone := Drone.new()
	var bursts := []
	drone.burst.connect(func(d: Drone) -> void: bursts.append(d))
	var shots := 0
	while drone.alive and shots < 100:
		drone.take_damage(0.1)  # one bolt at full strength
		shots += 1
	_check(shots <= 3, "a drone pops in a few shots (%d)" % shots)
	_check(bursts.size() == 1, "a drone that shots destroy bursts")
	drone.free()


func _test_a_drone_ticks_dings_and_bursts() -> void:
	var drone := Drone.new()
	drone.wander = 0.0
	var ship := Ship.new()
	var ships: Array[Ship] = [ship]
	var events := []
	drone.ticked.connect(func(_d: Drone) -> void: events.append("tick"))
	drone.dinged.connect(func(_d: Drone) -> void: events.append("ding"))
	drone.burst.connect(func(_d: Drone) -> void: events.append("burst"))
	var far := drone.radius + ship.radius + Drone.TICK_REACH + 5.0
	ship.position = Vector3(far, 0.0, 0.0)
	for i in 120:
		drone.sense(ships, STEP)
	_check(events.is_empty(), "a drone is silent while ships are far away")
	ship.position.x = drone.radius + ship.radius + Drone.TICK_REACH - 2.0
	for i in 120:
		drone.sense(ships, STEP)
	var slow := events.count("tick")
	events.clear()
	ship.position.x = drone.radius + ship.radius + Drone.BURST_REACH + 1.0
	for i in 120:
		drone.sense(ships, STEP)
	var fast := events.count("tick")
	_check(slow > 0 and fast > 3 * slow, "a drone ticks, faster when a ship is nearer (%d, then %d in 2 s)" % [slow, fast])
	events.clear()
	ship.position.x = drone.radius + ship.radius + Drone.BURST_REACH - 1.0
	drone.sense(ships, STEP)
	_check(events == ["ding"], "a drone dings when a ship comes too near")
	ship.position.x = far  # the ship gets away, but too late
	var steps := 0
	while not "burst" in events and steps < 120:
		drone.sense(ships, STEP)
		steps += 1
	_check(events.count("tick") == 0, "a drone is silent after it dings")
	_check(absf(steps * STEP - Drone.FUSE) < 0.05, "a drone bursts half a second after it dings")
	_check(not drone.alive, "a drone that bursts is gone")
	drone.free()
	ship.free()


## A drone bursts next to a ship. The shards hurt it, unless its shield is of the drone's colour.
func _test_shards_hurt_and_shields_block_them_by_colour() -> void:
	var damage := {}
	for apart in [0.0, 0.5]:
		var ship := Ship.new()
		ship.basis = Basis.looking_at(Vector3.BACK, Vector3.UP)  # facing the drone, at +z
		ship.set_hue(0.6)
		ship.update_shield()
		var bolts := Bolts.new()
		# The drone is turned so that one face points straight at the ship.
		var drone := Drone.new()
		var face: Array = drone.pieces()[0]
		var out: Vector3 = ((face[0] + face[1] + face[2]) / 3.0).normalized()
		drone.basis = Basis(Quaternion(out, Vector3.FORWARD))
		bolts.spray(Vector3(0.0, 0.0, 6.0), 0.6 + apart, drone.pieces(), Drone.SHARD_SPEED, Drone.SHARD_REACH, Drone.SHARD_DAMAGE)
		drone.free()
		var bodies: Array[Body] = [ship]
		for i in 60:
			bolts.step(STEP, bodies)
		damage[apart] = 1.0 - ship.health
		_check(bolts.bolts.is_empty(), "shards fade out within their reach")
		ship.free()
		bolts.free()
	_check(damage[0.0] == 0.0, "a shield of a drone's colour blocks its shards")
	_check(damage[0.5] > 0.0 and damage[0.5] < 0.6, "shards of another colour hurt a ship near a burst (%.2f)" % damage[0.5])


func _test_a_drone_is_a_d20() -> void:
	var faces := Drone.faces(4.0)
	_check(faces.size() == 20, "a drone has 20 faces")
	var outward := true
	for face: Array in faces:
		var a: Vector3 = face[0]
		var b: Vector3 = face[1]
		var c: Vector3 = face[2]
		outward = outward and (b - a).cross(c - a).dot(a + b + c) > 0.0 and is_equal_approx(a.length(), 4.0)
	_check(outward, "every face of a drone faces out, with its corners on the ball")
	var drone := Drone.new()
	_check(drone.pieces().size() == 20, "a drone bursts into its 20 faces")
	drone.free()


func _test_a_ship_bounces_off_a_drone() -> void:
	var drone := Drone.new()
	drone.wander = 0.0
	drone.home = Vector3.ZERO
	drone.position = Vector3.ZERO
	var ship := Ship.new()
	ship.position = Vector3(0.0, 0.0, 20.0)
	ship.velocity = Vector3(0.0, 0.0, -30.0)
	var bumped := false
	for i in 60:
		ship.position += ship.velocity * STEP
		drone.step(STEP)
		bumped = Drone.bump(ship, drone) or bumped
	_check(bumped, "a ship flying at a drone bumps it")
	_check(ship.velocity.z > 20.0, "a ship bounces back off a drone, nearly as fast as it came")
	_check(drone.drift.z < 0.0 and drone.drift.length() < 0.3 * 30.0, "a heavy drone is pushed, but much less than the ship bounces")
	_check(Space.offset(drone.position, ship.position).length() >= drone.radius + ship.radius - 0.01, "a ship does not go into a drone")
	drone.free()
	ship.free()


func _test_hue_walls() -> void:
	Space.size = NOODLE
	var walls := HueWalls.new()
	walls.add(100.0, 0.0, 2, 0.0, 20.0)  # vertical: it covers z from -20 to 20, and all of x
	var ships: Array[Ship] = []
	# A ship of the wall's colour, nose first: the wall stops it, and does not hurt it.
	var same := Ship.new()
	same.position = Vector3(20.0, 90.0, 10.0)
	same.basis = Basis.looking_at(Vector3.UP, Vector3.BACK)
	same.update_shield()
	# A ship of the opposite colour goes through, and is hurt.
	var other := Ship.new()
	other.position = Vector3(-20.0, 90.0, -10.0)
	other.basis = same.basis
	other.set_hue(0.5)
	other.update_shield()
	# A ship that flies through the open half is not touched.
	var through := Ship.new()
	through.position = Vector3(0.0, 90.0, 30.0)
	through.basis = same.basis
	ships = [same, other, through]
	for i in 60:
		for ship in ships:
			ship.velocity = Vector3.UP * 30.0
			ship.position = Space.wrap(ship.position + ship.velocity * STEP)
		walls.step(STEP, ships)
	_check(same.position.y < 100.0 and same.health == 1.0, "a hue wall stops a ship of its colour, and does not hurt it")
	_check(other.position.y > 100.0 and other.health < 1.0, "a ship of the opposite colour goes through a hue wall, and is hurt")
	_check(through.position.y > 100.0 and through.health == 1.0, "a ship goes through the open half of a hue wall untouched")
	var hit := walls.first_hit(Vector3(20.0, 90.0, 10.0), Vector3.UP, 50.0)
	_check(not hit.is_empty() and is_equal_approx(hit["distance"], 10.0), "a bolt meets a hue wall")
	_check(walls.first_hit(Vector3(0.0, 90.0, 30.0), Vector3.UP, 50.0).is_empty(), "a bolt goes through the open half of a hue wall")
	_check(walls.first_hit(Vector3(0.0, 90.0, -50.0), Vector3.UP, 50.0).is_empty(), "the open half repeats across the noodle: z = -50 is z = 30")
	for ship in ships:
		ship.free()
	walls.free()
	Space.size = Vector3.ZERO


## A bot that faces its target and fires, from 10 m.
func _test_a_bot_sweeps_to_attack_or_defend() -> void:
	var bot := Ship.new()
	bot.basis = Basis.looking_at(Vector3.FORWARD, Vector3.UP)
	bot.set_hue(0.0)
	var target := Ship.new()
	target.position = Vector3(0.0, 0.0, -10.0)
	target.set_hue(0.2)
	var pilot := BotPilot.new()
	pilot.target = target
	# Nothing has struck it: it moves toward the colour opposite its target's.
	var command := pilot.read(bot)
	_check(command.fire and command.hue < 0.0, "a bot sweeps the short way toward the colour opposite its target's")
	for i in 240:
		bot.command = pilot.read(bot)
		bot.step(STEP)
		bot.velocity = Vector3.ZERO
		bot.position = Vector3.ZERO
	_check(Energy.distance(bot.hue, 0.7) < 0.02, "a bot settles on the colour opposite its target's (%.2f)" % bot.hue)
	# Struck while it fires, with good health: it keeps attacking.
	bot.note_threat(0.45)
	_check(is_equal_approx(pilot.want_hue(bot, true), 0.7), "a healthy bot that fires keeps its attack colour")
	_check(is_equal_approx(pilot.want_hue(bot, false), 0.45), "a bot that is struck, and does not fire, defends")
	bot.health = 0.3
	_check(is_equal_approx(pilot.want_hue(bot, true), 0.45), "a hurt bot defends even while it fires")
	# Once the strike is old, it attacks again.
	bot.health = 1.0
	for i in int(Ship.THREAT_MEMORY / STEP) + 2:
		bot.step(STEP)
	_check(is_equal_approx(pilot.want_hue(bot, false), 0.7), "a bot that has not been struck lately attacks")
	pilot.free()
	bot.free()
	target.free()
