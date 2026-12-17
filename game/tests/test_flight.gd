extends SceneTree
## Checks the flight and beam math without a window.
## Run from the repository root: npm test

const STEP := 1.0 / 60.0

var _failures := 0


func _init() -> void:
	_test_ship_flies_forward_and_stops()
	_test_the_afterburner()
	_test_the_shield()
	_test_the_shield_flows()
	_test_ship_turns()
	_test_beam_hits_the_nearest_body_in_front()
	_test_bot_turns_toward_its_target()
	_test_a_coasting_ship_falls_toward_the_hole()
	_test_a_ship_circles_the_hole()
	_test_thrust_takes_away_the_fall()
	_test_the_wormhole()
	_test_the_wormhole_shows_once_you_cannot_turn_back()
	_test_a_mirrored_player_steers_the_other_way()
	Space.hole_strength = 0.0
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
	_steps(ship, 6)
	_check(ship.spooling and not ship.boosting and ship.power == 1.0, "at first the afterburner spools up: it does not burn yet")
	_check(ship.rumble == 1.0, "the ship rumbles while the afterburner spools up")
	var spool_steps := 6
	while not ship.boosting and spool_steps < 60:
		_steps(ship, 1)
		spool_steps += 1
	_check(ship.boosting and ship.shield_back == PI, "the afterburner burns once the shield is all the way back")
	_check(spool_steps > 15 and spool_steps < 30, "spooling up takes about a third of a second")
	_steps(ship, 60)
	_check(ship.velocity.length() > ship.max_speed * 1.5, "the afterburner pushes the ship past its top speed")
	var burnt := 1.0 - 1.0 / ship.power_burn_time
	_check(absf(ship.power - burnt) < 0.05, "the afterburner burns power: one second of %.2f s (%.2f left)" % [ship.power_burn_time, ship.power])
	_steps(ship, int((ship.power_burn_time - 1.0) * 60.0) + 10)
	_check(ship.exhausted and not ship.boosting, "the afterburner stops when the power runs out")
	_check(ship.velocity.length() <= ship.max_speed * ship.boost_speed, "the ship is never faster than the afterburner's speed")
	_steps(ship, 60)
	_check(not ship.boosting, "after it runs out, the afterburner waits for some power")
	ship.command.boost = false
	_steps(ship, 120)
	_check(not ship.exhausted and ship.power > ship.power_after_empty, "power refills after the afterburner stops")
	_check(absf(ship.velocity.length() - ship.max_speed) < 0.01, "after the afterburner, the ship slows back to its top speed")
	ship.free()


## Steps a ship until its shield has flowed to where it belongs.
func _settle(ship: Ship) -> void:
	for i in 60:
		ship.update_shield()
		ship.step(STEP)
	ship.update_shield()


func _test_the_shield() -> void:
	var ship := Ship.new()
	ship.update_shield()
	_check(ship.shield == 1.0, "with full power and no bolts in flight, the shield is full")
	_check(ship.shield_blocks(ship.forward() * 10.0), "a full shield blocks a shot from straight ahead")
	_check(ship.shield_blocks(ship.forward().rotated(Vector3.UP, deg_to_rad(55.0))), "a full shield blocks a shot from 55 degrees off the nose")
	_check(not ship.shield_blocks(ship.forward().rotated(Vector3.UP, deg_to_rad(70.0))), "a full shield covers only the front third")
	_check(not ship.shield_blocks(-ship.forward()), "the forward shield does not block a shot from behind")
	ship.bolts_in_flight = int(ship.full_laser_in_flight() / 2.0)
	_settle(ship)
	_check(absf(ship.shield - 0.5) < 0.05, "with half the laser's power in flight, the shield is half")
	_check(not ship.shield_blocks(ship.forward().rotated(Vector3.UP, deg_to_rad(40.0))), "a half shield is smaller")
	ship.bolts_in_flight = 100
	ship.update_shield()
	_check(ship.shield == 0.0 and not ship.shield_blocks(ship.forward()), "while the laser fires on, there is no shield")
	ship.bolts_in_flight = 0
	ship.power = 0.5
	ship.update_shield()
	_check(ship.shield == 0.5, "with half the power, the shield is half")
	_check(is_equal_approx(ship.laser_range(), ship.shot_range * 0.5), "with half the power, the laser reaches half as far")
	ship.bolts_in_flight = int(ship.full_laser_in_flight() / 2.0)
	ship.update_shield()
	_check(ship.shield < 0.05, "with half the power, half the laser's power in flight leaves no shield: one pool of power")
	ship.bolts_in_flight = 0
	ship.power = 1.0
	ship.command.boost = true
	_settle(ship)
	_check(ship.shield_blocks(-ship.forward()) and not ship.shield_blocks(ship.forward()), "while the afterburner burns, the shield is at the back")
	ship.free()


## The shield flows to the back when the afterburner lights, and forward again when it stops. On the way, it
## stretches along the ship's sides: the leading edge moves first.
func _test_the_shield_flows() -> void:
	var ship := Ship.new()
	ship.update_shield()
	ship.command.boost = true
	for i in 6:
		ship.step(STEP)
		ship.update_shield()
	_check(ship.shield_back - Ship.SHIELD_ANGLE > ship.shield_front, "flowing back, the back edge leads and the front edge follows")
	_check(ship.shield_front < PI / 2.0 and ship.shield_back > PI / 2.0, "on its way back, the shield stretches along the sides")
	_check(ship.shield_blocks(ship.basis.x), "on its way back, the shield blocks a shot from the side")
	for i in 30:
		ship.step(STEP)
		ship.update_shield()
	_check(is_equal_approx(ship.shield_back, PI) and ship.shield_blocks(-ship.forward()) and not ship.shield_blocks(ship.forward()), "after half a second of burning, the shield is at the back")
	_check(not ship.shield_blocks(ship.basis.x), "once at the back, the shield no longer covers the sides")
	ship.command.boost = false
	for i in 6:
		ship.step(STEP)
		ship.update_shield()
	_check(ship.shield_front < PI - ship.shield_angle() - 0.3, "flowing forward, the front edge leads")
	for i in 30:
		ship.step(STEP)
		ship.update_shield()
	_check(ship.shield_front == 0.0 and ship.shield_blocks(ship.forward()), "after the burn, the shield flows back to the front")
	ship.free()


