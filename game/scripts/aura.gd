class_name Aura
extends ColorRect
## Shows where sounds come from: blobs of light that intrude from outside the edges of a player's screen.
## Each sound's blob sits on the edge where the line from the centre of the screen toward the sound leaves it.
## Each kind of sound has its own colour (see Sounds.COLOURS). A blob is as big and bright as its sound is loud,
## and the colours of blobs that overlap add together. A blob fades when its sound stops.
##
## A sound that the player can see on screen makes no blob: its blob shows only as the sound reaches the edge
## of the screen and goes past it. A sound straight behind glows evenly all around the screen instead.
##
## Each blob has a key, as "laser" and a ship, so that the sounds of one source share one blob: the bolts of a
## ship that fires make one blob that stays lit, not ten.

## How fast a blob fades, each second. A sound that goes on, as an engine, adds to its blob every frame,
## so it stays at its own strength.
const FADE := 5.0
## How deep a blob is, as a radius in pixels, for a quiet sound and for a loud one. A blob is an oval along
## the edge: as wide as it is deep for a source far away, and up to WIDEST times as wide for a near one.
## So a quiet engine close by makes a long, shallow arc, and a loud explosion far away a round, deep blob.
const SMALLEST := 34.0
const BIGGEST := 80.0
const WIDEST := 4.0
## A source nearer than CLOSE metres makes the widest blob. From there, blobs get narrower, down to round
## at FAR metres. A source 30 m away, a little further than where players circle each other, makes a blob about
## two and a half times as wide as it is deep.
const CLOSE := 50.0 / 3.0
const FAR := 250.0
## How far outside the screen a blob's centre is, as a part of how deep it is. Only the rest of it shows.
const OUTSIDE := 0.3
## How bright a blob is: a weak blob is shallow, but still at least this bright, so that it shows.
## Only a blob that fades out, weaker than FADES_BELOW, gets dimmer, down to nothing.
const DIMMEST := 0.6
const FADES_BELOW := 0.12
## A blob weaker than this is gone.
const GONE := 0.01
## As many as the shader draws.
const MOST_BLOBS := 16
## A sound ahead starts to glow when it is this far toward the edge of the screen, from 0 at the centre to 1 at
## the edge, and glows fully when it is this far past the edge.
const SHOW_FROM := 0.9
const SHOW_FULLY_AT := 1.15
## A sound glows all around the screen when it is this much behind, from 0 to the side to 1 straight behind.
## It starts to spread at RING_FROM.
const RING_FROM := 0.7
const RING_FULLY_AT := 0.97

## The camera's field of view, up and down, in degrees. The player's view keeps it up to date.
var fov := 90.0

## The blobs, by key. Each one has: "direction", where its sound is seen from the camera; "colour"; and
## "strength", from 0 up.
var _blobs := {}
## The keys of the blobs drawn in the last frame.
var _drawn: Array[String] = []
var _material := ShaderMaterial.new()


func _init() -> void:
	color = Color.WHITE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_material.shader = preload("res://shaders/aura.gdshader")
	material = _material


## Adds to the blob of a short sound, as a shot or an explosion. direction is where the sound is, seen from
## the player's camera: x to the right, y up, and z behind. strength is from 0 to 1.
## fade is how fast the blob fades, each second: an explosion's lingers.
func flash(key: String, colour: Color, direction: Vector3, strength: float, fade := FADE) -> void:
	var blob: Dictionary = _blobs.get(key, {"strength": 0.0, "key": key})
	blob["direction"] = direction
	blob["colour"] = colour
	blob["strength"] = blob["strength"] + strength
	blob["fade"] = fade
	_blobs[key] = blob


## Keeps a blob lit for a sound that goes on, as an engine. Call it every frame, with the time since the last call.
func hold(key: String, colour: Color, direction: Vector3, strength: float, delta: float) -> void:
	flash(key, colour, direction, strength * FADE * delta)


## True when the blob with this key was drawn in the last frame, for the tests.
func is_drawn(key: String) -> bool:
	return key in _drawn


## How strong a blob is, or 0 when it is gone, for the tests.
func strength_of(key: String) -> float:
	return _blobs[key]["strength"] if _blobs.has(key) else 0.0


func _process(delta: float) -> void:
	for key in _blobs.keys():
		_blobs[key]["strength"] *= exp(-_blobs[key]["fade"] * delta)
		if _blobs[key]["strength"] < GONE:
			_blobs.erase(key)
	var strongest := _blobs.values()
	strongest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["strength"] > b["strength"])
	var places := PackedVector4Array()
	var colours := PackedVector3Array()
	var rings := PackedFloat32Array()
	var aspect := size.x / maxf(size.y, 1.0)
	_drawn.clear()
	for blob: Dictionary in strongest.slice(0, MOST_BLOBS):
		var shown := off_screen_share(blob["direction"], fov, aspect)
		if shown <= 0.0:
			continue
		_drawn.append(blob["key"])
		var strength := clampf(blob["strength"], 0.0, 1.0) * shown
		var oval := blob_size(blob["direction"].length(), strength)
		var at := edge_point(blob["direction"], size, oval.y * OUTSIDE)
		var colour: Color = blob["colour"]
		places.append(Vector4(at.x, at.y, oval.y, oval.x))
		colours.append(Vector3(colour.r, colour.g, colour.b) * brightness(strength))
		rings.append(ring_share(blob["direction"]))
	var count := places.size()
	places.resize(MOST_BLOBS)
	colours.resize(MOST_BLOBS)
	rings.resize(MOST_BLOBS)
	_material.set_shader_parameter("blob_rings", rings)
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


## How much a sound in direction glows, from 0 to 1, for a camera with this field of view (up and down, in degrees)
## and aspect (width over height). 0 while the sound is well inside the screen, 1 once it is past the edge,
## and 1 for a sound behind.
static func off_screen_share(direction: Vector3, view_fov: float, aspect: float) -> float:
	var ahead := -direction.z
	if ahead <= 0.0:
		return 1.0
	var half_height := tan(deg_to_rad(view_fov) / 2.0)
	var on_screen := Vector2(direction.x / (ahead * half_height * aspect), direction.y / (ahead * half_height))
	return smoothstep(SHOW_FROM, SHOW_FULLY_AT, maxf(absf(on_screen.x), absf(on_screen.y)))


## How much of a sound in direction glows all around the screen, from 0 to 1: 1 for a sound straight behind.
static func ring_share(direction: Vector3) -> float:
	var behind := direction.z / maxf(direction.length(), 0.001)
	return smoothstep(RING_FROM, RING_FULLY_AT, behind)


## The size of a blob for a source distance metres away, with strength from 0 to 1: x is how wide it is along the
## edge, and y how deep it reaches into the screen, both as radii in pixels.
static func blob_size(distance: float, strength: float) -> Vector2:
	var deep := lerpf(SMALLEST, BIGGEST, clampf(strength, 0.0, 1.0))
	var close := 1.0 - smoothstep(CLOSE, FAR, distance)
	return Vector2(deep * lerpf(1.0, WIDEST, close), deep)


## How bright a blob of this strength is, from 0 to 1. See DIMMEST.
static func brightness(strength: float) -> float:
	return clampf(strength / FADES_BELOW, 0.0, 1.0) * lerpf(DIMMEST, 1.0, clampf(strength, 0.0, 1.0))
