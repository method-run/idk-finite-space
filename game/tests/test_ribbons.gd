extends SceneTree
## Checks the ribbons that the afterburner leaves: how they are laid, fade, and stop ships, bolts, and drones.
## Run from the repository root: npm test

const STEP := 1.0 / 60.0
## About how many steps the afterburner takes to spool up, while the shield flows to the back.
const SPOOL := 20

var _failures := 0


func _init() -> void:
	Space.size = Vector3.ZERO
	_test_a_ribbon_trails_the_ship_and_fans_out()
	_test_power_limits_the_ribbon()
	_test_a_ribbon_fades_from_its_tip()
	_test_tapping_lays_a_dashed_line()
	_test_rolling_lays_a_helix()
	_test_a_hull_goes_through_a_ribbon()
	_test_a_shield_of_the_ribbons_colour_is_stopped()
	_test_a_shield_of_another_colour_is_bogged_down()
	_test_a_faded_ribbon_does_less_damage()
	_test_a_ship_does_not_crash_into_its_fresh_ribbon()
	_test_ribbons_block_bolts_by_colour()
	_test_ribbons_push_drones_aside()
	_test_a_ship_circling_crosses_the_other_ships_ribbon()
	_test_a_tri_ribbon_has_a_blade_along_each_hump()
	_test_a_cubes_ribbon_is_two_bands()
	_test_skipping_far_points_finds_the_same_touches_and_hits()
	Space.size = Vector3.ZERO
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


## Steps ships and ribbons together, as the world does.
func _steps(ribbons: Ribbons, ships: Array[Ship], count: int, bodies: Array[Body] = []) -> void:
	var all: Array[Body] = []
	all.append_array(ships)
	all.append_array(bodies)
	for i in count:
		for ship in ships:
			ship.step(STEP)
		ribbons.step(STEP, ships, all)


func _burner(boost := true) -> Ship:
	var ship := Ship.new()
	ship.command.thrust = Vector3(0.0, 0.0, -1.0)
	ship.command.boost = boost
	return ship


## A ship with no shield: it fires all the time.
func _unshielded(ship: Ship) -> void:
	ship.bolts_in_flight = 1000
	ship.update_shield()


func _test_a_ribbon_trails_the_ship_and_fans_out() -> void:
	var ribbons := Ribbons.new()
	var ship := _burner()
	_steps(ribbons, [ship], 90 + SPOOL)
	_check(ribbons.strands.size() == 1, "burning lays one ribbon")
	var strand: Ribbons.Strand = ribbons.strands[0]
	_check(strand.points.size() >= 25, "the ribbon has a point every 0.05 seconds")
	var newest := strand.points[-1]
	_check(newest.distance_to(ship.position) < 8.0 and (newest - ship.position).dot(ship.forward()) < 0.0, "the ribbon leaves the ship just behind it")
	_check((strand.points[0] - ship.position).dot(ship.forward()) < -30.0, "the ribbon trails far behind the ship")
	_check(is_equal_approx(ribbons.half_width(strand, strand.points.size() - 1), Ribbons.WINGSPAN / 2.0 * (1.0 + 0.05 / Ribbons.FAN_TIME)) or ribbons.half_width(strand, strand.points.size() - 1) < Ribbons.WINGSPAN * 0.6, "at the ship, the ribbon is as wide as the wings")
	_check(is_equal_approx(ribbons.half_width(strand, 0), Ribbons.WINGSPAN), "a second back, the ribbon is twice as wide as the wings")
	_check(absf(strand.sides[0].dot(Vector3.RIGHT)) > 0.99, "the ribbon lies flat in the plane of the wings")
	var rim_behind := Ship.SHIELD_RADIUS * cos(Ship.SHIELD_ANGLE)
	var rim_radius := Ship.SHIELD_RADIUS * sin(Ship.SHIELD_ANGLE)
	_check(is_equal_approx(Ribbons.TAIL, rim_behind) and absf(Ribbons.WINGSPAN / 2.0 - rim_radius) < 0.2, "the ribbon starts at the rim of the shield at the back, about as wide")
	ship.free()
	ribbons.free()


