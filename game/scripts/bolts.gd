class_name Bolts
extends Node3D
## The shots in flight. While a pilot holds fire, the ship fires a stream of short bolts.
## Each bolt flies in a straight line at a fixed speed, crosses the edges of looping space,
## and gets weaker with the distance it travels (see Space.shot_strength()).
## Each bolt has the colour of its ship's energy. A shield blocks the share of it that its colour blocks (see
## Energy), and so does a ribbon, which lets the rest of the bolt go on.
## A drone that bursts throws shards: short, weak bolts of its colour that no ship fired.

signal body_destroyed(shooter: Ship, body: Body)
## A bolt hit a body, and did not destroy it, or did.
signal body_hit(shooter: Ship, body: Body)
## A ship's shield blocked some or all of a bolt.
signal shield_blocked(shooter: Ship, ship: Ship)
## How short the bolt is that a drone's shard makes.
const SHARD_LENGTH := 1.2
## A bolt with less than this share of its power left after a ribbon stops there.
const SPENT := 0.05

const MOST_BOLTS := 512
## The length of one bolt, and its thickness.
const LENGTH := 4.0
const THICKNESS := 0.1
## A bolt can not hit the ship that fired it until it has flown this far, so that it does not hit the ship as it leaves.
## After that, it can: in a noodle, a bolt that goes round a short axis comes back and hits its own ship from behind.
const SAFE_DISTANCE := 10.0


class Bolt:
	var shooter: Ship
	var position := Vector3.ZERO
	var direction := Vector3.FORWARD
	var travelled := 0.0
	var speed := 0.0
	var range := 0.0
	var damage := 0.0
	var colour := Color.WHITE
	var hue := 0.0
	## The share of the bolt that is left, after ribbons have blocked some of it.
	var power := 1.0
	## The ribbons that it has gone through, so that each takes its share once.
	var passed: Array = []
	## True for a drone's shard: it is short, and fades out over its own short range.
	var shard := false

	## How strong the bolt is now, from 0 to 1, from how far it has gone.
	func strength(at_distance: float) -> float:
		if shard:
			return clampf(1.0 - at_distance / range, 0.0, 1.0) * power
		return Space.shot_strength(at_distance) * power


var bolts: Array[Bolt] = []
## Draws every bolt. Images draws copies of it in the neighbour noodles.
var drawing := MultiMeshInstance3D.new()

var _multimesh := MultiMesh.new()


func _init() -> void:
	var bar := CylinderMesh.new()
	bar.top_radius = THICKNESS
	bar.bottom_radius = THICKNESS
	bar.height = 1.0
	bar.radial_segments = 6
	bar.rings = 2
	_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_multimesh.use_colors = true
	_multimesh.use_custom_data = true
	_multimesh.mesh = bar
	_multimesh.instance_count = MOST_BOLTS
	_multimesh.visible_instance_count = 0
	drawing.multimesh = _multimesh
	# Every ship fires at the same speed for now, so one speed for the shift is enough.
	drawing.material_override = Looks.bolts(1.5, Ship.SHOT_SPEED)
	add_child(drawing)


## Fires one bolt from a point, in the direction that the ship points.
func fire(ship: Ship, from: Vector3) -> void:
	if bolts.size() >= MOST_BOLTS:
		return
	var bolt := Bolt.new()
	bolt.shooter = ship
	bolt.position = Space.wrap(from)
	bolt.direction = ship.forward()
	bolt.speed = ship.shot_speed
	bolt.range = ship.laser_range()
	bolt.damage = ship.damage_per_second / ship.fire_rate
	bolt.colour = ship.shot_colour
	bolt.hue = ship.hue
	bolts.append(bolt)


