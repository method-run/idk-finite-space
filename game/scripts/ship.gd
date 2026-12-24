class_name Ship
extends Body
## A ship that moves and turns freely in every direction.
## The ship does not use Godot physics. This code moves it, one step at a time.

## The afterburner starts to burn.
signal afterburner_lit
## How fast every ship's bolts fly, in metres a second.
const SHOT_SPEED := 160.0

var max_speed := 45.0
## How fast the ship reaches the speed that the pilot asks for, in metres a second, each second.
## Lower is more momentum: the ship takes longer to speed up and to change direction.
var acceleration := 60.0
## How fast the ship slows down while it coasts, with no thrust, in metres a second, each second.
## It is much lower than acceleration, so that the ship drifts for a moment after the pilot lets go.
var coast_slowing := 15.0
## The afterburner: while the pilot holds it, the ship pushes forward up to this many times its top speed.
## It burns power. When the pilot lets go, the ship's momentum carries the extra speed for a moment.
var boost_speed := 2.0
var boost_acceleration := 135.0
## The ship's power that the afterburner has not spent, from 0 to 1. A full burn spends it in power_burn_time
## seconds. It refills in power_refill_time seconds, from power_refill_delay seconds after the afterburner stops.
var power := 1.0
var power_burn_time := 3.75
var power_refill_time := 4.0
var power_refill_delay := 0.75
## After the bar runs empty, the afterburner cannot burn again until the bar is this full.
var power_after_empty := 0.25
## True while the afterburner burns.
var boosting := false
## True while the pilot wants the afterburner, and the shield is still on its way to the back. The burn starts
## only once the shield is all the way back. Meanwhile the ship rumbles.
var spooling := false
## How hard the ship rumbles, from 0 to 1.
var rumble := 0.0
## The colour of the ship's energy, its bolts, shield, flame, and ribbon: a hue on the colour wheel, from 0 to 1.
## The pilot sweeps it. See Energy.
var hue := 0.0
## How hard the laser sputters, from 0 to 1: 1 while the pilot fires with almost no power, then it fades. The
## muzzle glows softly, and throws sparks. See Game._fire().
var sputter := 0.0
## The colour of the last bolt, shard, ribbon, or wall that struck the ship, and how fresh that is: 1 when it
## struck, falling to 0 over THREAT_MEMORY seconds. Bots defend against it.
var threat_hue := 0.0
var threat := 0.0
const THREAT_MEMORY := 3.0
## Where bolts leave the ship, for a ship of size 1.
const MUZZLE := Vector3(0.0, -0.5, -1.5)
## The laser sputters while its range is below this, in metres: it is not going anywhere.
const SPUTTER_RANGE := 30.0
## How fast the sputter's glow fades after the pilot lets go of fire, in seconds.
const SPUTTER_FADE := 0.3
## True from when the bar runs empty until it is full enough to burn again.
var exhausted := false
## How bright the afterburner's flame is, from 0 to 1. It follows boosting, with a short fade.
var flame := 0.0
## Seconds since the afterburner last burned. The power refills after power_refill_delay.
var since_boost := 0.0
var _flame_material: ShaderMaterial
var _sputter_material: ShaderMaterial