func _test_power_limits_the_ribbon() -> void:
	var ribbons := Ribbons.new()
	var ship := _burner()
	# Burn until the power runs out, and measure the ribbon then, before its tip fades.
	var steps := 0
	while steps < 600 and (ribbons.strands.is_empty() or ribbons.strands[0].stopped == INF):
		_steps(ribbons, [ship], 1)
		steps += 1
	var strand: Ribbons.Strand = ribbons.strands[0]
	var laying := strand.laid[-1] - strand.laid[0]
	_check(laying <= ship.power_burn_time + 0.1, "a ribbon is no longer than one full power lays")
	_check(laying >= ship.power_burn_time - 0.1, "a full burn lays a ribbon as long as the burn: a longer burn, a longer ribbon")
	_check(strand.stopped != INF, "when the power runs out, the ribbon stops")
	ship.free()
	ribbons.free()


func _test_a_ribbon_fades_from_its_tip() -> void:
	var ribbons := Ribbons.new()
	var ship := _burner()
	_steps(ribbons, [ship], 60 + SPOOL)
	ship.command.boost = false
	_steps(ribbons, [ship], 1)
	var strand: Ribbons.Strand = ribbons.strands[0]
	var points := strand.points.size()
	var tip := strand.points[0]
	_steps(ribbons, [ship], int(Ribbons.FADE_TIME * 60.0) - 2)
	_check(strand.points.size() == points and ribbons.brightness(strand, points - 1) == 1.0, "for a moment after the afterburner stops, the ribbon stays whole")
	_steps(ribbons, [ship], 30)
	_check(strand.points[0] != tip and strand.points.size() < points, "then the tip goes first")
	var first := ribbons.brightness(strand, 0)
	var last := ribbons.brightness(strand, strand.points.size() - 1)
	_check(first < last and last == 1.0, "the ribbon fades toward its tip, and is bright near the ship")
	var middle := ribbons.brightness(strand, mini(3, strand.points.size() - 1))
	_check(middle > first and middle < 1.0 or strand.points.size() <= 4, "the fading end is soft, not cut off")
	_steps(ribbons, [ship], 90)
	_check(ribbons.strands.is_empty(), "the ribbon fades as fast as it was laid, then is gone")
	ship.free()
	ribbons.free()


func _test_tapping_lays_a_dashed_line() -> void:
	var ribbons := Ribbons.new()
	var ship := _burner(false)
	var laid := {}
	for tap in 3:
		ship.command.boost = true
		for i in 10 + SPOOL:
			_steps(ribbons, [ship], 1)
			for strand in ribbons.strands:
				laid[strand] = true
		ship.command.boost = false
		_steps(ribbons, [ship], 5)
	_check(laid.size() == 3, "tapping the afterburner lays a dashed line")
	ship.free()
	ribbons.free()


func _test_rolling_lays_a_helix() -> void:
	var ribbons := Ribbons.new()
	var ship := _burner()
	ship.command.turn = Vector3(0.0, 0.0, 1.0)
	_steps(ribbons, [ship], 90)
	var strand: Ribbons.Strand = ribbons.strands[0]
	var turned := 0.0
	for i in strand.sides.size() - 1:
		turned += strand.sides[i].angle_to(strand.sides[i + 1])
	_check(rad_to_deg(turned) > 90.0, "a ship that rolls while it burns lays a twisted ribbon, a helix")
	ship.free()
	ribbons.free()


