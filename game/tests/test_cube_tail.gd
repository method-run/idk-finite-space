extends SceneTree
## Checks the cube tail of the cubes ship: how its cubes are laid, how they fade, and how they stop ships, bolts, and
## drones by the ribbon's rules.
## Run from the repository root: npm test

const STEP := 1.0 / 60.0
## About how many steps the afterburner takes to spool up, while the shield flows to the back.
const SPOOL := 20
## How many lines cross the tail when the test measures how often a ship or a bolt gets through.
const CROSSINGS := 400
## How many cubes for each metre the tests lay where they check the rules that matter when cubes crowd: six times as
## many as in play.
const CROWDED := 2.4

var _failures := 0


func _init() -> void:
	Space.size = Vector3.ZERO
	_test_only_cube_tail_kinds_lay_cubes()
	_test_cubes_do_not_touch()
	_test_cube_sizes()
	_test_the_box_is_as_wide_as_a_ribbon()
	_test_cubes_stay_in_the_swept_body()
	_test_ships_get_through_sometimes_and_bolts_more_often()
	_test_a_hull_goes_through_the_cubes()
	_test_a_shield_of_the_cubes_colour_is_stopped()
	_test_a_shield_of_another_colour_is_bogged_down()
	_test_faded_cubes_do_less_damage()
	_test_a_ship_does_not_crash_into_its_fresh_cubes()
	_test_cubes_block_bolts_by_colour()
	_test_cubes_push_drones_aside()
	_test_cubes_fade_from_the_tip()
	_test_a_joiner_lays_the_same_cubes()
	_test_a_piece_comes_over_steps()
	_test_cubes_work_across_the_edge()
	_test_on_the_plane_a_cube_tail_is_a_band()
	_test_on_the_plane_a_cube_tail_stops_bolts_by_colour()
	_test_on_the_plane_a_cube_tail_holds_ships_as_a_ribbon_does()
	_test_the_shader_fades_each_tail()
	_test_more_tails_than_numbers()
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


## A cubes ship that burns its afterburner.
func _burner(boost := true) -> Ship:
	var ship := Ship.new()
	ship.kind = ShipKinds.CUBES
	ship.command.thrust = Vector3(0.0, 0.0, -1.0)
	ship.command.boost = boost
	return ship


## A ship with no shield: it fires all the time.
func _unshielded(ship: Ship) -> void:
	ship.bolts_in_flight = 1000
	ship.update_shield()


## The cubes of the first strand, as [middle, x, y, z, half edge, laid, hue].
func _cubes(ribbons: Ribbons) -> Array:
	var cubes := []
	for slot in ribbons.cube_tails.cubes_of(ribbons.strands[0]):
		cubes.append(ribbons.cube_tails.cube(slot))
	return cubes


func _test_only_cube_tail_kinds_lay_cubes() -> void:
	var ribbons := Ribbons.new()
	var cubes_ship := _burner()
	var wedge := _burner()
	wedge.kind = ShipKinds.WEDGE
	wedge.position = Vector3(0.0, 50.0, 0.0)
	_steps(ribbons, [cubes_ship, wedge], 40 + SPOOL)
	_check(ribbons.strands.size() == 2, "both ships lay a strand")
	var cubes_strand: Ribbons.Strand = ribbons.strands[0] if ribbons.strands[0].ship == cubes_ship else ribbons.strands[1]
	var wedge_strand: Ribbons.Strand = ribbons.strands[1] if cubes_strand == ribbons.strands[0] else ribbons.strands[0]
	_check(ribbons.cube_tails.owns(cubes_strand) and not ribbons.cube_tails.owns(wedge_strand), "the cubes ship lays a cube tail, and the wedge a ribbon")
	_check(ribbons.cube_tails.cubes_of(cubes_strand).size() > 8 and ribbons.cube_tails.cubes_of(wedge_strand).is_empty(), "only the cube tail has cubes")
	_check(ribbons.drawing.mesh.get_surface_count() == 1, "the ribbon is still drawn")
	var mesh := ribbons.drawing.mesh as ArrayMesh
	var drawn := mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var near_cubes := 0
	for point in drawn:
		if point.distance_to(cubes_ship.position) < 30.0:
			near_cubes += 1
	_check(near_cubes == 0, "the ribbon's drawing leaves out the cube tail")
	cubes_ship.free()
	wedge.free()
	ribbons.free()


## A tail laid while the ship turns and rolls, so that its pieces bend and twist. Its cubes crowd.
func _turning_tail(ribbons: Ribbons, size := 1.0) -> Ship:
	ribbons.cube_tails.per_metre = CROWDED
	var ship := _burner()
	ship.size = size
	ship.command.turn = Vector3(0.4, 0.25, 0.6)
	_steps(ribbons, [ship], 100 + SPOOL)
	return ship


## True when two boxes, each [middle, x, y, z, half edge], have room between them: a gap along one of the 15 axes
## that can part two boxes.
static func _apart(a: Array, b: Array) -> bool:
	var d: Vector3 = b[0] - a[0]
	var axes: Array[Vector3] = [a[1], a[2], a[3], b[1], b[2], b[3]]
	for i in 3:
		for j in 3:
			var across: Vector3 = (a[1 + i] as Vector3).cross(b[1 + j])
			if across.length() > 0.001:
				axes.append(across.normalized())
	for axis in axes:
		var spread := 0.0
		for box: Array in [a, b]:
			spread += box[4] * (absf(axis.dot(box[1])) + absf(axis.dot(box[2])) + absf(axis.dot(box[3])))
		if absf(d.dot(axis)) > spread:
			return true
	return false


