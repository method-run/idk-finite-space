class_name Aura
extends ColorRect
## Shows where sounds come from: blobs of light that intrude from outside the edges of a player's screen.
## Each sound's blob sits on the edge where the line from the centre of the screen toward the sound leaves it.
## Each kind of sound has its own colour (see Sounds.COLOURS). A blob is as big and bright as its sound is loud,
## and the colours of blobs that overlap add together. A blob fades when its sound stops.
##
## Each blob has a key, as "laser" and a ship, so that the sounds of one source share one blob: the bolts of a
## ship that fires make one blob that stays lit, not ten.

## How fast a blob fades, each second. A sound that goes on, as an engine, adds to its blob every step,
## so it stays at its own strength.
const FADE := 5.0
## The radius of a blob, in pixels, for a quiet sound and for a loud one.
const SMALLEST := 22.0
const BIGGEST := 80.0
## How far outside the screen a blob's centre is, as a part of its radius. Only the rest of it shows.
const OUTSIDE := 0.3
## A blob weaker than this is gone.
const GONE := 0.01
## As many as the shader draws.
const MOST_BLOBS := 16

## The blobs, by key. Each one has: "direction", where its sound is seen from the camera; "colour"; and
## "strength", from 0 up.
var _blobs := {}
var _material := ShaderMaterial.new()


func _init() -> void:
	color = Color.WHITE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_material.shader = preload("res://shaders/aura.gdshader")
	material = _material


## Adds to the blob of a short sound, as a shot or an explosion. direction is where the sound is, seen from
## the player's camera: x to the right, y up, and z behind. strength is from 0 to 1.
func flash(key: String, colour: Color, direction: Vector3, strength: float) -> void:
	var blob: Dictionary = _blobs.get(key, {"strength": 0.0})
	blob["direction"] = direction
	blob["colour"] = colour
	blob["strength"] = blob["strength"] + strength
	_blobs[key] = blob


## Keeps a blob lit for a sound that goes on, as an engine. Call it every step, with the step's length.
func hold(key: String, colour: Color, direction: Vector3, strength: float, delta: float) -> void:
	flash(key, colour, direction, strength * FADE * delta)


## How strong a blob is, or 0 when it is gone, for the tests.
func strength_of(key: String) -> float:
	return _blobs[key]["strength"] if _blobs.has(key) else 0.0


func _process(delta: float) -> void:
	var fade := exp(-FADE * delta)
	for key in _blobs.keys():
		_blobs[key]["strength"] *= fade
		if _blobs[key]["strength"] < GONE:
			_blobs.erase(key)
	var strongest := _blobs.values()
	strongest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["strength"] > b["strength"])
	var places := PackedVector4Array()
	var colours := PackedVector3Array()
	for blob: Dictionary in strongest.slice(0, MOST_BLOBS):
		var strength := clampf(blob["strength"], 0.0, 1.0)
		var radius := lerpf(SMALLEST, BIGGEST, strength)
		var at := edge_point(blob["direction"], size, radius * OUTSIDE)
		var colour: Color = blob["colour"]
		places.append(Vector4(at.x, at.y, radius, float(places.size()) * 1.7))
		colours.append(Vector3(colour.r, colour.g, colour.b) * strength)
	var count := places.size()
	places.resize(MOST_BLOBS)
	colours.resize(MOST_BLOBS)
	_material.set_shader_parameter("blob_places", places)
	_material.set_shader_parameter("blob_colours", colours)
	_material.set_shader_parameter("blob_count", count)
	_material.set_shader_parameter("size_px", size)


## Where on the edge of a screen of size screen_size a blob goes, in pixels, for a sound in direction:
## where the line from the centre toward the sound leaves the screen, and then outside by out pixels.
## A sound straight ahead or straight behind goes at the bottom middle.
static func edge_point(direction: Vector3, screen_size: Vector2, out := 0.0) -> Vector2:
	var across := Vector2(direction.x, -direction.y)  # on screen, y goes down
	if across.length() < 0.001 * maxf(direction.length(), 0.001):
		across = Vector2.DOWN
	var half := screen_size / 2.0
	var to_side := half.x / absf(across.x) if absf(across.x) > 0.0 else INF
	var to_top_or_bottom := half.y / absf(across.y) if absf(across.y) > 0.0 else INF
	var at := half + across * minf(to_side, to_top_or_bottom)
	if to_side < to_top_or_bottom:
		at.x += signf(across.x) * out
	else:
		at.y += signf(across.y) * out
	return at