## A wall of ribbon across the way of a ship: one ship burns along x, then a second flies into it along z.
func _wall(ribbons: Ribbons) -> Ship:
	var layer := _burner()
	layer.basis = Basis.looking_at(Vector3.RIGHT, Vector3.BACK)  # wings upright, so the ribbon stands as a wall
	layer.position = Vector3(-30.0, 0.0, 0.0)
	_steps(ribbons, [layer], 60)
	layer.command.boost = false
	layer.position = Vector3(0.0, 400.0, 0.0)  # out of the way
	layer.velocity = Vector3.ZERO
	layer.command.thrust = Vector3.ZERO
	return layer


func _flier(towards_wall_from: float) -> Ship:
	var ship := Ship.new()
	ship.position = Vector3(towards_wall_from, 0.0, 15.0)
	ship.basis = Basis.looking_at(Vector3.FORWARD, Vector3.UP)  # toward -z, through the wall at z = 0
	ship.velocity = Vector3.FORWARD * 30.0
	ship.command.thrust = Vector3(0.0, 0.0, -1.0)
	return ship


func _test_a_hull_goes_through_a_ribbon() -> void:
	var ribbons := Ribbons.new()
	var layer := _wall(ribbons)
	var ship := _flier(-10.0)
	ship.basis = Basis.looking_at(Vector3.FORWARD + Vector3.RIGHT * 3.0, Vector3.UP)  # side on: the shield misses
	_unshielded(ship)
	var crashes := []
	ribbons.ship_crashed.connect(func(_owner: Ship, crashed: Ship) -> void: crashes.append(crashed))
	ribbons.strands[0].stopped = INF  # still burning: opaque
	_fly(ribbons, ship, 60)
	_check(ship.position.z < -5.0, "a hull goes through a ribbon")
	_check(crashes.size() == 1, "a ship that goes through a ribbon crashes once")
	_check(is_equal_approx(ship.health, 1.0 - Ribbons.CRASH_DAMAGE), "an opaque ribbon does a lot of damage to a hull")
	layer.free()
	ship.free()
	ribbons.free()


## Flies a ship on through ribbons for a number of steps. keep_speed holds its speed, as a pilot who pushes on.
func _fly(ribbons: Ribbons, ship: Ship, count: int, keep_speed := false) -> void:
	for i in count:
		if keep_speed:
			ship.velocity = Vector3.FORWARD * 30.0
		ship.position += ship.velocity * STEP
		ribbons.step(STEP, [], [ship])


func _test_a_shield_of_the_ribbons_colour_is_stopped() -> void:
	var ribbons := Ribbons.new()
	var layer := _wall(ribbons)
	ribbons.strands[0].stopped = INF
	var ship := _flier(-10.0)
	ship.set_hue(layer.hue + Energy.SAME_ARC * 0.4)  # within the same-colour arc
	ship.update_shield()
	_fly(ribbons, ship, 60, true)
	_check(ship.position.z > 0.0 and ship.health == 1.0, "nose first, a ribbon of the shield's colour stops the ship and does no damage")
	layer.free()
	ship.free()
	ribbons.free()


func _test_a_shield_of_another_colour_is_bogged_down() -> void:
	var results := {}
	for apart in [0.25, 0.5]:
		var ribbons := Ribbons.new()
		var layer := _wall(ribbons)
		ribbons.strands[0].stopped = INF
		var ship := _flier(-10.0)
		ship.set_hue(layer.hue + apart)
		ship.update_shield()
		_fly(ribbons, ship, 60)
		results[apart] = [ship.position.z, ship.velocity.length(), ship.health]
		layer.free()
		ship.free()
		ribbons.free()
	var between: Array = results[0.25]
	var opposite: Array = results[0.5]
	_check(between[0] < -5.0 and opposite[0] < -5.0, "a shield of another colour goes through a ribbon")
	_check(between[1] < 29.0 and opposite[1] > 29.9, "a ribbon bogs down a shield of a near colour, and not one of the opposite colour")
	_check(between[2] < 1.0 and between[2] > opposite[2], "the hull takes some damage behind a shield of a near colour, and more behind one of the opposite colour")
	_check(is_equal_approx(opposite[2], 1.0 - Ribbons.CRASH_DAMAGE), "a shield of the opposite colour blocks nothing")


