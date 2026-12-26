class_name Interior
extends Node3D
## A level inside solid rock: rooms and tunnels carved out of it. Space is flat here: no noodle, and no curved view.
## The Mine's rooms are lit in each room's own colour, with wormholes that link far rooms. The Pretzel's walls have
## colours of their own.
##
## The Mine is a Godot scene of CSG shapes, so it can be changed in Godot's editor. Its first shape is the solid
## rock. Shapes that subtract carve the rooms and tunnels, and shapes that add put rock back, as pillars and cover.
## Marker3D nodes in the scene's groups say where things go:
## - "spawn": where players start and come back. The marker's facing is the ship's facing.
## - "open": open space for drones and dust, out to the marker's "reach" metadata, in metres.
## - "wormhole": one mouth of a wormhole. Two mouths with the same "pair" metadata are linked.
## OmniLight3D nodes in the scene light the rooms.
##
## The Pretzel's scene is a Pretzel node, which adds its own markers. Code shapes its walls, ahead of time. See Pretzel.
##
## The game makes the rock into one mesh, which is both the picture and the solid. See bake().

## The radius of a wormhole's mouth, in metres. A body whose centre goes into it comes out of the other mouth.
const MOUTH_RADIUS := 7.0
## The rock's colour, a little warmer than the asteroids', so that the room lights colour it.
const ROCK := Color(0.42, 0.38, 0.34)
## How far apart the faint lines on the rock are, in metres.
const GRID := 8.0
## The colour of each pair of mouths, by the pair's name. A pair with another name is white.
const PAIR_COLOURS := {"amber": Color(1.0, 0.62, 0.15), "cyan": Color(0.25, 0.85, 1.0)}


## One mouth of a wormhole.
class Mouth:
	var place := Transform3D.IDENTITY
	var pair := ""
	## The index of the mouth at the other end, in Interior.mouths.
	var other := -1


## Where players start, with their facing.
var spawns: Array[Transform3D] = []
## Open space: the centre as xyz, and how far the open space reaches from it as w.
var open_places: Array[Vector4] = []
var mouths: Array[Mouth] = []
## The faces of the rooms and tunnels, as triangles, without the outside of the rock. For the minimap.
var cave_faces := PackedVector3Array()
## The ways through the rooms and tunnels, for bots. Null until the rock is baked.
var paths: Paths

var _carving: Node3D


func _init(scene_path: String) -> void:
	_carving = (load(scene_path) as PackedScene).instantiate()
	for child in _carving.get_children():
		if child is Marker3D:
			_read_marker(child)
	_link_mouths()


func _read_marker(marker: Marker3D) -> void:
	if marker.is_in_group("spawn"):
		spawns.append(marker.transform)
	if marker.is_in_group("open"):
		var at := marker.position
		open_places.append(Vector4(at.x, at.y, at.z, marker.get_meta("reach", 10.0)))
	if marker.is_in_group("wormhole"):
		var mouth := Mouth.new()
		mouth.place = marker.transform
		mouth.pair = marker.get_meta("pair", "")
		mouths.append(mouth)


func _link_mouths() -> void:
	for i in mouths.size():
		for j in mouths.size():
			if i != j and mouths[i].pair == mouths[j].pair:
				mouths[i].other = j


func _ready() -> void:
	add_child(_carving)
	# The lights stay when the shapes go, so they move out of the scene.
	# Each player's cameras see only that player's own layers, so the lights are on every layer.
	for child in _carving.get_children():
		if child is Light3D:
			child.reparent(self)
			(child as Light3D).layers = 0xFFFFF


## Bakes the rock into structures: one mesh to draw, and the same faces as the solid. Each player's view draws the
## wormholes' mouths itself: see PlayerView.see_mouths(). Returns false while Godot has not yet worked the shapes out, which takes until they are in the tree.
func bake(structures: Structures) -> bool:
	if _carving == null:
		return true
	if _carving is Pretzel:
		_add_pretzel(structures)
	elif not _bake_shapes(structures):
		return false
	_carving.queue_free()
	_carving = null
	return true