func _with_hole() -> void:
	Space.size = Vector3.ZERO
	Space.hole_strength = BlackHole.PULL
	Space.hole_radius = BlackHole.RADIUS


func _test_a_coasting_ship_falls_toward_the_hole() -> void:
	_with_hole()
	var ship := Ship.new()
	ship.position = Vector3(0.0, 0.0, 30.0)
	_steps(ship, 60)
	_check(ship.position.z < 25.0, "a coasting ship falls toward the hole")
	_check(ship.fall.z < -12.0, "the ship's brakes do not take away the speed that gravity gives it")
	_check(ship.velocity.length() < 0.001, "gravity does not change the ship's own velocity")
	ship.free()
	Space.hole_strength = 0.0


func _test_a_ship_circles_the_hole() -> void:
	_with_hole()
	var ship := Ship.new()
	ship.position = Vector3(0.0, 0.0, 30.0)
	ship.fall = Vector3(sqrt(BlackHole.PULL / 30.0), 0.0, 0.0)
	var nearest := INF
	var furthest := 0.0
	for i in 600:
		ship.step(STEP)
		nearest = minf(nearest, ship.position.length())
		furthest = maxf(furthest, ship.position.length())
	_check(nearest > 28.0 and furthest < 32.0, "a ship at the right speed circles the hole: %.1f to %.1f m" % [nearest, furthest])
	ship.free()
	Space.hole_strength = 0.0


func _test_thrust_takes_away_the_fall() -> void:
	_with_hole()
	var ship := Ship.new()
	ship.position = Vector3(0.0, 0.0, 60.0)
	ship.basis = Basis.looking_at(Vector3.BACK)
	_steps(ship, 60)
	var falling := -ship.fall.z
	ship.command.thrust = Vector3(0.0, 0.0, -1.0)
	_steps(ship, 30)
	_check(-ship.fall.z < falling * 0.2, "thrust away from the hole takes away the fall: %.1f to %.1f m/s" % [falling, -ship.fall.z])
	_check(ship.velocity.z > 0.0, "the thrust left over moves the ship away")
	ship.free()
	Space.hole_strength = 0.0


func _test_the_wormhole() -> void:
	_with_hole()
	Space.ball_radius = 170.0
	var ship := Ship.new()
	ship.position = Vector3(-5.0, 0.0, 0.0)
	ship.basis = Basis.looking_at(Vector3.RIGHT, Vector3.UP)
	ship.velocity = Vector3(20.0, 0.0, 0.0)
	ship.fall = Vector3(100.0, 0.0, 0.0)
	Wormhole.pass_through(ship)
	_check(ship.position.is_equal_approx(Vector3(170.0 - Wormhole.EXIT_INSIDE, 0.0, 0.0)), "a ship that falls in heading east comes out at the east edge")
	_check(ship.forward().is_equal_approx(Vector3.LEFT), "it faces west, toward the hole")
	_check(ship.velocity.is_equal_approx(Vector3(-Wormhole.EXIT_FASTEST, 0.0, 0.0)), "it keeps its speed, up to the afterburner's, heading back toward the hole")
	_check(ship.fall == Vector3.ZERO, "the speed from gravity becomes its own speed, which its brakes slow")
	_check(ship.basis.determinant() > 0.0, "its basis stays right-handed")
	_check(ship.basis.y.is_equal_approx(Vector3.UP), "up stays up")
	_check(ship.mirrored, "the player now sees the level in a mirror")
	Wormhole.pass_through(ship)
	_check(not ship.mirrored, "a second pass makes the picture the right way round again")
	ship.free()
	Space.ball_radius = 0.0
	Space.hole_strength = 0.0


func _test_a_mirrored_player_steers_the_other_way() -> void:
	var command := ShipCommand.new()
	command.thrust = Vector3(0.5, 0.3, -1.0)
	command.turn = Vector3(0.2, 0.6, -0.4)
	PlayerPilot.mirror(command)
	_check(command.thrust.is_equal_approx(Vector3(-0.5, 0.3, -1.0)), "a mirrored player's slides left and right swap, and the rest stay")
	_check(command.turn.is_equal_approx(Vector3(0.2, -0.6, 0.4)), "a mirrored player's turns and rolls swap, and pitch stays")


func _test_the_wormhole_shows_once_you_cannot_turn_back() -> void:
	var ship := Ship.new()
	var no_return := sqrt(BlackHole.PULL / ship.acceleration)
	_check(absf(no_return - 18.0) < 0.1, "the hole pulls as hard as a ship's thrust 18 m out")
	_check(BlackHole.past_no_return(no_return + 5.0, ship.acceleration) == 0.0, "further out, the wormhole does not show")
	_check(BlackHole.past_no_return(12.0, ship.acceleration) > 0.4, "it fades in as the ship falls")
	_check(BlackHole.past_no_return(BlackHole.RADIUS, ship.acceleration) == 1.0, "it shows fully at the black sphere")
	ship.free()