func _test_a_faded_ribbon_does_less_damage() -> void:
	var ribbons := Ribbons.new()
	var layer := _wall(ribbons)
	var strand: Ribbons.Strand = ribbons.strands[0]
	strand.stopped = ribbons.time
	# Wait until the tip has started to fade, and point 4 of what is left is about half bright.
	while strand.points.size() < 6 or ribbons.brightness(strand, 4) > 0.6:
		ribbons.step(STEP, [], [])
	var ship := _flier(strand.points[4].x)
	ship.position.z = 2.5  # right next to the ribbon, so that it meets it before it fades more
	ship.basis = Basis.looking_at(Vector3.FORWARD + Vector3.RIGHT * 3.0, Vector3.UP)
	_unshielded(ship)
	_fly(ribbons, ship, 60)
	_check(ship.position.z < -5.0, "a faded ribbon lets a ship through")
	_check(ship.health < 1.0 and ship.health > 1.0 - Ribbons.CRASH_DAMAGE, "a faded ribbon does less damage")
	layer.free()
	ship.free()
	ribbons.free()


func _test_a_ship_does_not_crash_into_its_fresh_ribbon() -> void:
	var ribbons := Ribbons.new()
	var ship := _burner()
	var crashes := []
	ribbons.ship_crashed.connect(func(_owner: Ship, crashed: Ship) -> void: crashes.append(crashed))
	_steps(ribbons, [ship], 120)
	_check(crashes.is_empty() and ship.health == 1.0, "a ship that burns straight on does not crash into its own ribbon")
	# It lets go of the afterburner and flies on: it is still on the part it has just laid.
	ship.command.boost = false
	_steps(ribbons, [ship], 60)
	_check(crashes.is_empty() and ship.health == 1.0, "a ship that lets go of the afterburner does not crash into the ribbon just behind it")
	# Then it turns back, and flies into its own ribbon side on.
	var strand: Ribbons.Strand = ribbons.strands[0]
	ship.command.boost = false
	_unshielded(ship)
	strand.stopped = INF
	ship.position = strand.points[10] + Vector3(0.0, 0.0, 0.0) + Vector3.RIGHT * 10.0
	ship.basis = Basis.looking_at(Vector3.LEFT, Vector3.UP)
	for i in 40:
		ship.velocity = Vector3.LEFT * 30.0
		ship.position += ship.velocity * STEP
		ribbons.step(STEP, [], [ship])
	_check(crashes.size() == 1, "a ship crashes into its own older ribbon")
	ship.free()
	ribbons.free()


func _test_ribbons_block_bolts_by_colour() -> void:
	var damage := {}
	for apart in [0.0, 0.25, 0.5]:
		var ribbons := Ribbons.new()
		var layer := _wall(ribbons)
		ribbons.strands[0].stopped = INF
		var target := Ship.new()
		target.position = Vector3(-10.0, 0.0, -20.0)
		_unshielded(target)
		var shooter := Ship.new()
		shooter.position = Vector3(-10.0, 0.0, 20.0)
		shooter.basis = Basis.looking_at(Vector3.FORWARD, Vector3.UP)
		shooter.set_hue(layer.hue + apart)
		var hit := ribbons.first_hit(shooter.position, Vector3.FORWARD, 100.0)
		_check(not hit.is_empty() and hit["distance"] < 25.0, "a line through a ribbon meets it")
		var bolts := Bolts.new()
		bolts.fire(shooter, shooter.position)
		var bodies: Array[Body] = [target]
		for i in 30:
			bolts.step(STEP, bodies, [ribbons])
		damage[apart] = 1.0 - target.health
		for ship in [layer, target, shooter]:
			ship.free()
		bolts.free()
		ribbons.free()
	_check(damage[0.0] == 0.0, "a ribbon stops a bolt of its own colour")
	_check(damage[0.25] > 0.0 and damage[0.25] < damage[0.5], "a ribbon blocks part of a bolt of a near colour")
	_check(damage[0.5] > 0.09, "a bolt of the opposite colour goes through a ribbon whole")