## Throws shards from a point in every way: count of them, of a hue, each flying at speed to reach range, and
## doing damage at full strength.
func spray(from: Vector3, hue: float, count: int, speed: float, reach: float, damage: float) -> void:
	for i in count:
		if bolts.size() >= MOST_BOLTS:
			return
		var bolt := Bolt.new()
		bolt.shard = true
		bolt.position = Space.wrap(from)
		# Evenly around a ball, from a spiral, so that no way is empty.
		var height := 1.0 - 2.0 * (i + 0.5) / count
		var around := i * PI * (3.0 - sqrt(5.0))
		bolt.direction = Vector3(cos(around) * sqrt(1.0 - height * height), height, sin(around) * sqrt(1.0 - height * height))
		bolt.speed = speed
		bolt.range = reach
		bolt.damage = damage
		bolt.hue = hue
		bolt.colour = Energy.colour(hue)
		bolts.append(bolt)


## Takes away the bolts that ship fired, when the ship leaves the game.
func forget(ship: Ship) -> void:
	bolts = bolts.filter(func(bolt: Bolt) -> bool: return bolt.shard or bolt.shooter != ship)


## Ribbons, if given, stop bolts.
## barriers are things that block a share of a bolt by colour, as ribbons and hue walls: each has
## first_hit(origin, direction, max_range, passed).
func step(delta: float, bodies: Array[Body], barriers: Array = []) -> void:
	var flying: Array[Bolt] = []
	for bolt in bolts:
		var move := minf(bolt.speed * delta, bolt.range - bolt.travelled)
		var ignore: Body = bolt.shooter if bolt.travelled < SAFE_DISTANCE else null
		var hit := Space.first_hit(bolt.position, bolt.direction, move, bodies, ignore)
		for barrier: Object in barriers:
			var ribbon: Dictionary = barrier.first_hit(bolt.position, bolt.direction, hit.distance, bolt.passed)
			while not ribbon.is_empty():
				# A ribbon or wall takes its share of the bolt. The rest goes on.
				bolt.power *= 1.0 - Energy.block(ribbon["hue"], bolt.hue) * ribbon["brightness"]
				bolt.passed.append(ribbon["strand"])
				if bolt.power < SPENT:
					break
				ribbon = barrier.first_hit(bolt.position, bolt.direction, hit.distance, bolt.passed)
		if bolt.power < SPENT:
			continue
		if hit.body != null:
			var strength := bolt.strength(bolt.travelled + hit.distance)
			if hit.body is Ship and hit.body.shield_blocks(-bolt.direction):
				var blocked := Energy.block(hit.body.hue, bolt.hue)
				strength *= 1.0 - blocked
				if blocked > 0.0:
					shield_blocked.emit(bolt.shooter, hit.body)
			if strength > 0.001:
				body_hit.emit(bolt.shooter, hit.body)
				if hit.body.take_damage(bolt.damage * strength):
					body_destroyed.emit(bolt.shooter, hit.body)
			continue
		bolt.position = Space.wrap(bolt.position + bolt.direction * move)
		bolt.travelled += move
		if bolt.travelled < bolt.range:
			flying.append(bolt)
	bolts = flying
	_draw()


## Puts each bolt in the drawing. The custom data carries its strength and how far it has travelled, for the shader.
func _draw() -> void:
	_multimesh.visible_instance_count = bolts.size()
	for i in bolts.size():
		var bolt := bolts[i]
		var length := minf(SHARD_LENGTH if bolt.shard else LENGTH, bolt.travelled + 0.01)
		var along := bolt.direction * length
		var side := bolt.direction.cross(Vector3.UP)
		if side.length_squared() < 0.0001:
			side = bolt.direction.cross(Vector3.RIGHT)
		side = side.normalized()
		var basis := Basis(side, along, side.cross(bolt.direction))
		_multimesh.set_instance_transform(i, Transform3D(basis, bolt.position - along / 2.0))
		_multimesh.set_instance_color(i, bolt.colour)
		_multimesh.set_instance_custom_data(i, Color(bolt.strength(bolt.travelled), bolt.travelled, 0.0, 0.0))


## How many bolts each ship has in flight, by ship.
func in_flight() -> Dictionary:
	var counts := {}
	for bolt in bolts:
		if bolt.shard:
			continue
		counts[bolt.shooter] = counts.get(bolt.shooter, 0) + 1
	return counts
