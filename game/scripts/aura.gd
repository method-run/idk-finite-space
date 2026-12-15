class_name Aura
extends ColorRect
## In split screen, shows where sounds come from: a wobbly glow on the edges of a player's screen that face
## the sound. Each kind of sound has its own colour (see Sounds.COLOURS), the glow is as strong as the sound is
## loud, and the colours of several sounds add together. The glow fades out when the sound stops.

enum { LEFT, RIGHT, TOP, BOTTOM }
## How fast a glow fades, each second. A sound that goes on, as an engine, adds to its glow every step, so it
## stays at its own strength.
const FADE := 5.0
## How much of a sound's glow goes on every edge, when the sound is straight ahead or straight behind.
const ALL_AROUND := 0.35

## The colour on each edge: left, right, top, bottom. Each is the added colours of its sounds.
var _edges: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _material := ShaderMaterial.new()


func _init() -> void:
	color = Color.WHITE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_material.shader = preload("res://shaders/aura.gdshader")
	material = _material


## Adds a short glow, as for a shot or an explosion. direction is where the sound is, seen from the player's
## camera: x to the right, y up, and z behind. strength is from 0 to 1.
func flash(colour: Color, direction: Vector3, strength: float) -> void:
	var weights := edge_weights(direction)
	for i in 4:
		_edges[i] += Vector3(colour.r, colour.g, colour.b) * strength * weights[i]


## Keeps a glow going for a sound that goes on, as an engine. Call it every step, with the step's length.
func hold(colour: Color, direction: Vector3, strength: float, delta: float) -> void:
	flash(colour, direction, strength * FADE * delta)


## The colour on one edge, for the tests.
func edge(which: int) -> Vector3:
	return _edges[which]


func _process(delta: float) -> void:
	var fade := exp(-FADE * delta)
	for i in 4:
		_edges[i] *= fade
	_material.set_shader_parameter("left_colour", _edges[LEFT])
	_material.set_shader_parameter("right_colour", _edges[RIGHT])
	_material.set_shader_parameter("top_colour", _edges[TOP])
	_material.set_shader_parameter("bottom_colour", _edges[BOTTOM])
	_material.set_shader_parameter("size_px", size)


## How much of a sound's glow goes on each edge: left, right, top, bottom. A sound to the right glows on the
## right edge. A sound straight ahead or behind glows a little on every edge.
static func edge_weights(direction: Vector3) -> Array[float]:
	var across := Vector2(direction.x, direction.y)
	var to_the_side := across.length() / maxf(direction.length(), 0.001)
	var weights: Array[float] = [ALL_AROUND, ALL_AROUND, ALL_AROUND, ALL_AROUND]
	if across.length() < 0.001:
		return weights
	var n := across.normalized()
	var toward: Array[float] = [maxf(-n.x, 0.0), maxf(n.x, 0.0), maxf(n.y, 0.0), maxf(-n.y, 0.0)]
	for i in 4:
		weights[i] = lerpf(ALL_AROUND, toward[i], to_the_side)
	return weights