func _test_ribbons_push_drones_aside() -> void:
	var ribbons := Ribbons.new()
	var layer := _wall(ribbons)
	ribbons.strands[0].stopped = INF
	var drone := Drone.new()
	drone.home = Vector3(-10.0, 0.0, 1.0)
	drone.position = drone.home
	drone.wander = 0.0
	ribbons.step(STEP, [], [drone])
	_check(absf(drone.position.z) >= drone.radius - 0.01 and drone.health == 1.0, "a ribbon pushes a drone aside, and does not hurt it")
	_check(drone.home.z > 1.0, "the drone stays pushed aside")
	layer.free()
	drone.free()
	ribbons.free()


## Two ships circle each other at 18 m, in a noodle. The first burns its afterburner all the way round. The
## second flies where the first was half a lap before, so it crosses the first ship's ribbon.
func _test_a_ship_circling_crosses_the_other_ships_ribbon() -> void:
	Space.size = Vector3(80.0, 1500.0, 80.0)
	var ribbons := Ribbons.new()
	var a := Ship.new()
	var b := Ship.new()
	var crashes := []
	ribbons.ship_crashed.connect(func(owner: Ship, crashed: Ship) -> void: crashes.append([owner, crashed]))
	var steps := int(Circling.LAP_TIME * 60.0)
	for step in steps:
		Circling.place(a, b, Vector3.ZERO, Basis.IDENTITY, float(step) / steps)
		a.boosting = step < int(a.power_burn_time * 60.0)  # as long as one full power lasts
		b.health = 1.0
		ribbons.step(STEP, [a, b], [a, b])
	var b_crossed := crashes.any(func(crash: Array) -> bool: return crash[0] == a and crash[1] == b)
	_check(b_crossed, "circling at 18 m, a ship crosses the ribbon of the ship that burns")
	a.free()
	b.free()
	ribbons.free()
	Space.size = Vector3.ZERO


## The cubes ship's ribbon is two upright bands, one along each side of its big block. A line from the side meets
## the near band, and one above the bands meets neither. A line from above, down the middle, goes between them.
func _test_a_cubes_ribbon_is_two_bands() -> void:
	var ribbons := Ribbons.new()
	var ship := _burner()
	ship.ribbon_blades.assign(CubesModel.RIBBON_BLADES)
	ship.ribbon_origins.assign(CubesModel.RIBBON_ORIGINS)
	ship.ribbon_reach = CubesModel.RIBBON_REACH
	_steps(ribbons, [ship], 90 + SPOOL)
	var strand: Ribbons.Strand = ribbons.strands[0]
	var k := strand.points.size() / 2
	var centre := strand.points[k]
	var tall := ribbons.half_width(strand, k)
	var side := strand.sides[k]
	var up := strand.ups[k]
	var drop := 2.0 * tall + 4.0
	var from_right := centre + side * (CubesModel.BLOCK_MAX.x + 3.0)
	var hit := ribbons.first_hit(from_right + up * tall * 0.5, -side, 10.0)
	_check(not hit.is_empty() and absf(hit["distance"] - 3.0) < 0.3, "a line from the right meets the right band first, along the big block's side")
	_check(ribbons.first_hit(from_right + up * tall * 1.2, -side, 10.0).is_empty(), "a line from the right, above the bands, meets neither")
	_check(ribbons.first_hit(centre + up * (tall + 2.0), -up, drop).is_empty(), "a line from above, down the middle, goes between the bands")
	ship.free()
	ribbons.free()