func _test_cubes_do_not_touch() -> void:
	var ribbons := Ribbons.new()
	var ship := _turning_tail(ribbons)
	var cubes := _cubes(ribbons)
	var touching := 0
	for i in cubes.size():
		for j in range(i + 1, cubes.size()):
			var reach: float = (cubes[i][4] + cubes[j][4]) * sqrt(3.0)
			if (cubes[i][0] as Vector3).distance_to(cubes[j][0]) < reach and not _apart(cubes[i], cubes[j]):
				touching += 1
	_check(cubes.size() > 300, "a long burn lays many cubes")
	_check(touching == 0, "no two cubes touch: %d pairs do" % touching)
	ship.free()
	ribbons.free()


func _test_cube_sizes() -> void:
	for size: float in [1.0, 1.5]:
		var ribbons := Ribbons.new()
		var ship := _turning_tail(ribbons, size)
		var smallest := INF
		var largest := 0.0
		for each: Array in _cubes(ribbons):
			smallest = minf(smallest, each[4] * 2.0)
			largest = maxf(largest, each[4] * 2.0)
		var span := CubeTail.SHIP_SPAN * size
		_check(smallest >= span / 6.0 - 0.001 and largest <= span / 2.0 + 0.001, "cubes are from a sixth to half the ship's size, at size %.1f: %.2f to %.2f m" % [size, smallest, largest])
		_check(largest > span * 0.4 and smallest < span * 0.2, "cube sizes vary over most of that range")
		ship.free()
		ribbons.free()


## How far a point is outside the box that the cubes fill, at the moment of the piece of a strand that ends at point i
## when the point is deepest in it: 0 when the point is inside the box then. The test looks for that moment in 21
## steps, then in 21 finer steps around the best.
static func _outside_box(point: Vector3, strand: Ribbons.Strand, i: int, size: float) -> float:
	var best := INF
	var best_share := 0.0
	for sample in 21:
		var share := sample / 20.0
		var out := _outside_at(point, strand, i, size, share)
		if out < best:
			best = out
			best_share = share
	for sample in 21:
		var share := clampf(best_share + (sample - 10) / 200.0, 0.0, 1.0)
		best = minf(best, _outside_at(point, strand, i, size, share))
	return best


## How far a point is outside the box that the cubes fill, at a share of the way along the piece that ends at point i.
static func _outside_at(point: Vector3, strand: Ribbons.Strand, i: int, size: float, share: float) -> float:
	var x: Vector3 = strand.sides[i - 1].lerp(strand.sides[i], share).normalized()
	var up: Vector3 = strand.ups[i - 1].lerp(strand.ups[i], share)
	var y := (up - x * x.dot(up)).normalized()
	var z := x.cross(y)
	var middle: Vector3 = strand.points[i - 1].lerp(strand.points[i], share) - z * Ribbons.TAIL * size
	var d := point - middle
	var local := Vector3(d.dot(x), d.dot(y), d.dot(z))
	var low := CubeTail.FILL_MIN * size
	var high := CubeTail.FILL_MAX * size
	var out := 0.0
	for axis in 3:
		out = maxf(out, maxf(low[axis] - local[axis], local[axis] - high[axis]))
	return out


## The box that the cubes fill is the big block's shape, made bigger, so that its diagonal across is as wide as the
## wedge's ribbon when it has fanned out: twice the wingspan.
func _test_the_box_is_as_wide_as_a_ribbon() -> void:
	var box := CubeTail.FILL_MAX - CubeTail.FILL_MIN
	var block := CubesModel.BLOCK_MAX - CubesModel.BLOCK_MIN
	var diagonal := Vector2(box.x, box.y).length()
	_check(absf(diagonal - 2.0 * Ribbons.WINGSPAN) < 0.05, "the box's diagonal across is as wide as a fanned wedge ribbon: %.2f m" % diagonal)
	_check(absf(box.x / box.y - block.x / block.y) < 0.01 and is_equal_approx(box.z, block.z), "the box has the big block's shape across, and its depth along the way")


func _test_cubes_stay_in_the_swept_body() -> void:
	var ribbons := Ribbons.new()
	var ship := _turning_tail(ribbons)
	var strand: Ribbons.Strand = ribbons.strands[0]
	var worst := 0.0
	var cubes := _cubes(ribbons)
	for each: Array in cubes:
		var middle: Vector3 = each[0]
		# The cube is in the box at one moment of one piece, near it. Its corners must all be in the box then.
		var cube_out := INF
		for i in range(1, strand.points.size()):
			if strand.points[i].distance_to(middle) > 12.0:
				continue
			var corners_out := 0.0
			for corner_number in 8:
				var signs := Vector3(corner_number & 1, (corner_number >> 1) & 1, (corner_number >> 2) & 1) * 2.0 - Vector3.ONE
				var corner: Vector3 = middle + (each[1] * signs.x + each[2] * signs.y + each[3] * signs.z) * each[4]
				corners_out = maxf(corners_out, _outside_box(corner, strand, i, ship.size))
			cube_out = minf(cube_out, corners_out)
		worst = maxf(worst, cube_out)
	# The search steps are half a percent of a piece, so a corner can seem a centimetre or two out.
	_check(cubes.size() > 300 and worst < 0.03, "every corner of every cube is in the box that the cubes fill, as the ship carried it along: the worst is %.3f m out" % worst)
	ship.free()
	ribbons.free()


## A straight tail, laid along -z from the origin, as long as the given number of steps lays. It still burns.
func _straight_tail(ribbons: Ribbons, steps := 90) -> Ship:
	var ship := _burner()
	_steps(ribbons, [ship], steps + SPOOL)
	return ship


