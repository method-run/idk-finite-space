extends SceneTree
## Times the cube tails of the cubes ship against the ribbons of the wedge, without drawing:
##   sh scripts/godot.sh --headless --path game -s tools/cube_tail_timing.gd
## In the Noodleverse, 8 ships fly about with the afterburner on for 10 seconds. Their power does not run out, so each
## tail is about 900 m long at the end. Each ship fires 10 bolts a second at a point on another ship's tail, and 10
## drones float in the noodle. Then every ship lets go of the afterburner at once, and the tails fade.
## A run as in play follows: 12 cubes ships hold the afterburner all the time, all at once. Their power runs out after
## 3.75 seconds, refills, and they burn again.
## It prints the time of each part of a step, in the order that Ribbons.step() does them: lay the strands, fade them,
## lay and take away the cubes, crashes, and the ribbons' drawing. Then the bolts' step, with their hit tests. A last
## run, with no afterburner, gives the time of the bolts and the crashes with no tails.
## Last, it times a drawing of all the cubes that is built again each frame, as the ribbons' drawing is, to compare
## with the MultiMesh, which the game writes only when a cube comes or goes.
## Headless, the MultiMesh keeps no data, so its writes cost a little less than in the game.

const STEP := 1.0 / 60.0
const DRONES := 10
const SECONDS := 10.0
## Each ship fires a bolt every this many steps.
const FIRE_EVERY := 6
## The parts of a step that it times.
const PARTS := ["lay", "fade", "cubes", "crash", "draw", "bolts"]


func _init() -> void:
	print("Cube tail timing on %s, %s" % [OS.get_name(), OS.get_processor_name()])
	_time(ShipKinds.CUBES, 8, true, true)
	_time(ShipKinds.WEDGE, 8, true, true)
	_time(ShipKinds.CUBES, 8, false, true)
	_time(ShipKinds.CUBES, 12, true, false)
	quit(0)