## The tri-hump ship's ribbon has three blades, one up and two down to the sides, each from the spine out. A line
## from the side meets the top blade above the spine, and a lower blade below it.
func _test_a_tri_ribbon_has_a_blade_along_each_hump() -> void:
	var ribbons := Ribbons.new()
	var ship := _burner()
	ship.ribbon_blades.assign(ShipModel.HUMP_ANGLES)
	ship.ribbon_reach = ShipModel.HUMP_REACH
	_steps(ribbons, [ship], 90 + SPOOL)
	var strand: Ribbons.Strand = ribbons.strands[0]
	_check(strand.blades.size() == 3, "the tri ribbon has three blades")
	var k := strand.points.size() / 2
	var centre := strand.points[k]
	var reach := ribbons.half_width(strand, k)
	_check(Ribbons.blade_way(strand, k, 0).dot(Vector3.UP) > 0.99, "the first blade runs up, along the top hump")
	var start := centre + Vector3.RIGHT * (reach + 2.0)
	var above := ribbons.first_hit(start + Vector3.UP * reach * 0.5, Vector3.LEFT, 2.0 * reach + 4.0)
	_check(not above.is_empty() and absf(above["distance"] - (reach + 2.0)) < 0.3, "a line from the side, above the spine, meets the top blade, where a flat ribbon has none")
	var below := ribbons.first_hit(start - Vector3.UP * reach * 0.5, Vector3.LEFT, 2.0 * reach + 4.0)
	_check(not below.is_empty() and absf(below["distance"] - (reach + 2.0 - reach * cos(PI / 6.0))) < 0.3, "a line from the side, below the spine, meets the lower right blade near its edge")
	ship.free()
	ribbons.free()


## A body or a bolt skips the groups of points that are out of its reach, whole strands, and the pieces out of its
## reach in a group that it does not skip. It finds the same touch and the same hit, bit for bit, as when it tests
## every point: in open space, in the noodle, in a noodle so thin that a strand is longer than the loop, and on the
## plane of a top-down level. On the plane, some of the strands are cube tails, which are bands there too.
func _test_skipping_far_points_finds_the_same_touches_and_hits() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 31
	var touches := 0
	var hits := 0
	var skipped := 0
	var skipped_pieces := 0
	for space: Vector3 in [Vector3.ZERO, Vector3(80.0, 1500.0, 80.0), Vector3(40.0, 300.0, 40.0), Vector3(160.0, 0.0, 90.0)]:
		Space.size = space
		Space.planar = space.y == 0.0 and space.x > 0.0
		var ribbons := Ribbons.new()
		ribbons.time = 10.0
		var ships: Array[Ship] = []
		for s in 10:
			var ship := Ship.new()
			ship.size = random.randf_range(0.5, 2.0)
			if Space.planar and s % 3 == 1:
				ship.kind = ShipKinds.CUBES
			ships.append(ship)
			ribbons.strands.append(_random_strand(random, ship, s, ribbons.time))
		for n in 400:
			var strand: Ribbons.Strand = ribbons.strands[random.randi() % ribbons.strands.size()]
			# The line passes every other strand, so that it tests this one alone.
			var others := ribbons.strands.filter(func(other: Ribbons.Strand) -> bool: return other != strand)
			var near := strand.points[random.randi() % strand.points.size()]
			var centre := Space.wrap(near + _random_way(random) * random.randf_range(0.0, 10.0))
			var radius := random.randf_range(0.3, 6.0)
			var own := random.randf() < 0.3
			var way := _random_way(random)
			if Space.planar:
				way = TopDown.flat(way).normalized()
			var length := random.randf_range(0.5, 40.0)
			_test_every_point(ribbons, strand)
			var every := ribbons._touch(strand, centre, radius, own)
			var every_hit := ribbons.first_hit(centre, way, length, others)
			ribbons._bounds.clear()
			var found := ribbons._touch(strand, centre, radius, own)
			var hit := ribbons.first_hit(centre, way, length, others)
			_check(found == every, "a ball skips only far points of a ribbon: %s, not %s" % [found, every])
			_check(hit == every_hit, "a line skips only far points of a ribbon: %s, not %s" % [hit, every_hit])
			touches += 1 if not found.is_empty() else 0
			hits += 1 if not hit.is_empty() else 0
			for other in ribbons.strands:
				skipped += 0 if Ribbons._near_strand(ribbons._bounds_of(other), centre, radius) else 1
			var bounds := ribbons._bounds_of(strand)
			for i in strand.points.size() - 1:
				if Ribbons._near_group(bounds, i - i % Ribbons.GROUP, centre, radius) and not Ribbons._near_piece(strand, bounds, i, centre, radius):
					skipped_pieces += 1
		for ship in ships:
			ship.free()
		ribbons.free()
	_check(touches > 400, "balls touch the ribbons, so the test covers touches (%d)" % touches)
	_check(hits > 250, "lines hit the ribbons, so the test covers hits (%d)" % hits)
	_check(skipped > 5000, "balls skip whole strands, so the test covers skipping (%d)" % skipped)
	_check(skipped_pieces > 5000, "balls skip far pieces in the groups that they test, so the test covers it (%d)" % skipped_pieces)
	Space.size = Vector3.ZERO
	Space.planar = false