## Lines across a straight tail: each crosses the tail's line at a random place along it and a random place across the
## box that the cubes fill, at a random angle around the tail and up to 20 degrees off square. A ship that flies a line
## gets through when its ball touches no cube. A bolt gets through when the line meets none.
func _test_ships_get_through_sometimes_and_bolts_more_often() -> void:
	var ribbons := Ribbons.new()
	var ship := _straight_tail(ribbons)
	var strand: Ribbons.Strand = ribbons.strands[0]
	var start := strand.points[0].z - 15.0
	var end := strand.points[-1].z + 15.0
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var ships_through := 0
	var bolts_through := 0
	var reach := 14.0
	for line in CROSSINGS:
		var along := random.randf_range(end, start)
		var across := Vector3(random.randf_range(-0.9, 0.9) * CubeTail.FILL_MAX.x, random.randf_range(-0.9, 0.9) * CubeTail.FILL_MAX.y, along)
		var angle := random.randf_range(0.0, TAU)
		var tilt := deg_to_rad(random.randf_range(-20.0, 20.0))
		var way := Vector3(cos(angle) * cos(tilt), sin(angle) * cos(tilt), sin(tilt))
		var from := across - way * reach
		if ribbons.first_hit(from, way, 2.0 * reach).is_empty():
			bolts_through += 1
		var touched := false
		var walked := 0.0
		while walked <= 2.0 * reach and not touched:
			touched = not ribbons.cube_tails.touch(strand, from + way * walked, ship.radius, false).is_empty()
			walked += 0.2
		if not touched:
			ships_through += 1
	var ship_share := float(ships_through) / CROSSINGS
	var bolt_share := float(bolts_through) / CROSSINGS
	print("Across the cube tail: %.1f%% of ships get through, and %.1f%% of bolts" % [ship_share * 100.0, bolt_share * 100.0])
	_check(ship_share >= 0.05 and ship_share <= 0.3, "a ship sometimes gets through the gaps: %.1f%% did" % (ship_share * 100.0))
	_check(bolt_share >= 0.85 and bolt_share > ship_share, "a bolt gets through more often than a ship: %.1f%% did" % (bolt_share * 100.0))
	ship.free()
	ribbons.free()


## A cube tail across the way of a ship: a cubes ship burns along x, then a second ship flies into it along z.
func _wall(ribbons: Ribbons) -> Ship:
	var layer := _burner()
	layer.basis = Basis.looking_at(Vector3.RIGHT, Vector3.UP)
	layer.position = Vector3(-30.0, 0.0, 0.0)
	_steps(ribbons, [layer], 60)
	layer.command.boost = false
	layer.position = Vector3(0.0, 400.0, 0.0)  # out of the way
	layer.velocity = Vector3.ZERO
	layer.command.thrust = Vector3.ZERO
	return layer


## The middle of a cube of the wall's tail for a ship that flies along -z to meet head on: of the cubes within 1 m
## above or below the tail's middle line, the one nearest to x.
func _cube_to_meet(ribbons: Ribbons, x: float) -> Vector3:
	var best := Vector3.INF
	for slot in ribbons.cube_tails.cubes_of(ribbons.strands[0]):
		var middle: Vector3 = ribbons.cube_tails.cube(slot)[0]
		if absf(middle.y) <= 1.0 and absf(middle.x - x) < absf(best.x - x):
			best = middle
	return best


## A ship that flies along -z toward the wall, from z = 15, at a place across it, and at a height.
func _flier(towards_wall_from: float, height := 0.0) -> Ship:
	var ship := Ship.new()
	ship.position = Vector3(towards_wall_from, height, 15.0)
	ship.basis = Basis.looking_at(Vector3.FORWARD, Vector3.UP)  # toward -z, through the tail at z = 0
	ship.velocity = Vector3.FORWARD * 30.0
	ship.command.thrust = Vector3(0.0, 0.0, -1.0)
	return ship


## Flies a ship on through the cubes for a number of steps. keep_speed holds its speed, as a pilot who pushes on.
func _fly(ribbons: Ribbons, ship: Ship, count: int, keep_speed := false) -> void:
	for i in count:
		if keep_speed:
			ship.velocity = Vector3.FORWARD * 30.0
		ship.position += ship.velocity * STEP
		ribbons.step(STEP, [], [ship])


func _test_a_hull_goes_through_the_cubes() -> void:
	var ribbons := Ribbons.new()
	var layer := _wall(ribbons)
	var cube := _cube_to_meet(ribbons, -10.0)
	var ship := _flier(cube.x, cube.y)
	ship.basis = Basis.looking_at(Vector3.FORWARD + Vector3.RIGHT * 3.0, Vector3.UP)  # side on: the shield misses
	_unshielded(ship)
	var crashes := []
	ribbons.ship_crashed.connect(func(_owner: Ship, crashed: Ship) -> void: crashes.append(crashed))
	ribbons.strands[0].stopped = INF  # still burning: the cubes are whole
	_fly(ribbons, ship, 60)
	_check(ship.position.z < -5.0, "a hull goes through the cubes")
	_check(crashes.size() == 1, "a ship that goes through the cubes crashes once")
	_check(is_equal_approx(ship.health, 1.0 - Ribbons.CRASH_DAMAGE), "whole cubes do as much damage to a hull as a whole ribbon")
	layer.free()
	ship.free()
	ribbons.free()


## True when a ship of a radius that flies along -z, at a cube's place across the tail, meets no other cube first.
func _clear_way_to(ribbons: Ribbons, cube: Vector3, radius: float) -> bool:
	for slot in ribbons.cube_tails.cubes_of(ribbons.strands[0]):
		var other: Array = ribbons.cube_tails.cube(slot)
		var middle: Vector3 = other[0]
		if middle != cube and middle.z >= cube.z and Vector2(middle.x - cube.x, middle.y - cube.y).length() < radius + other[4] * sqrt(3.0):
			return false
	return true