## The shield: a field of light on a shell around the ship. At rest it covers the front third of the ship. While
## the afterburner burns, it flows to the back, and when the burn stops it flows forward again.
## It blocks all damage that strikes the part of the shell it covers. The ship has one pool of power. The
## afterburner spends it, and the bolts in flight borrow it until they expire. The shield is the power that is
## neither spent nor borrowed. As it drains, it shrinks: it reaches SHIELD_ANGLE times its charge from the nose,
## or from the tail.
## The field is measured by its angle from the nose: 0 is the nose, and PI the tail. It has a front edge and a
## back edge. When it flows, the leading edge moves first and the other follows, so it stretches along the ship's
## sides, then gathers again. Bands of light flow across it: toward the nose while the ship fires, into the laser,
## and toward the tail while it burns, into the ribbon.
const SHIELD_ANGLE := deg_to_rad(60.0)
## How far from the ship's centre the shell of the shield is, for a ship of size 1.
const SHIELD_RADIUS := 2.0
## How many of this ship's bolts are in flight. The world counts them each step.
var bolts_in_flight := 0
## The shield's charge, from 0 to 1.
var shield := 1.0
## False for a ship with no shield, as in Snake: it has no charge, it never shows, and the afterburner lights at once,
## with no shield to move to the back first. See Snake.
var has_shield := true
## The share of the full power that the bolts in flight borrow, from 0 to 1.
var laser_share := 0.0
## The shield's shell, and the far shell, with fewer faces, for the copies far from the camera. See _build_glows().
var _shield_mesh := ArrayMesh.new()
var _far_shield_mesh := ArrayMesh.new()
var _shield_material: ShaderMaterial
## True when the shield shows for a camera straight above the ship, as in a top-down level. From there, the shell's
## middle is faint, and its bright rims are seen edge on, so the shell is hard to see. So the shield shows as a flat
## band on the plane of the wings instead: a bright arc at the shell's reach, around the same angles from the nose,
## which fades in toward the ship. The shader shapes it from the shell's values. Set it before the ship enters the
## world. See _make_shield_band().
var shield_from_above := false
## The band across, from its inner edge to its outer edge: each row is how far out it is, as a share of the shield's
## reach, and how bright it is. Its brightest part is at the reach, where the shell is. Its outer edge is soft, and its
## inner edge fades in toward the ship.
const SHIELD_BAND_ROWS: Array[Vector2] = [Vector2(0.5, 0.0), Vector2(0.78, 0.3), Vector2(0.86, 1.0), Vector2(1.04, 1.0),
		Vector2(1.12, 0.0)]
## The parts of each glow: its full mesh, and its far mesh. A glow that shows nothing is hidden, so that no copy draws
## it. See _process().
var _flame_parts: Array[MeshInstance3D] = []
var _sputter_parts: Array[MeshInstance3D] = []
var _shield_parts: Array[MeshInstance3D] = []
## The values that the shield's shader has now, by name, and the front edge, back edge and reach of the mesh's box.
## See _show_shield().
var _shield_shown := {}
var _shield_boxed := Vector3(NAN, NAN, NAN)
## How fast the shield's leading edge and its following edge move when it flows, in radians a second: toward
## the back, more slowly, as the afterburner spools up, and toward the front.
const SHIELD_AFT_LEAD_SPEED := PI / 0.3
const SHIELD_AFT_FOLLOW_SPEED := PI / 0.45
const SHIELD_LEAD_SPEED := PI / 0.2
const SHIELD_FOLLOW_SPEED := PI / 0.35
## The bands of light on the shield: how many to a radian, and how fast they flow, in radians a second.
const SHIELD_BANDS := 2.2
const SHIELD_FLOW_SPEED := 9.0
## The angles of the shield's front and back edges, from the nose.
var shield_front := 0.0
var shield_back := SHIELD_ANGLE
var _shield_flow := 0.0
## Radians per second.
var max_turn_rate := 2.5
var turn_acceleration := 9.0
## How far a shot goes.
var shot_range := 300.0
## Bolts per second while the pilot holds fire.
var fire_rate := 10.0
## Metres per second.
var shot_speed := SHOT_SPEED
## The damage that a full second of fire does at full strength. 1.0 destroys a body.
var damage_per_second := 1.0
## Damage to the ship is divided by this. See ShipStats.
var toughness := 1.0
## The colour of the ship's energy now. set_hue() sets it.
var shot_colour := Energy.colour(0.0)
## Seconds until the ship can fire its next bolt.
var reload := 0.0