## Gives a strand bounds that keep every point, so that a touch or a hit tests them all.
func _test_every_point(ribbons: Ribbons, strand: Ribbons.Strand) -> void:
	ribbons._bounds.clear()
	var bounds := ribbons._group_bounds(strand)
	var reaches := PackedFloat64Array()
	for group in bounds[1].size():
		reaches.append(INF)
	bounds[1] = reaches
	bounds[3] = Vector3.INF
	var piece_reaches := PackedFloat64Array()
	for piece in bounds[7].size():
		piece_reaches.append(INF)
	bounds[7] = piece_reaches
	ribbons._bounds[strand] = bounds


func _random_way(random: RandomNumberGenerator) -> Vector3:
	return Vector3(random.randf_range(-1.0, 1.0), random.randf_range(-1.0, 1.0), random.randf_range(-1.0, 1.0)).normalized()


## A strand that wanders through space, with 2 or 3 blades, some from origins away from the spine. Some of it is still
## laid, some is fading, and some has faded.
func _random_strand(random: RandomNumberGenerator, ship: Ship, number: int, now: float) -> Ribbons.Strand:
	var strand := Ribbons.Strand.new()
	strand.ship = ship
	strand.blades.assign(Ribbons.FLAT if number % 2 == 0 else ShipModel.HUMP_ANGLES)
	# A cube tail's blades reach much less far across than its cubes, so that the test covers the bounds of its band.
	strand.reach = random.randf_range(0.5, 2.0) * (0.25 if CubeTail.lays_cubes(ship) else 1.0)
	if number % 3 == 0:
		for blade in strand.blades.size():
			strand.origins.append(Vector2(random.randf_range(-1.5, 1.5), random.randf_range(-1.5, 1.5)))
	var count := random.randi_range(2, 70)
	strand.started = now - count * Ribbons.LAY_EVERY - random.randf_range(0.0, 1.0)
	strand.stopped = INF if number % 2 == 0 else now - random.randf_range(0.0, 0.5)
	var at := Space.wrap(_random_way(random) * random.randf_range(0.0, 700.0))
	var way := _random_way(random)
	for i in count:
		way = (way + _random_way(random) * 0.3).normalized()
		if Space.planar:
			# In a top-down level, the ship that lays the strand flies on the plane.
			way = TopDown.flat(way).normalized() if TopDown.flat(way).length() > 0.01 else Vector3.RIGHT
		at += way * random.randf_range(1.0, 8.0)
		var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
		strand.points.append(at)
		strand.sides.append(side)
		strand.ups.append(side.cross(way).normalized())
		strand.laid.append(strand.started + i * Ribbons.LAY_EVERY)
		strand.hues.append(random.randf())
	return strand