## Ships of the cubes' colour fly nose first at each cube near the middle of the tail that has no other cube before it.
## The shield keeps each hull off the cubes, and the cubes do it no harm. A cube that meets a ship's side, where the
## shield is not, hurts the hull as any other cube does.
func _test_a_shield_of_the_cubes_colour_is_stopped() -> void:
	var ribbons := Ribbons.new()
	var layer := _wall(ribbons)
	var strand: Ribbons.Strand = ribbons.strands[0]
	strand.stopped = INF
	var kept_off := 0
	var hurt := 0
	var through := 0
	var tries := 0
	for slot in ribbons.cube_tails.cubes_of(strand):
		var cube: Vector3 = ribbons.cube_tails.cube(slot)[0]
		var ship := _flier(cube.x, cube.y)
		if absf(cube.y) > 1.5 or not _clear_way_to(ribbons, cube, ship.radius):
			ship.free()
			continue
		ship.set_hue(layer.hue + Energy.SAME_ARC * 0.4)  # within the same-colour arc
		ship.update_shield()
		# How deep the ship's ball goes into a cube, at most.
		var deepest := 0.0
		for i in 60:
			ship.position += ship.velocity * STEP
			ribbons.step(STEP, [], [ship])
			var touch := ribbons.cube_tails.touch(strand, ship.position, ship.radius, false)
			if not touch.is_empty():
				deepest = maxf(deepest, ship.radius - (touch[0] as Vector3).length())
		tries += 1
		if deepest < 0.05:
			kept_off += 1
		if ship.health < 1.0:
			hurt += 1
		if ship.position.z < -5.0:
			through += 1
		ship.free()
	print("Ships of the cubes' colour that fly at a cube: %d of %d get through after the shield holds them" % [through, tries])
	_check(tries >= 5 and kept_off == tries and hurt == 0, "nose first, the shield keeps the hull off cubes of its colour, and they do no damage: %d of %d kept off, %d hurt" % [kept_off, tries, hurt])
	layer.free()
	ribbons.free()


func _test_a_shield_of_another_colour_is_bogged_down() -> void:
	var results := {}
	for apart: float in [0.25, 0.5]:
		var ribbons := Ribbons.new()
		var layer := _wall(ribbons)
		ribbons.strands[0].stopped = INF
		var cube := _cube_to_meet(ribbons, -10.0)
		var ship := _flier(cube.x, cube.y)
		ship.set_hue(layer.hue + apart)
		ship.update_shield()
		_fly(ribbons, ship, 60)
		results[apart] = [ship.position.z, ship.velocity.length(), ship.health]
		layer.free()
		ship.free()
		ribbons.free()
	var between: Array = results[0.25]
	var opposite: Array = results[0.5]
	_check(between[0] < -5.0 and opposite[0] < -5.0, "a shield of another colour goes through the cubes")
	_check(between[1] < 29.0 and opposite[1] > 29.9, "the cubes bog down a shield of a near colour, and not one of the opposite colour")
	_check(between[2] < 1.0 and between[2] > opposite[2], "the hull takes some damage behind a shield of a near colour, and more behind one of the opposite colour")
	_check(is_equal_approx(opposite[2], 1.0 - Ribbons.CRASH_DAMAGE), "a shield of the opposite colour blocks nothing")


func _test_faded_cubes_do_less_damage() -> void:
	var ribbons := Ribbons.new()
	var layer := _wall(ribbons)
	var strand: Ribbons.Strand = ribbons.strands[0]
	strand.stopped = ribbons.time
	# Wait until the cube to meet, near x = -10, is about half bright.
	var cube := _cube_to_meet(ribbons, -10.0)
	var probe := -1
	for slot in ribbons.cube_tails.cubes_of(strand):
		if ribbons.cube_tails.cube(slot)[0] == cube:
			probe = slot
	while ribbons.cube_tails.brightness(strand, probe) > 0.55:
		ribbons.step(STEP, [], [])
	var ship := _flier(cube.x, cube.y)
	ship.position.z = cube.z + 3.0  # right next to the cube, so that it meets it before it fades more
	ship.basis = Basis.looking_at(Vector3.FORWARD + Vector3.RIGHT * 3.0, Vector3.UP)
	_unshielded(ship)
	_fly(ribbons, ship, 60)
	_check(ship.position.z < -5.0, "faded cubes let a ship through")
	_check(ship.health < 1.0 and ship.health > 1.0 - Ribbons.CRASH_DAMAGE, "faded cubes do less damage: health %.2f" % ship.health)
	layer.free()
	ship.free()
	ribbons.free()


func _test_a_ship_does_not_crash_into_its_fresh_cubes() -> void:
	var ribbons := Ribbons.new()
	var ship := _burner()
	var crashes := []
	ribbons.ship_crashed.connect(func(_owner: Ship, crashed: Ship) -> void: crashes.append(crashed))
	_steps(ribbons, [ship], 120)
	_check(crashes.is_empty() and ship.health == 1.0, "a ship that burns straight on does not crash into its own cubes")
	ship.command.boost = false
	_steps(ribbons, [ship], 60)
	_check(crashes.is_empty() and ship.health == 1.0, "a ship that lets go of the afterburner does not crash into the cubes just behind it")
	# Then it turns back, and flies into its own tail side on.
	var strand: Ribbons.Strand = ribbons.strands[0]
	_unshielded(ship)
	strand.stopped = INF
	# Toward a cube near the tail's 10th point, near the tail's middle line.
	var cube := Vector3.INF
	for slot in ribbons.cube_tails.cubes_of(strand):
		var middle: Vector3 = ribbons.cube_tails.cube(slot)[0]
		if absf(middle.y) <= 1.0 and middle.distance_to(strand.points[10]) < cube.distance_to(strand.points[10]):
			cube = middle
	ship.position = cube + Vector3.RIGHT * 10.0
	ship.basis = Basis.looking_at(Vector3.LEFT, Vector3.UP)
	for i in 40:
		ship.velocity = Vector3.LEFT * 30.0
		ship.position += ship.velocity * STEP
		ribbons.step(STEP, [], [ship])
	_check(crashes.size() == 1, "a ship crashes into its own older cubes")
	ship.free()
	ribbons.free()