var pilot: Pilot
var command := ShipCommand.new()
## The ship's last quarter second: its commands and its states, by step number. Game.step() keeps it.
var history := ShipHistory.new()
## The speed that the ship's engines give it. The ship moves at velocity plus fall.
var velocity := Vector3.ZERO
## The speed that the black hole's gravity gives the ship. The ship's brakes do not take it away: only thrust
## against it does. So a ship that coasts keeps falling.
var fall := Vector3.ZERO
## The velocity that the ship slows to while it coasts, and that its thrust adds to. Zero, except in the black hole
## level near a big rock. The game sets it each step. See Game.set_frame().
var frame := Vector3.ZERO
## How much the frame takes away the hole's pull, from 0 to 1: a ship that moves with a rock, or with an orbit, falls
## with it, so it feels no pull of its own.
var frame_hold := 0.0
## How fast the frame turns: its axis, as long as its turn rate in radians a second. The ship turns with it, so that
## it keeps its facing to a rock that turns as it orbits. Zero, except near a big rock.
var frame_spin := Vector3.ZERO
## True when the ship keeps its speed while it coasts. See Setup.real_inertia.
var inertia := false
## True after an odd number of passes through the wormhole. The world stays the same, but the player sees it in a
## mirror, left to right, and their left and right controls swap. See PlayerView and PlayerPilot.
var mirrored := false
## The fall last shown, so that a ship far from the hole does not set it every step.
var _shown_fall := 0.0
## The hull and the wings, for the image that lingers after a fall. See FallImage.
var body_parts: Array[MeshInstance3D] = []
## The parts of the far model, which the copies far from the camera show in place of body_parts. Empty for a kind
## with no far model. See ShipKinds.far_parts() and Images.
var far_parts: Array[MeshInstance3D] = []
## The ship's radius before it shrinks in a fall.
var _full_radius := 2.0
## The ship steps through this state, so that a saved state steps the same way. See ShipState.
var _flight := ShipState.new()
## How big a ship is at the black sphere. The shaders have the same: FALL_SMALLEST.
const STRETCH_SMALLEST := 0.25
## How fast the ship turns around its own x, y, and z axes.
var turn_rate := Vector3.ZERO


## How big the ship is. 1 is the player's ship. Set it before the ship enters the world.
var size := 1.0
## The material of the big light that shows a player's ship in the outside view, or null.
var beacon_material: ShaderMaterial


func _init() -> void:
	radius = 2.0


func _ready() -> void:
	radius = 2.0 * size
	_full_radius = radius
	super()


func forward() -> Vector3:
	return -basis.z


func _move(delta: float) -> void:
	var was_boosting := boosting
	_flight.take(self)
	_flight.move(command, self, delta)
	_flight.put(self)
	if boosting and not was_boosting:
		afterburner_lit.emit()
	# What follows is only for the picture: the flame, the rumble, the sputter, and the bands on the shield.
	rumble = 1.0 if spooling else move_toward(rumble, 0.0, delta * 8.0)
	_material.set_shader_parameter("rumble", rumble)
	flame = move_toward(flame, 1.0 if boosting else 0.0, delta * 6.0)
	if _flame_material != null:
		_flame_material.set_shader_parameter("strength", flame * randf_range(1.2, 1.8))
		_flame_material.set_shader_parameter("velocity", velocity)
	threat = move_toward(threat, 0.0, delta / THREAT_MEMORY)
	sputter = move_toward(sputter, 0.0, delta / SPUTTER_FADE)
	if _sputter_material != null:
		_sputter_material.set_shader_parameter("strength", sputter * randf_range(0.35, 0.6))
	_flow_bands(delta)


## The ship's radius before it shrinks in a fall.
func full_radius() -> float:
	return _full_radius


## The radius of a ship's ball at a place: it shrinks with the ship's picture near the black hole. The cone's tip is
## only a picture, and cannot be hit.
static func radius_at(full: float, place: Vector3) -> float:
	if Space.hole_strength <= 0.0:
		return full
	return full * lerpf(1.0, STRETCH_SMALLEST, BlackHole.stretch_at(place.length()))


## Notes that energy of a hue struck the ship.
func note_threat(of_hue: float) -> void:
	threat_hue = of_hue
	threat = 1.0


## Changes the colour of the ship's energy: its shots, its shield, and its flame.
func set_hue(new_hue: float) -> void:
	hue = fposmod(new_hue, 1.0)
	shot_colour = Energy.colour(hue)
	if _flame_material != null:
		_flame_material.set_shader_parameter("colour", shot_colour)
	if _shield_material != null:
		_shield_material.set_shader_parameter("colour", shot_colour)
	if _sputter_material != null:
		_sputter_material.set_shader_parameter("colour", shot_colour)
	if _glass_material != null:
		_glass_material.set_shader_parameter("colour", shot_colour)


## How far the laser reaches now: its full range times the power not spent. Borrowed power does not count, so
## holding fire never shortens it. With no power, the laser does not fire.
func laser_range() -> float:
	return shot_range * power


