class_name Portals
extends Node3D
## The portals of a strip level: pairs of rings on the plane. A ship that flies into one comes out of the other, far
## along the strip, with the same speed and heading. Each portal is black inside, with a ring of light in its pair's
## colour, and is a little larger than a ship.
##
## Only ships go through. A shot or a shard that meets a portal's black middle stops there. The game cuts a ship's tail
## when it goes through, so that the tail does not jump across the strip: see Game.step().

## The radius of a portal's black middle, in metres. A ship is about 4 m long.
const RADIUS := 3.0
## The ring of light around the black middle: how far out its middle is, and how thick it is, in metres.
const RING_RADIUS := 3.3
const RING_THICKNESS := 0.35
## A faint wider ring around it, so that the portal shows from across the screen.
const HALO_RADIUS := 4.2
const HALO_THICKNESS := 0.9
const HALO_STRENGTH := 0.25
## The portals sit a little above the floor and below the ships, so that a ship that goes in shows over the black.
const HEIGHT := -0.5
## A ship goes through when its middle comes this close to a portal's middle.
const ENTER_RADIUS := RADIUS * 0.8

## The pairs: each is {a, b, colour}, with a and b the middles of its two portals.
var pairs: Array[Dictionary] = []


## Places two pairs along the strip, each with its two portals half the strip apart, so that a portal saves the
## longest trip. The four portals are a quarter of the strip apart, on alternate sides of the middle line, between the
## players' starts. See Strip.start_of().
static func for_strip() -> Portals:
	var portals := Portals.new()
	var length := Strip.length()
	var side := Strip.WIDTH * 0.2
	var colours: Array[Color] = [Color(0.3, 0.85, 1.0), Color(1.0, 0.45, 0.85)]
	for i in 2:
		var x := -length / 2.0 + i * length / 4.0
		var a := Vector3(x, 0.0, side if i == 0 else -side)
		var b := Space.wrap(a + Vector3(length / 2.0, 0.0, 0.0))
		b.z = -a.z
		portals.add_pair(a, b, colours[i])
	return portals


## Adds a pair of portals, with their middles at a and b, and draws them.
func add_pair(a: Vector3, b: Vector3, colour: Color) -> void:
	pairs.append({"a": a, "b": b, "colour": colour})
	for middle: Vector3 in [a, b]:
		_draw_portal(middle, colour)


## Moves a ship that has flown into a portal to the other portal of its pair, with the same speed and heading. It comes
## out past the other portal, on the far side of it, so that it does not go straight back. Returns true when it went
## through.
func pass_through(ship: Object) -> bool:
	for pair in pairs:
		for ends: Array in [[pair["a"], pair["b"]], [pair["b"], pair["a"]]]:
			var into := Space.offset(ends[0], ship.position)
			into.y = 0.0
			if into.length() >= ENTER_RADIUS:
				continue
			var moving: Vector3 = ship.velocity
			moving.y = 0.0
			# Only a ship that goes in passes, so one that has just come out does not go straight back.
			if moving.dot(into) >= 0.0:
				continue
			var away := -into
			if away.length() < 0.01:
				away = moving
			ship.position = Space.wrap(ends[1] + away.normalized() * (RADIUS + ship.radius + 0.5))
			return true
	return false


## The first portal that a straight line meets, as a barrier for bolts: see Bolts. A portal stops a bolt at its black
## middle, whatever the bolt's colour. Returns {distance, stops} for the nearest, or {} when the line meets none.
func first_hit(origin: Vector3, direction: Vector3, max_range: float, _passed: Array = []) -> Dictionary:
	var nearest := INF
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length() < 0.0001:
		return {}
	var along_length := flat.length()
	flat /= along_length
	for pair in pairs:
		for middle: Vector3 in [pair["a"], pair["b"]]:
			var to_middle := Space.offset(origin, middle)
			to_middle.y = 0.0
			var along := to_middle.dot(flat)
			var miss := (to_middle - flat * along).length()
			if miss >= RADIUS:
				continue
			var meets := (along - sqrt(RADIUS * RADIUS - miss * miss)) / along_length
			if meets >= 0.0 and meets <= max_range and meets < nearest:
				nearest = meets
	if nearest == INF:
		return {}
	return {"distance": nearest, "stops": true}


## True when a point is in a portal's black middle.
func covers(point: Vector3) -> bool:
	for pair in pairs:
		for middle: Vector3 in [pair["a"], pair["b"]]:
			var to_middle := Space.offset(point, middle)
			to_middle.y = 0.0
			if to_middle.length() < RADIUS:
				return true
	return false


func _draw_portal(middle: Vector3, colour: Color) -> void:
	var holder := Node3D.new()
	holder.position = Vector3(middle.x, HEIGHT, middle.z)
	add_child(holder)
	var black := CylinderMesh.new()
	black.top_radius = RADIUS
	black.bottom_radius = RADIUS
	black.height = 0.1
	black.radial_segments = 48
	var middle_part := MeshInstance3D.new()
	middle_part.mesh = black
	var black_paint := Looks.solid(Color.BLACK)
	black_paint.set_shader_parameter("specular_amount", 0.0)
	middle_part.material_override = black_paint
	holder.add_child(middle_part)
	holder.add_child(_ring(RING_RADIUS, RING_THICKNESS, Looks.glow(colour, 1.6)))
	holder.add_child(_ring(HALO_RADIUS, HALO_THICKNESS, Looks.glow(colour, HALO_STRENGTH)))


static func _ring(radius: float, thickness: float, material: Material) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = radius - thickness / 2.0
	torus.outer_radius = radius + thickness / 2.0
	torus.rings = 64
	torus.ring_segments = 8
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	ring.material_override = material
	ring.scale = Vector3(1.0, 0.2, 1.0)
	return ring