## Times count ships of a kind. burns: they hold the afterburner, at first. endless: their power does not run out.
func _time(kind: String, count: int, burns: bool, endless: bool) -> void:
	Space.size = Levels.ALL[0]["size"]
	var ribbons := Ribbons.new()
	var bolts := Bolts.new()
	var ships: Array[Ship] = []
	var bodies: Array[Body] = []
	var random := RandomNumberGenerator.new()
	random.seed = 3
	for i in count:
		var ship := Ship.new()
		ship.kind = kind
		ship.set_hue(float(i) / count)
		ship.position = Vector3(random.randf_range(-40.0, 40.0), random.randf_range(-750.0, 750.0), random.randf_range(-40.0, 40.0))
		ship.basis = Basis.looking_at(Vector3.UP, Vector3.BACK)
		ship.shot_range = Space.SHOT_RANGE
		ships.append(ship)
		bodies.append(ship)
	for i in DRONES:
		var drone := Drone.new()
		drone.home = Vector3(random.randf_range(-40.0, 40.0), random.randf_range(-750.0, 750.0), random.randf_range(-40.0, 40.0))
		drone.position = drone.home
		drone.wander = 0.0
		bodies.append(drone)
	var totals := {}
	var worst := {}
	for part in PARTS:
		totals[part] = 0
		worst[part] = 0
	var worst_burning := 0
	var worst_stopping := 0
	var most_cubes := 0
	var burn_steps := roundi(SECONDS / STEP)
	var steps := burn_steps * 3
	# Burn for SECONDS, then let go, and wait until the tails are gone. Without endless power, burn all the time.
	for n in steps:
		var t := n * STEP
		for i in count:
			var ship := ships[i]
			ship.command.thrust = Vector3(0.0, 0.0, -1.0)
			ship.command.boost = burns and (n < burn_steps or not endless)
			ship.command.turn = Vector3(sin(t * 0.7 + i) * 0.3, cos(t * 0.5 + i * 2.0) * 0.3, sin(t * 0.3 + i) * 0.2)
			if endless:
				ship.power = 1.0
			ship.step(STEP)
			if n % FIRE_EVERY == i % FIRE_EVERY:
				# At a point on another ship's tail, half a second behind it.
				var target := ships[(i + 1 + n / FIRE_EVERY % (count - 1)) % count]
				var aim := target.position - target.velocity * 0.5
				var way := Space.offset(ship.position, aim).normalized()
				bolts._fire(ship, ship.position + way * 3.0, way, ship.shot_range, ship.hue, -1)
		var took := {}
		var start := Time.get_ticks_usec()
		# As Ribbons.step() does it.
		ribbons.time += STEP
		for ship in ships:
			ribbons._lay(ship, STEP)
		took["lay"] = Time.get_ticks_usec() - start
		start = Time.get_ticks_usec()
		ribbons._fade()
		took["fade"] = Time.get_ticks_usec() - start
		start = Time.get_ticks_usec()
		ribbons.cube_tails.sync()
		took["cubes"] = Time.get_ticks_usec() - start
		start = Time.get_ticks_usec()
		for body in bodies:
			if body.alive:
				ribbons._crash(body, STEP)
		took["crash"] = Time.get_ticks_usec() - start
		start = Time.get_ticks_usec()
		ribbons._draw()
		took["draw"] = Time.get_ticks_usec() - start
		start = Time.get_ticks_usec()
		bolts.step(STEP, bodies, [ribbons])
		took["bolts"] = Time.get_ticks_usec() - start
		var whole := 0
		for part in PARTS:
			totals[part] += took[part]
			worst[part] = maxi(worst[part], took[part])
			whole += took[part]
		if n < burn_steps or not endless:
			worst_burning = maxi(worst_burning, whole)
		elif n < burn_steps + 60:
			worst_stopping = maxi(worst_stopping, whole)
		most_cubes = maxi(most_cubes, ribbons.cube_tails.count())
		for ship in ships:
			# Keep every ship alive and whole: this times the tails, not the fights.
			ship.health = 1.0
	var what := "%d %s ships" % [count, ShipKinds.ALL[kind]["name"]]
	what += (", endless power" if endless else ", as in play") if burns else ", no afterburner"
	print("%s: %d steps, up to %d cubes, %d bolts at the end. Mean / worst step, in ms:" % [what, steps, most_cubes, bolts.bolts.size()])
	var whole_mean := 0.0
	for part in PARTS:
		var mean: float = totals[part] / 1000.0 / steps
		whole_mean += mean
		print("  %-6s %6.3f / %6.2f" % [part, mean, worst[part] / 1000.0])
	if endless:
		print("  whole  %6.3f; the worst step while burning %.2f, and in the second after the burn stops %.2f" % [
			whole_mean, worst_burning / 1000.0, worst_stopping / 1000.0])
	else:
		print("  whole  %6.3f; the worst step %.2f" % [whole_mean, worst_burning / 1000.0])
	if kind == ShipKinds.CUBES and burns and endless:
		_time_rebuilt_drawing(most_cubes)
	for body in bodies:
		body.free()
	bolts.free()
	ribbons.free()
	Space.size = Vector3.ZERO


## Times a drawing of count cubes that is built again: 36 corners for each, with colours, in one ArrayMesh.
func _time_rebuilt_drawing(count: int) -> void:
	var start := Time.get_ticks_usec()
	var corners := PackedVector3Array()
	var colours := PackedColorArray()
	corners.resize(count * 36)
	colours.resize(count * 36)
	var cube := CubeTail._cube_mesh().surface_get_arrays(0)
	var shape: PackedVector3Array = cube[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = cube[Mesh.ARRAY_INDEX]
	var at := 0
	for i in count:
		var place := Transform3D(Basis.IDENTITY * 0.5, Vector3(i, 0.0, 0.0))
		var colour := Color(1.0, 0.5, 0.2)
		for corner in order:
			corners[at] = place * shape[corner]
			colours[at] = colour
			at += 1
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = corners
	arrays[Mesh.ARRAY_COLOR] = colours
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	print("  A drawing of all %d cubes, built again: %.2f ms each frame" % [count, (Time.get_ticks_usec() - start) / 1000.0])