## How many bolts are in flight when the laser fires without a stop: its full power.
func full_laser_in_flight() -> float:
	return fire_rate * shot_range / shot_speed


## Works out the shield's charge: the power less what the bolts in flight borrow. The ship draws it each frame: see
## _show_shield(). Holding fire takes it to nothing at any power, as the laser reaches only as far as the power allows.
## The shield flows between the front and the back as the ship steps.
func update_shield() -> void:
	laser_share = clampf(bolts_in_flight / full_laser_in_flight(), 0.0, 1.0)
	shield = clampf(power - laser_share, 0.0, 1.0) if alive and has_shield else 0.0


## The shield's reach now, from the nose or the tail, in radians.
func shield_angle() -> float:
	return SHIELD_ANGLE * shield


## True when the shield blocks damage that comes from from_direction: the way from the ship toward where it
## comes from.
func shield_blocks(from_direction: Vector3) -> bool:
	if shield < 0.01 or shield_back - shield_front < 0.01:
		return false
	# Vectors are single precision, so straight behind can come out a hair over PI, past the shield's back edge.
	var from_nose := minf(from_direction.normalized().angle_to(forward()), PI)
	return from_nose >= shield_front and from_nose <= shield_back


## The bands of light flow toward the tail while the afterburner burns, toward the nose while the ship fires, and
## slowly at rest. ShipState moves the shield's edges.
func _flow_bands(delta: float) -> void:
	var flow := 0.15
	if boosting or spooling:
		flow = 1.0
	elif command.fire:
		flow = -1.0
	_shield_flow += flow * SHIELD_FLOW_SPEED * delta


## Each frame, the ship shows its shield, its flame, and its sputter as their values are then. Online, the world puts
## each player's ship at now before the frame is drawn, with the values of now. So the glows follow the values,
## whatever sets them.
func _process(_delta: float) -> void:
	_show_shield()
	# A flame or a sputter of no strength shows nothing. It is hidden, so that no copy draws it: see Images.HIDES_META.
	_show_parts(_flame_parts, flame > 0.0)
	_show_parts(_sputter_parts, sputter > 0.0)


static func _show_parts(parts: Array[MeshInstance3D], shown: bool) -> void:
	for part in parts:
		part.visible = shown


## Shows the shield's shell: its edges, its reach, and its bands of light. The shader shapes the shell from these few
## values, so the mesh never changes, and each value goes to the shader only when it changes. See noodle_glow.gdshader.
func _show_shield() -> void:
	if _shield_material == null:
		return
	var shown := alive and has_shield and shield_back - shield_front >= 0.02
	var reach := SHIELD_RADIUS * size if shown else 0.0
	_show_parts(_shield_parts, shown)
	_show_shield_value(&"shield_front", shield_front)
	_show_shield_value(&"shield_back", shield_back)
	_show_shield_value(&"shield_reach", reach)
	# The bands repeat each turn, so their phase stays small, and exact in the shader.
	_show_shield_value(&"shield_flow", fposmod(_shield_flow, TAU))
	# The bands show strongly while the field pours into the laser or the ribbon, and faintly at rest.
	_show_shield_value(&"shield_bands", 0.3 if boosting or spooling or command.fire else 0.08)
	var boxed := Vector3(shield_front, shield_back, reach)
	if boxed != _shield_boxed:
		_shield_boxed = boxed
		_shield_mesh.custom_aabb = _shield_box(shield_front, shield_back, reach)
		_far_shield_mesh.custom_aabb = _shield_mesh.custom_aabb


## A value that the shader does not have yet is NAN here, which is unlike every value.
func _show_shield_value(value_name: StringName, value: float) -> void:
	if _shield_shown.get(value_name, NAN) != value:
		_shield_shown[value_name] = value
		_shield_material.set_shader_parameter(value_name, value)


## The box around the part of the shell that shows, from its front edge to its back edge, in the ship's own space.
## Godot draws the shell and the hulls, which can fade, in order of their boxes, from far to near. So the mesh gets
## this box, not the box of the whole shell. Then a shell at the back of the ship shows over the hull, seen from behind.
static func _shield_box(front: float, back: float, reach: float) -> AABB:
	var across := 1.0 if front < PI / 2.0 and back > PI / 2.0 else maxf(sin(front), sin(back))
	var near := -cos(front)
	var far := -cos(back)
	return AABB(Vector3(-across, -across, near) * reach, Vector3(across * 2.0, across * 2.0, far - near) * reach)