func _test_cubes_block_bolts_by_colour() -> void:
	var damage := {}
	var gap_damage := -1.0
	for apart: float in [0.0, 0.25, 0.5, -1.0]:
		var ribbons := Ribbons.new()
		var layer := _wall(ribbons)
		ribbons.strands[0].stopped = INF
		# A line along -z through a cube, and for apart -1, one beside it that goes through a gap.
		var cube := _cube_to_meet(ribbons, -10.0)
		var shot := Vector2(cube.x, cube.y)
		var through_gap := apart < 0.0
		if through_gap:
			for i in 200:
				shot.x = cube.x + i * 0.05
				if ribbons.first_hit(Vector3(shot.x, shot.y, 20.0), Vector3.FORWARD, 40.0).is_empty():
					break
		var target := Ship.new()
		target.position = Vector3(shot.x, shot.y, -20.0)
		_unshielded(target)
		var shooter := Ship.new()
		shooter.position = Vector3(shot.x, shot.y, 20.0)
		shooter.basis = Basis.looking_at(Vector3.FORWARD, Vector3.UP)
		shooter.set_hue(layer.hue + (0.5 if through_gap else apart))
		var bolts := Bolts.new()
		bolts.fire(shooter, shooter.position)
		var bodies: Array[Body] = [target]
		for i in 30:
			bolts.step(STEP, bodies, [ribbons])
		if through_gap:
			gap_damage = 1.0 - target.health
		else:
			damage[apart] = 1.0 - target.health
		for each in [layer, target, shooter]:
			each.free()
		bolts.free()
		ribbons.free()
	_check(damage[0.0] == 0.0, "a cube stops a bolt of its own colour")
	_check(damage[0.25] > 0.0 and damage[0.25] < damage[0.5], "a cube blocks part of a bolt of a near colour")
	_check(damage[0.5] > 0.09, "a bolt of the opposite colour goes through a cube whole")
	_check(is_equal_approx(gap_damage, damage[0.5]), "a bolt that goes through a gap between the cubes goes on whole")


func _test_cubes_push_drones_aside() -> void:
	var ribbons := Ribbons.new()
	var layer := _wall(ribbons)
	ribbons.strands[0].stopped = INF
	var drone := Drone.new()
	var start := _cube_to_meet(ribbons, -10.0) + Vector3(0.0, 0.0, 0.5)
	drone.home = start
	drone.position = drone.home
	drone.wander = 0.0
	var bodies: Array[Body] = [drone]
	for i in 3:
		ribbons.step(STEP, [], bodies)
	_check(ribbons.cube_tails.touch(ribbons.strands[0], drone.position, drone.radius - 0.01, false).is_empty() and drone.health == 1.0, "the cubes push a drone aside, and do not hurt it")
	_check(drone.home.distance_to(start) > 0.1, "the drone stays pushed aside")
	layer.free()
	drone.free()
	ribbons.free()


func _test_cubes_fade_from_the_tip() -> void:
	var ribbons := Ribbons.new()
	ribbons.cube_tails.per_metre = CROWDED
	var ship := _burner()
	_steps(ribbons, [ship], 60 + SPOOL)
	ship.command.boost = false
	_steps(ribbons, [ship], 1)
	var strand: Ribbons.Strand = ribbons.strands[0]
	var slots := ribbons.cube_tails.cubes_of(strand)
	var count := slots.size()
	_steps(ribbons, [ship], int(Ribbons.FADE_TIME * 60.0) - 2)
	_check(ribbons.cube_tails.cubes_of(strand).size() == count and ribbons.cube_tails.brightness(strand, slots[-1]) == 1.0, "for a moment after the afterburner stops, the tail stays whole")
	_steps(ribbons, [ship], 20)
	slots = ribbons.cube_tails.cubes_of(strand)
	var oldest := ribbons.cube_tails.brightness(strand, slots[0])
	var newest := ribbons.cube_tails.brightness(strand, slots[-1])
	_check(slots.size() < count, "then the cubes at the tip go first")
	_check(oldest < newest and newest == 1.0, "the tail fades toward its tip, and is bright near the ship")
	var softer := 0
	for slot in slots:
		var shine := ribbons.cube_tails.brightness(strand, slot)
		if shine > 0.0 and shine < 1.0:
			softer += 1
	_check(softer > 5, "the fading end is soft: many cubes are part bright")
	_steps(ribbons, [ship], 90)
	_check(ribbons.strands.is_empty() and ribbons.cube_tails.count() == 0, "the tail fades as fast as it was laid, then every cube is gone")
	ship.free()
	ribbons.free()


