class_name Drone
extends Body
## A target. It drifts slowly around its home and does not shoot.

var wander := 6.0
var _age := 0.0


func _init() -> void:
	radius = 4.0


func _move(delta: float) -> void:
	_age += delta
	position = home + wander * Vector3(cos(_age * 0.5), sin(_age * 0.35), sin(_age * 0.5))


func _build_shape(shape_material: Material) -> void:
	var ball := MeshInstance3D.new()
	var ball_mesh := SphereMesh.new()
	ball_mesh.radius = radius
	ball_mesh.height = radius * 2.0
	ball.mesh = ball_mesh
	ball.material_override = shape_material
	add_child(ball)
