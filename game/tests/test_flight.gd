extends SceneTree
## Checks the flight and beam math without a window.
## Run from the repository root: npm test

const STEP := 1.0 / 60.0

var _failures := 0


func _init() -> void:
	_test_ship_flies_forward_and_stops()
	_test_the_afterburner()
	_test_the_shield()
	_test_ship_turns()
	_test_beam_hits_the_nearest_body_in_front()
	_test_bot_turns_toward_its_target()
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


func _steps(ship: Ship, count: int) -> void:
	for i in count:
		if ship.pilot != null:
			ship.command = ship.pilot.read(ship)
		ship.step(STEP)


func _test_ship_flies_forward_and_stops() -> void:
	var ship := Ship.new()
	ship.command.thrust = Vector3(0.0, 0.0, -1.0)
	_steps(ship, 60)
	_check(ship.position.z < -10.0, "forward thrust moves the ship forward")
	_check(is_equal_approx(ship.velocity.length(), ship.max_speed), "the ship reaches its top speed")
	_check(absf(ship.position.x) < 0.001 and absf(ship.position.y) < 0.001, "forward thrust does not move the ship sideways")
	ship.command.thrust = Vector3.ZERO
	_steps(ship, 30)
	_check(ship.velocity.length() > ship.max_speed * 0.6, "the ship coasts for a moment after the pilot lets go")
	_steps(ship, 150)
	_check(ship.velocity.length() < 0.001, "the ship stops within 3 seconds after the pilot lets go")
	ship.free()


func _test_ship_turns() -> void:
	var ship := Ship.new()
	ship.command.turn = Vector3(0.0, 1.0, 0.0)
	_steps(ship, 20)
	_check(ship.forward().x < -0.1, "a turn-left command points the nose left")
	ship.free()

	ship = Ship.new()
	ship.command.turn = Vector3(1.0, 0.0, 0.0)
	_steps(ship, 20)
	_check(ship.forward().y > 0.1, "a pitch-up command points the nose up")
	ship.free()

	ship = Ship.new()
	ship.command.turn = Vector3(0.0, 0.0, 1.0)
	_steps(ship, 20)
	_check(ship.basis.x.y > 0.1, "a roll-left command lifts the right wing")
	_check(ship.forward().is_equal_approx(Vector3.FORWARD), "a roll does not move the nose")
	ship.free()


func _test_beam_hits_the_nearest_body_in_front() -> void:
	var shooter := Ship.new()
	var near := Drone.new()
	near.position = Vector3(0.5, 0.0, -50.0)
	var far := Drone.new()
	far.position = Vector3(0.0, 0.0, -90.0)
	var behind := Drone.new()
	behind.position = Vector3(0.0, 0.0, 20.0)
	var beside := Drone.new()
	beside.position = Vector3(10.0, 0.0, -30.0)
	var bodies: Array[Body] = [shooter, far, behind, beside, near]

	var hit := Space.first_hit(Vector3.ZERO, Vector3.FORWARD, 300.0, bodies, shooter)
	_check(hit.body == near, "the beam hits the nearest body in front")
	var surface := 50.0 - sqrt(near.radius * near.radius - 0.25)
	_check(is_equal_approx(hit.distance, surface), "the beam stops at the surface of the body")

	hit = Space.first_hit(Vector3.ZERO, Vector3.FORWARD, 40.0, bodies, shooter)
	_check(hit.body == null and hit.distance == 40.0, "the beam stops at its range")

	near.take_damage(2.0)
	hit = Space.first_hit(Vector3.ZERO, Vector3.FORWARD, 300.0, bodies, shooter)
	_check(hit.body == far, "the beam passes a destroyed body")
	for body in bodies:
		body.free()


func _test_bot_turns_toward_its_target() -> void:
	var target := Drone.new()
	target.position = Vector3(60.0, 20.0, 30.0)  # right, up, and behind
	var bot := Ship.new()
	var pilot := BotPilot.new()
	pilot.target = target
	pilot.keep_distance = 1000.0  # stay in place, only turn
	bot.pilot = pilot
	_steps(bot, 240)
	var to_target := (target.position - bot.position).normalized()
	_check(bot.forward().dot(to_target) > 0.99, "the bot points at its target")
	_check(bot.pilot.read(bot).fire, "the bot fires when it points at its target")
	target.free()
	pilot.free()
	bot.free()


func _test_the_afterburner() -> void:
	var ship := Ship.new()
	ship.command.thrust = Vector3(0.0, 0.0, -1.0)
	ship.command.boost = true
	_steps(ship, 60)
	_check(ship.velocity.length() > ship.max_speed * 1.5, "the afterburner pushes the ship past its top speed")
	_check(ship.stamina < 0.7 and ship.stamina > 0.5, "the afterburner burns stamina")
	_steps(ship, 120)
	_check(ship.exhausted and not ship.boosting, "the afterburner stops when the stamina runs out")
	_check(ship.velocity.length() <= ship.max_speed * ship.boost_speed, "the ship is never faster than the afterburner's speed")
	_steps(ship, 60)
	_check(not ship.boosting, "after it runs out, the afterburner waits for some stamina")
	ship.command.boost = false
	_steps(ship, 120)
	_check(not ship.exhausted and ship.stamina > ship.stamina_after_empty, "stamina refills after the afterburner stops")
	_check(absf(ship.velocity.length() - ship.max_speed) < 0.01, "after the afterburner, the ship slows back to its top speed")
	ship.free()


func _test_the_shield() -> void:
	var ship := Ship.new()
	ship.update_shield()
	_check(ship.shield == 1.0, "with full stamina and no bolts in flight, the shield is full")
	_check(ship.shield_blocks(ship.forward() * 10.0), "a full shield blocks a shot from straight ahead")
	_check(ship.shield_blocks(ship.forward().rotated(Vector3.UP, deg_to_rad(55.0))), "a full shield blocks a shot from 55 degrees off the nose")
	_check(not ship.shield_blocks(ship.forward().rotated(Vector3.UP, deg_to_rad(70.0))), "a full shield covers only the front third")
	_check(not ship.shield_blocks(-ship.forward()), "the forward shield does not block a shot from behind")
	ship.bolts_in_flight = int(ship.full_laser_in_flight() / 2.0)
	ship.update_shield()
	_check(absf(ship.shield - 0.5) < 0.05, "with half the laser's power in flight, the shield is half")
	_check(not ship.shield_blocks(ship.forward().rotated(Vector3.UP, deg_to_rad(40.0))), "a half shield is smaller")
	ship.bolts_in_flight = 100
	ship.update_shield()
	_check(ship.shield == 0.0 and not ship.shield_blocks(ship.forward()), "while the laser fires on, there is no shield")
	ship.bolts_in_flight = 0
	ship.stamina = 0.5
	ship.update_shield()
	_check(ship.shield == 0.5, "with half the stamina, the shield is half")
	_check(is_equal_approx(ship.laser_range(), ship.shot_range * 0.5), "with half the stamina, the laser reaches half as far")
	ship.bolts_in_flight = int(ship.full_laser_in_flight() / 2.0)
	ship.update_shield()
	_check(ship.shield < 0.05, "with half the stamina, half the laser's power in flight leaves no shield: one pool of power")
	ship.bolts_in_flight = 0
	ship.stamina = 1.0
	ship.command.boost = true
	_steps(ship, 1)
	ship.update_shield()
	_check(ship.shield_blocks(-ship.forward()) and not ship.shield_blocks(ship.forward()), "while the afterburner burns, the shield is at the back")
	ship.free()