## The host's ribbons send the newest points of the strand each time they lay one, as Machine does, rounded to the
## 32-bit numbers of a message. A joiner's ribbons take them, and lay their own cubes.
func _test_a_joiner_lays_the_same_cubes() -> void:
	for lose: bool in [false, true]:
		var host := Ribbons.new()
		var joiner := Ribbons.new()
		joiner.follows_host = true
		host.cube_tails.per_metre = CROWDED
		joiner.cube_tails.per_metre = CROWDED
		var ship := _burner()
		ship.command.turn = Vector3(0.3, 0.0, 0.4)
		var sent := 0
		for i in 90 + SPOOL:
			ship.step(STEP)
			host.step(STEP, [ship], [ship])
			joiner.time = host.time
			if i % 3 == 0 and not host.strands.is_empty():
				sent += 1
				# Lose every message in a run of eight, once, past what the four newest points cover.
				if not (lose and sent >= 20 and sent < 28):
					_send(host, joiner, ship)
			joiner.step(STEP, [], [])
		var host_cubes := _cubes(host)
		var joiner_cubes := _cubes(joiner)
		var nearest := 0.0
		for each: Array in joiner_cubes:
			var best := INF
			for other: Array in host_cubes:
				best = minf(best, (each[0] as Vector3).distance_to(other[0]) + absf(each[4] - other[4]))
			nearest = maxf(nearest, best)
		if not lose:
			_check(joiner_cubes.size() == host_cubes.size() and nearest < 0.001, "a joiner lays the same cubes as the host, from the points that it sends: %d and %d cubes, %.4f m apart" % [joiner_cubes.size(), host_cubes.size(), nearest])
		else:
			_check(absf(joiner_cubes.size() - host_cubes.size()) < host_cubes.size() * 0.05, "a joiner that misses points still lays about as many cubes: %d and %d" % [joiner_cubes.size(), host_cubes.size()])
		ship.free()
		host.free()
		joiner.free()


## The cubes of a new piece come over the steps until the next point, so that no one step lays them all. A joiner
## that takes the whole strand at once lays all its pieces in one step but the newest. Both end with the same cubes.
func _test_a_piece_comes_over_steps() -> void:
	var host := Ribbons.new()
	host.cube_tails.per_metre = CROWDED
	var ship := _burner()
	ship.command.turn = Vector3(0.3, 0.0, 0.4)
	var most_in_a_step := 0
	for i in 60 + SPOOL:
		var before := host.cube_tails.count()
		ship.step(STEP)
		host.step(STEP, [ship], [ship])
		most_in_a_step = maxi(most_in_a_step, host.cube_tails.count() - before)
	var strand: Ribbons.Strand = host.strands[0]
	var largest := 0
	for piece: PackedInt32Array in host.cube_tails._trails[strand].pieces:
		largest = maxi(largest, piece.size())
	_check(largest >= 6 and most_in_a_step <= largest / 2, "no one step lays a whole piece: up to %d cubes in a step, and up to %d in a piece" % [most_in_a_step, largest])
	var joiner := Ribbons.new()
	joiner.follows_host = true
	joiner.cube_tails.per_metre = CROWDED
	joiner.time = host.time
	var points := []
	for i in strand.points.size():
		points.append([strand.last_index - (strand.points.size() - 1 - i), strand.points[i], strand.sides[i], strand.ups[i], strand.laid[i], strand.hues[i]])
	joiner.take_strand(ship, strand.serial, strand.started, INF, strand.blades, strand.reach, points)
	joiner.cube_tails.sync()
	var laid_at_once := joiner.cube_tails.count()
	for i in CubeTail.SPREAD:
		host.cube_tails.sync()
		joiner.cube_tails.sync()
	var host_cubes := _cubes(host)
	var joiner_cubes := _cubes(joiner)
	var same := host_cubes.size() == joiner_cubes.size()
	for i in mini(host_cubes.size(), joiner_cubes.size()):
		same = same and host_cubes[i] == joiner_cubes[i]
	_check(laid_at_once > host_cubes.size() - largest, "a joiner that takes the whole strand lays all but the newest piece at once")
	_check(same, "laid over steps, or all at once, the cubes are the same: %d and %d" % [host_cubes.size(), joiner_cubes.size()])
	ship.free()
	host.free()
	joiner.free()


func _send(host: Ribbons, joiner: Ribbons, ship: Ship) -> void:
	for strand in host.strands_to_send():
		var points := []
		var newest := mini(strand.points.size(), Ribbons.POINTS_PER_MESSAGE)
		for i in range(strand.points.size() - newest, strand.points.size()):
			var numbers := PackedFloat32Array([strand.laid[i], strand.hues[i]])
			points.append([strand.last_index - (strand.points.size() - 1 - i), strand.points[i], strand.sides[i], strand.ups[i], numbers[0], numbers[1]])
		var times := PackedFloat32Array([strand.started, strand.stopped if strand.stopped != INF else -1.0])
		joiner.take_strand(ship, strand.serial, times[0], times[1] if times[1] >= 0.0 else INF, strand.blades, strand.reach, points)


## In a noodle, a tail that crosses an edge of space: its cubes are drawn in one copy of space, and balls and lines on
## the other side of the edge meet them.
func _test_cubes_work_across_the_edge() -> void:
	Space.size = Vector3(80.0, 1500.0, 80.0)
	var ribbons := Ribbons.new()
	var ship := _burner()
	ship.basis = Basis.looking_at(Vector3.RIGHT, Vector3.UP)
	ship.velocity = Vector3.RIGHT * 90.0  # at full speed, so that the tail starts at about x = 30, and crosses x = 40
	_steps(ribbons, [ship], 30 + SPOOL)
	var strand: Ribbons.Strand = ribbons.strands[0]
	var in_one_copy := true
	var past_edge := 0
	var balls_that_meet := 0
	var lines_that_meet := 0
	for slot in ribbons.cube_tails.cubes_of(strand):
		var drawn := ribbons.cube_tails.drawn(slot).origin
		in_one_copy = in_one_copy and absf(drawn.x) <= 40.0 and absf(drawn.z) <= 40.0
		var middle: Vector3 = ribbons.cube_tails.cube(slot)[0]
		if middle.x <= 40.0:
			continue
		# Past the edge: a ball and a line on this side of the edge, where the cube is in the next copy of space.
		past_edge += 1
		var here := middle - Vector3(80.0, 0.0, 0.0)
		if not ribbons.cube_tails.touch(strand, here + Vector3(0.0, 0.0, 2.0), 2.0, false).is_empty():
			balls_that_meet += 1
		if not ribbons.first_hit(here + Vector3(0.0, 0.0, 6.0), Vector3.FORWARD, 12.0).is_empty():
			lines_that_meet += 1
	_check(past_edge > 3, "the tail runs on past the edge of space: %d cubes" % past_edge)
	_check(in_one_copy, "each cube is drawn in the copy of space around the middle")
	_check(balls_that_meet == past_edge, "a ball just past the edge meets the cubes on the other side: %d of %d" % [balls_that_meet, past_edge])
	_check(lines_that_meet == past_edge, "a line just past the edge meets the cubes on the other side: %d of %d" % [lines_that_meet, past_edge])
	ship.free()
	ribbons.free()
	Space.size = Vector3.ZERO


