class_name Beam
extends MeshInstance3D
## The line of light that a ship fires.

const THICKNESS := 0.06


func _init(colour: Color) -> void:
	var line := CylinderMesh.new()
	line.top_radius = THICKNESS
	line.bottom_radius = THICKNESS
	line.height = 1.0
	line.radial_segments = 8
	line.rings = 32  # many short pieces, so the beam can bend with the noodle
	mesh = line
	material_override = Looks.beam(colour, 1.5)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


func show_between(from: Vector3, to: Vector3) -> void:
	var along := to - from
	var length := along.length()
	if length < 0.001:
		visible = false
		return
	var y := along / length
	var x := y.cross(Vector3.UP)
	if x.length_squared() < 0.0001:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	var z := x.cross(y)
	transform = Transform3D(Basis(x, y * length, z), (from + to) / 2.0)
	visible = true