## Bakes the CSG shapes of a level such as the Mine. Returns false while Godot has not yet worked them out.
func _bake_shapes(structures: Structures) -> bool:
	var mesh: ArrayMesh = (_carving as CSGShape3D).bake_static_mesh()
	if mesh == null or mesh.get_surface_count() == 0:
		return false
	var rock := Looks.solid(ROCK)
	rock.set_shader_parameter("grid_spacing", GRID)
	structures.add_faces(mesh, rock)
	cave_faces = _without_outside(mesh.get_faces(), (_carving.get_child(0) as CSGBox3D).size / 2.0)
	paths = Paths.new(Paths.points_in(_carving), mouths, structures)
	return true


## Adds the Pretzel's walls, which were made ahead of time, with their colours. They are the walls of the tunnels,
## rooms, and core only, so a box of faces far outside them closes the rock.
func _add_pretzel(structures: Structures) -> void:
	var mesh := Pretzel.rock()
	var rock := Looks.solid(Color.WHITE)
	rock.set_shader_parameter("grid_spacing", GRID)
	rock.set_shader_parameter("self_light", Pretzel.SELF_LIGHT)
	rock.set_shader_parameter("has_strip", true)
	rock.set_shader_parameter("strip_edges", Pretzel.strip_edges())
	structures.add_faces(mesh, rock)
	structures.add_solid_faces(Pretzel.closing_box())
	cave_faces = mesh.get_faces()
	paths = Paths.new(Pretzel.path_points(), mouths, structures)


## The triangles that are not on the outside of the rock's box, whose half size is half.
static func _without_outside(faces: PackedVector3Array, half: Vector3) -> PackedVector3Array:
	var kept := PackedVector3Array()
	for i in range(0, faces.size(), 3):
		var first := faces[i].abs()
		# Most triangles are inside the box, and their first corner shows it.
		if absf(first.x - half.x) > 0.01 and absf(first.y - half.y) > 0.01 and absf(first.z - half.z) > 0.01:
			kept.append_array(faces.slice(i, i + 3))
			continue
		var outside := false
		for axis in 3:
			for side in [-1.0, 1.0]:
				var on := 0
				for k in 3:
					if absf(faces[i + k][axis] - side * half[axis]) < 0.01:
						on += 1
				outside = outside or on == 3
		if not outside:
			kept.append_array(faces.slice(i, i + 3))
	return kept


## Takes a body that goes into a mouth out of the other mouth. It comes out on the far side, as if it had gone
## through, still going away from the mouth. Its speed and facing turn by the turn between the two mouths.
## Returns true when it went through. Drones hover round a home of their own, so only ships go through. ship is a Ship,
## or a ShipState that a machine steps again online.
func pass_through(ship: Object) -> bool:
	for mouth in mouths:
		if mouth.other < 0:
			continue
		var into: Vector3 = ship.position - mouth.place.origin
		if into.length() >= MOUTH_RADIUS:
			continue
		var moving: Vector3 = ship.velocity + ship.fall
		# Only a body that goes in passes, so one that has just come out does not go straight back.
		if moving.dot(into) >= 0.0:
			continue
		var out: Mouth = mouths[mouth.other]
		var turn := out.place.basis * mouth.place.basis.inverse()
		var away := -(turn * into)
		if away.length() < 0.01:
			away = turn * moving
		ship.position = out.place.origin + away.normalized() * (MOUTH_RADIUS + ship.radius + 0.5)
		ship.basis = (turn * (ship.basis as Basis)).orthonormalized()
		ship.velocity = turn * ship.velocity
		ship.fall = turn * ship.fall
		return true
	return false


## A random point in the open space, from the game's own random numbers. The game checks that it is clear.
func random_point(random: RandomNumberGenerator) -> Vector3:
	var place := open_places[random.randi_range(0, open_places.size() - 1)]
	var way := Vector3(random.randfn(), random.randfn(), random.randfn()).normalized()
	return Vector3(place.x, place.y, place.z) + way * place.w * pow(random.randf(), 1.0 / 3.0)