## Makes the space of a top-down level, such as the Arena: one plane that loops, 160 m by 90 m. Then a cubes ship lays
## a tail along x, on the plane, as _wall() does. The tail stays bright.
func _wall_on_plane(ribbons: Ribbons) -> Ship:
	Space.size = Vector3(160.0, 0.0, 90.0)
	Space.planar = true
	var layer := _wall(ribbons)
	ribbons.strands[0].stopped = INF
	return layer


func _leave_the_plane() -> void:
	Space.size = Vector3.ZERO
	Space.planar = false


## Lines along -z, at y = 0, from z = 20, that cross the tail of _wall_on_plane(), from x = -20 to x = 0 each 0.05 m.
## In 3D, a line meets only the cubes that cross the plane. Returns the places across x of the lines that meet no cube.
func _gaps_in_3d(ribbons: Ribbons) -> Array[float]:
	Space.planar = false
	var gaps: Array[float] = []
	for i in 400:
		var x := -20.0 + i * 0.05
		if ribbons.first_hit(Vector3(x, 0.0, 20.0), Vector3.FORWARD, 40.0).is_empty():
			gaps.append(x)
	Space.planar = true
	return gaps


## In a top-down level, a cube tail is a band on the plane, as a ribbon is there. Its band is as wide as the box that
## its cubes fill. A ball anywhere over the band touches it, between the cubes too, and the way out is along the plane,
## away from the tail's middle. A line across the tail meets the band's edge, also where it would pass between the
## cubes in 3D.
func _test_on_the_plane_a_cube_tail_is_a_band() -> void:
	var ribbons := Ribbons.new()
	var layer := _wall_on_plane(ribbons)
	var strand: Ribbons.Strand = ribbons.strands[0]
	var reach := CubeTail.reach_across(1.0)
	var balls := 0
	var balls_in := 0
	var out_along_plane := 0
	var between_cubes := 0
	var lines := 0
	var lines_at_edge := 0
	# At each point in the tail's middle part, and halfway to the next.
	for i in range(2, strand.points.size() - 2):
		var across := TopDown.flat(strand.sides[i]).normalized()
		for along: float in [0.0, 0.5]:
			var middle := strand.points[i].lerp(strand.points[i + 1], along)
			for share: float in [-0.9, -0.45, 0.45, 0.9]:
				var centre := middle + across * reach * share
				var touch := ribbons._touch(strand, centre, 0.25, false)
				balls += 1
				if touch.is_empty():
					continue
				balls_in += 1
				if absf(touch[1].y) < 0.001 and touch[1].dot(across * signf(share)) > 0.99:
					out_along_plane += 1
				# In 3D, the ball would have to touch a cube.
				if ribbons.cube_tails.touch(strand, centre, 0.25, false).is_empty():
					between_cubes += 1
			var hit := ribbons.first_hit(middle + across * 10.0, -across, 20.0)
			lines += 1
			if hit.has("distance") and absf(hit["distance"] - (10.0 - reach)) < 0.01 and hit["strand"] == strand:
				lines_at_edge += 1
	var outside := ribbons._touch(strand, strand.points[strand.points.size() / 2] + Vector3.BACK * (reach + 0.3), 0.25, false)
	_check(balls >= 40 and balls_in == balls, "on the plane, a ball anywhere over a cube tail touches it: %d of %d" % [balls_in, balls])
	_check(between_cubes > 0, "the test covers balls between the cubes, which touch no cube in 3D: %d" % between_cubes)
	_check(out_along_plane == balls_in, "the way out of a cube tail on the plane is along the plane, away from its middle: %d of %d" % [out_along_plane, balls_in])
	_check(outside.is_empty(), "a ball beside the band of a cube tail does not touch it")
	_check(lines >= 10 and lines_at_edge == lines, "a line across a cube tail on the plane meets its band's edge, %.2f m from its middle: %d of %d" % [reach, lines_at_edge, lines])
	_check(not _gaps_in_3d(ribbons).is_empty(), "in 3D, some lines pass between the cubes of the same tail")
	layer.free()
	ribbons.free()
	_leave_the_plane()


## On the plane, a bolt across a cube tail loses the share that the tail's colour blocks, as at a ribbon: a bolt of
## the tail's colour stops, also on a line that passes between the cubes in 3D. One of the opposite colour goes on whole.
func _test_on_the_plane_a_cube_tail_stops_bolts_by_colour() -> void:
	var damage := {}
	for apart: float in [0.0, 0.25, 0.5]:
		var ribbons := Ribbons.new()
		var layer := _wall_on_plane(ribbons)
		var gaps := _gaps_in_3d(ribbons)
		var x: float = gaps[gaps.size() / 2] if not gaps.is_empty() else -10.0
		var target := Ship.new()
		target.position = Vector3(x, 0.0, -20.0)
		_unshielded(target)
		var shooter := Ship.new()
		shooter.position = Vector3(x, 0.0, 20.0)
		shooter.basis = Basis.looking_at(Vector3.FORWARD, Vector3.UP)
		shooter.set_hue(layer.hue + apart)
		var bolts := Bolts.new()
		bolts.fire(shooter, shooter.position)
		var bodies: Array[Body] = [target]
		for i in 30:
			bolts.step(STEP, bodies, [ribbons])
		damage[apart] = 1.0 - target.health
		for each in [layer, target, shooter]:
			each.free()
		bolts.free()
		ribbons.free()
	_leave_the_plane()
	_check(damage[0.0] == 0.0, "on the plane, a cube tail stops a bolt of its own colour, also where the bolt would pass between its cubes in 3D")
	_check(damage[0.25] > 0.0 and damage[0.25] < damage[0.5], "on the plane, a cube tail blocks part of a bolt of a near colour")
	_check(damage[0.5] > 0.09, "on the plane, a bolt of the opposite colour goes through a cube tail whole")