## Builds a shield's shell in mesh, as a fixed grid of SHIELD_RINGS + 1 rings of points, segments points round each
## ring: the shader shapes it. UV is each point's way around the ship's long axis, and UV2.x how far its ring is from
## the front edge to the back edge, from 0 to 1. The points themselves make the whole shell. _show_shield() gives the
## mesh the box of the part that shows.
func _make_shield_mesh(mesh: ArrayMesh, segments: int) -> void:
	var tables := _shield_tables(segments)
	var round_ways: PackedVector2Array = tables[0]
	var points := PackedVector3Array()
	var ways := PackedVector2Array()
	var rings := PackedVector2Array()
	var reach := SHIELD_RADIUS * size
	for ring in SHIELD_RINGS + 1:
		var along := float(ring) / SHIELD_RINGS
		var theta := PI * along
		for segment in segments:
			var way := round_ways[segment]
			points.append(Vector3(way.x * sin(theta), way.y * sin(theta), -cos(theta)) * reach)
			ways.append(way)
			rings.append(Vector2(along, 0.0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = ways
	arrays[Mesh.ARRAY_TEX_UV2] = rings
	arrays[Mesh.ARRAY_INDEX] = tables[1]
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


## Builds the shield's band from above in mesh. See shield_from_above. For each side of the ship, it has SHIELD_RINGS +
## 1 rows along the band, from its front edge to its back edge, and the rows of SHIELD_BAND_ROWS across it. The shader
## shapes it from the shell's values. UV.x is the point's side, -1 for the left and 1 for the right, and UV.y how far out
## it is, as a share of the reach. UV2.x is how far the point is from the front edge to the back edge, from 0 to 1, and
## UV2.y is 1, which tells the shader that the point is on the band. The colour is how bright the point is.
func _make_shield_band(mesh: ArrayMesh) -> void:
	var points := PackedVector3Array()
	var ways := PackedVector2Array()
	var rings := PackedVector2Array()
	var shades := PackedColorArray()
	var corners := PackedInt32Array()
	var across := SHIELD_BAND_ROWS.size()
	var reach := SHIELD_RADIUS * size
	for side: float in [-1.0, 1.0]:
		var first := points.size()
		for ring in SHIELD_RINGS + 1:
			for row in SHIELD_BAND_ROWS:
				# The shader puts each point in its place, so the mesh's own place does not matter.
				points.append(Vector3(side * row.x * reach, 0.0, 0.0))
				ways.append(Vector2(side, row.x))
				rings.append(Vector2(float(ring) / SHIELD_RINGS, 1.0))
				shades.append(Color(row.y, row.y, row.y))
		for ring in SHIELD_RINGS:
			for row in across - 1:
				var a := first + ring * across + row
				corners.append_array([a, a + across, a + 1, a + 1, a + across, a + across + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = ways
	arrays[Mesh.ARRAY_TEX_UV2] = rings
	arrays[Mesh.ARRAY_COLOR] = shades
	arrays[Mesh.ARRAY_INDEX] = corners
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	# The box of every place that the shader can put the band in.
	var widest: float = SHIELD_BAND_ROWS[-1].x * reach
	mesh.custom_aabb = AABB(Vector3(-widest, -0.01, -widest), Vector3(widest * 2.0, 0.02, widest * 2.0))


## The shield's shell has SHIELD_RINGS + 1 rings of points. The full shell has SHIELD_SEGMENTS points round each ring.
## The far shell has FAR_SHIELD_SEGMENTS, so it has half the faces. Its rings are as many, so its rims and its bands of
## light look the same. For a ship of size 1, its edge is at most 0.07 m from round, less than half a pixel at the switch
## distance. See Images.
const SHIELD_RINGS := 12
const SHIELD_SEGMENTS := 24
const FAR_SHIELD_SEGMENTS := 12
## For each count of points round a ring, the tables of a shell, which do not change: the points around one ring, and
## the corners of the shell's triangles. Every ship shares them.
static var _shield_tables_by_segments := {}


static func _shield_tables(segments: int) -> Array:
	if not _shield_tables_by_segments.has(segments):
		var round_ways := PackedVector2Array()
		var corners := PackedInt32Array()
		for segment in segments:
			var phi := TAU * segment / segments
			round_ways.append(Vector2(cos(phi), sin(phi)))
		for ring in SHIELD_RINGS:
			for segment in segments:
				var a := ring * segments + segment
				var b := ring * segments + (segment + 1) % segments
				corners.append_array([a, a + segments, b, b, a + segments, b + segments])
		_shield_tables_by_segments[segments] = [round_ways, corners]
	return _shield_tables_by_segments[segments]


## Tells the shaders how far the ship has fallen into the black hole, so that others see it stretch into a cone that
## points at the hole, and shrink. See noodle_fall_stretch() in the shaders.
func show_motion() -> void:
	super()
	var fall_amount := 0.0
	if Space.hole_strength > 0.0 and alive:
		fall_amount = BlackHole.stretch_at(position.length())
	if fall_amount == _shown_fall and fall_amount == 0.0:
		return
	_shown_fall = fall_amount
	# The ship's ball for hits shrinks with its picture. The cone's tip is only a picture, and cannot be hit.
	radius = _full_radius * lerpf(1.0, STRETCH_SMALLEST, fall_amount)
	var cone := fall_amount * maxf(position.length() - BlackHole.RADIUS, 0.0) * 0.8
	for material: ShaderMaterial in [_material, _flame_material, _sputter_material, _shield_material, beacon_material]:
		if material != null:
			material.set_shader_parameter("fall", fall_amount)
			material.set_shader_parameter("fall_centre", position)
			material.set_shader_parameter("fall_length", cone)
			material.set_shader_parameter("fall_reach", radius)


## A tougher ship takes less from each hit. See ShipStats.
func take_damage(amount: float) -> bool:
	return super(amount / maxf(toughness, 0.01))


func _respawn() -> void:
	super()
	velocity = Vector3.ZERO
	fall = Vector3.ZERO
	mirrored = false
	turn_rate = Vector3.ZERO
	power = 1.0
	boosting = false
	exhausted = false
	flame = 0.0


## The shape of the ribbon that the afterburner lays: blades out from its spine, as angles in degrees around the
## ship's long axis, from its right toward its up. Each ship's shape stands for it. See Ribbons.
var ribbon_blades: Array[float] = Ribbons.FLAT.duplicate()
## Where each blade starts, for a ship of size 1: how far to the right, and how far up, from the ribbon's spine.
## Empty when every blade starts at the spine.
var ribbon_origins: Array[Vector2] = []
## How long each blade is at the ship, for a ship of size 1. It fans out to twice that.
var ribbon_reach := Ribbons.WINGSPAN / 2.0
## The glow of the model's glass parts, in the ship's colour. See _build_parts().
var _glass_material: ShaderMaterial
## The kind of ship: its model and its ribbon. See ShipKinds. Set it before the ship joins the scene.
var kind := ShipKinds.DEFAULT


func _build_shape(shape_material: Material) -> void:
	var entry: Dictionary = ShipKinds.ALL.get(kind, ShipKinds.ALL[ShipKinds.DEFAULT])
	ribbon_blades.assign(entry["ribbon_blades"])
	ribbon_reach = entry["ribbon_reach"]
	ribbon_origins.assign(entry.get("ribbon_origins", []))
	match kind:
		ShipKinds.TRI_HUMP:
			_build_parts(ShipModel.parts(size), shape_material)
		ShipKinds.CUBES:
			_build_parts(CubesModel.parts(size), shape_material)
		ShipKinds.TETRA:
			_build_parts(ShipKinds.tetra_parts(size), shape_material)
		_:
			_build_wedge(shape_material)
	var far := ShipKinds.far_parts(kind, size)
	if not far.is_empty():
		for shape in body_parts:
			shape.set_meta(Images.MODEL_META, Images.FULL)
		_build_parts(far, shape_material, true)
	_build_glows()


## How far behind the ship's middle its afterburner's flame starts, for a ship of size 1: behind the model's engine.
func _flame_back() -> float:
	match kind:
		ShipKinds.TRI_HUMP:
			return ShipModel.middle_engine_centre().z + ShipModel.MIDDLE_ENGINE_RADIUS
		ShipKinds.CUBES:
			return CubesModel.ENGINE_BACK
	return 1.3


## A model from its parts: [mesh, transform, is_glass]. The glass parts glow softly in the ship's colour: the
## tri-hump ship's cockpits, and the cubes ship's window and engines. The parts of the far model go in far_parts, and
## the others in body_parts.
func _build_parts(parts: Array, shape_material: Material, far := false) -> void:
	if _glass_material == null:
		_glass_material = Looks.glow(shot_colour, 0.5)
	for part: Array in parts:
		var shape := MeshInstance3D.new()
		shape.mesh = part[0]
		shape.transform = part[1]
		shape.material_override = _glass_material if part[2] else shape_material
		add_child(shape)
		if far:
			shape.set_meta(Images.MODEL_META, Images.FAR)
			far_parts.append(shape)
		else:
			body_parts.append(shape)


## The first ship: a wedge with a flat wing. See ShipKinds.wedge_parts().
func _build_wedge(shape_material: Material) -> void:
	for part: Array in ShipKinds.wedge_parts(size):
		var shape := MeshInstance3D.new()
		shape.mesh = part[0]
		shape.transform = part[1]
		shape.material_override = shape_material
		add_child(shape)
		body_parts.append(shape)


## The flame, the sputter, and the shield. Each glow has a full mesh, and a far mesh with fewer faces, which the copies
## far from the camera show: there they look the same. See Images.
func _build_glows() -> void:
	# The afterburner's flame: a cone behind the ship that glows while it burns. Its material is shared with the
	# ship's copies, so they all burn together. The far cone has 8 sides, not 64.
	_flame_material = Looks.glow(shot_colour, 0.0)
	for far: bool in [false, true]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.4 * size
		cone.height = 2.6 * size
		if far:
			cone.radial_segments = 8
			cone.rings = 0
		var flame_shape := _add_glow(cone, _flame_material, far, _flame_parts)
		flame_shape.rotation.x = PI / 2.0  # point the tip back
		flame_shape.position.z = (_flame_back() + 1.3) * size

	# The laser's sputter: a soft glow at the muzzle, while the pilot fires with almost no power.
	_sputter_material = Looks.glow(shot_colour, 0.0)
	for far: bool in [false, true]:
		var ball := SphereMesh.new()
		ball.radius = 0.6 * size
		ball.height = 1.2 * size
		ball.radial_segments = 8 if far else 12
		ball.rings = 4 if far else 6
		_add_glow(ball, _sputter_material, far, _sputter_parts).position = MUZZLE * size

	# The shield's shell. The meshes are shared with the ship's copies, and the shader shapes them: see _show_shield().
	# Seen from above, the shield is a flat band in place of the shell. See shield_from_above.
	_shield_material = Looks.glow(shot_colour, 0.3)
	_shield_material.set_shader_parameter("is_shield", true)
	if shield_from_above:
		# One band for both models, so that every copy shows it.
		var band := ArrayMesh.new()
		_make_shield_band(band)
		_add_glow(band, _shield_material, false, _shield_parts)
		_add_glow(band, _shield_material, true, _shield_parts)
	else:
		_make_shield_mesh(_shield_mesh, SHIELD_SEGMENTS)
		_make_shield_mesh(_far_shield_mesh, FAR_SHIELD_SEGMENTS)
		_add_glow(_shield_mesh, _shield_material, false, _shield_parts)
		_add_glow(_far_shield_mesh, _shield_material, true, _shield_parts)
	_show_shield()
	_show_parts(_flame_parts, false)
	_show_parts(_sputter_parts, false)


## Adds a mesh of a glow to the ship's full model or its far model, and to the glow's parts. The glow can hide: see
## _process().
func _add_glow(mesh: Mesh, material: Material, far: bool, parts: Array[MeshInstance3D]) -> MeshInstance3D:
	var shape := MeshInstance3D.new()
	shape.mesh = mesh
	shape.material_override = material
	shape.set_meta(Images.MODEL_META, Images.FAR if far else Images.FULL)
	shape.set_meta(Images.HIDES_META, true)
	add_child(shape)
	parts.append(shape)
	return shape