## On the plane, a ship that flies into a cube tail meets its band, as at a ribbon there. A shield of the tail's colour
## meets a wall: the ship stays out, along the plane, and takes no damage. A hull with no shield goes through, and
## takes a ribbon's crash damage once.
func _test_on_the_plane_a_cube_tail_holds_ships_as_a_ribbon_does() -> void:
	var results := {}
	for shielded: bool in [true, false]:
		var ribbons := Ribbons.new()
		var layer := _wall_on_plane(ribbons)
		var gaps := _gaps_in_3d(ribbons)
		var ship := _flier(gaps[gaps.size() / 2] if not gaps.is_empty() else -10.0)
		if shielded:
			ship.set_hue(layer.hue)
			ship.update_shield()
		else:
			_unshielded(ship)
		_fly(ribbons, ship, 60)
		results[shielded] = [ship.position, ship.health]
		layer.free()
		ship.free()
		ribbons.free()
	_leave_the_plane()
	var held: Array = results[true]
	var through: Array = results[false]
	var edge := CubeTail.reach_across(1.0) + 2.0
	_check(held[0].z > edge - 0.1 and absf(held[0].y) < 0.001 and held[1] == 1.0, "on the plane, a shield of a cube tail's colour stays out of its band, and is not hurt: z %.2f, health %.2f" % [held[0].z, held[1]])
	_check(through[0].z < -5.0 and is_equal_approx(through[1], 1.0 - Ribbons.CRASH_DAMAGE), "on the plane, a hull goes through a cube tail, and takes a ribbon's crash damage once: health %.2f" % through[1])


## The shader works out how bright each cube is from its tail's fade time, and from when the cube was laid. That gives
## the same brightness as the game's own rule, which the crashes use. A tail's number is free again once it is gone.
func _test_the_shader_fades_each_tail() -> void:
	var ribbons := Ribbons.new()
	var ship := _burner()
	_steps(ribbons, [ship], 60 + SPOOL)
	var strand: Ribbons.Strand = ribbons.strands[0]
	var number: int = ribbons.cube_tails._trails[strand].number
	_check(number >= 0 and ribbons.cube_tails._tail_fades[number] == CubeTail.NEVER, "while a tail burns, the shader does not fade it")
	ship.command.boost = false
	_steps(ribbons, [ship], 15)
	var fade: float = ribbons.cube_tails._tail_fades[number]
	_check(is_equal_approx(fade, strand.stopped + Ribbons.FADE_TIME - strand.started), "when a tail stops, the shader gets its fade time")
	var worst := 0.0
	for slot in ribbons.cube_tails.cubes_of(strand):
		var laid := PackedFloat32Array([ribbons.cube_tails.cube(slot)[5]])[0]
		var shader_shine := clampf((fade + laid - ribbons.time) / Ribbons.FADE_TIME, 0.0, 1.0)
		worst = maxf(worst, absf(shader_shine - ribbons.cube_tails.brightness(strand, slot)))
	_check(worst < 0.01, "the shader's fade is the game's fade: they differ by up to %.4f" % worst)
	_steps(ribbons, [ship], 120)
	_check(ribbons.strands.is_empty() and number in ribbons.cube_tails._free_numbers, "a tail that has gone gives its number back")
	ship.free()
	ribbons.free()


## A joiner takes more burning tails than the shader has numbers for. The oldest tail loses its cubes, and each tail
## with cubes keeps a number of its own.
func _test_more_tails_than_numbers() -> void:
	var ribbons := Ribbons.new()
	ribbons.follows_host = true
	var ship := Ship.new()
	ship.kind = ShipKinds.CUBES
	var count := CubeTail.MOST_TAILS + 2
	var blades: Array[float] = [0.0]
	for serial in count:
		var points := []
		for i in 3:
			points.append([i, Vector3(serial * 3.0, 0.0, -i * 4.0), Vector3.RIGHT, Vector3.UP, serial * 0.01 + i * 0.05, 0.0])
		ribbons.take_strand(ship, serial, serial * 0.01, INF, blades, 1.0, points)
		ribbons.step(STEP, [], [])
	var numbers := {}
	var with_cubes := 0
	for strand in ribbons.strands:
		if not ribbons.cube_tails.cubes_of(strand).is_empty():
			with_cubes += 1
			numbers[ribbons.cube_tails._trails[strand].number] = true
	_check(ribbons.strands.size() == count, "the joiner keeps every tail")
	_check(with_cubes == CubeTail.MOST_TAILS and numbers.size() == CubeTail.MOST_TAILS, "as many tails as there are numbers have cubes, each with its own number: %d tails, %d numbers" % [with_cubes, numbers.size()])
	_check(ribbons.cube_tails.cubes_of(ribbons.strands[0]).is_empty() and ribbons.cube_tails.cubes_of(ribbons.strands[1]).is_empty(), "the oldest tails lose their cubes")
	ship.free()
	ribbons.free()
