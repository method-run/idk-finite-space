class_name Body
extends Node3D
## Anything that a shot can hit: a ship or a target drone.
## A body is a ball for hits. Its shape on screen can be anything.

var radius := 1.5
var colour := Color.ORANGE
var respawn_delay := 2.0

## What take_picture() returns.
const DIED := 1
const CAME_BACK := 2

var health := 1.0
var alive := true
## A retired body is out of the game: it is not drawn, can not be hit, and does not come back.
## The world retires drones when more players join.
var retired := false
## Where the body starts, and where it comes back after it is destroyed.
var home := Vector3.ZERO
## How fast the body moved in the last step, in metres a second. The world works it out.
var motion := Vector3.ZERO
## 1.0 when a shot hits the body, then it fades to 0.0.
var hit_glow := 0.0

## Where the body comes back after it is destroyed. When it is not set, the body comes back at home.
var respawn_place: Callable
var _respawn_in := 0.0
## Online, on a joiner: the seconds until the body comes back, as the host's newest picture says, or -1 when it does
## not say. The body itself waits for a picture that says it is back. See take_picture().
var _picture_respawn_in := -1.0
## Online: true while the body's player has left the game. See leave().
var gone := false
var _material := Looks.solid(Color.WHITE)


func _ready() -> void:
	home = position
	_material.set_shader_parameter("albedo", colour)
	_build_shape(_material)
	_show_glow()


## Returns true when this damage destroys the body.
func take_damage(amount: float) -> bool:
	if not alive:
		return false
	hit_glow = 1.0
	health -= amount
	if health > 0.0:
		return false
	alive = false
	visible = false
	_respawn_in = respawn_delay
	return true


## Tells the shader how fast the body moves, for the blue and red shift.
func show_motion() -> void:
	_material.set_shader_parameter("velocity", motion)


## Changes the body's colour, also after it is in the world.
func set_colour(new_colour: Color) -> void:
	colour = new_colour
	_material.set_shader_parameter("albedo", colour)
	_show_glow()


## Takes the body out of the game, or puts it back.
func retire(out: bool) -> void:
	if out == retired:
		return
	retired = out
	if out:
		alive = false
		visible = false
	else:
		_respawn()


func step(delta: float) -> void:
	if retired:
		return
	hit_glow = move_toward(hit_glow, 0.0, delta * 4.0)
	_show_glow()
	if alive:
		_move(delta)
		return
	_respawn_in -= delta
	if _respawn_in <= 0.0:
		_respawn()


## Online, on a joiner: takes the body's health from the host's picture. comes_back_in is more than 0 while the body
## is destroyed in the host's game. A body that this destroys waits for a picture that says it is back, so only the
## host's game decides when it comes back. Returns DIED, CAME_BACK, or 0.
func take_picture(new_health: float, comes_back_in: float) -> int:
	_picture_respawn_in = comes_back_in if comes_back_in > 0.0 else -1.0
	if comes_back_in > 0.0:
		if not alive:
			return 0
		alive = false
		visible = false
		health = 0.0
		_respawn_in = INF
		return DIED
	if not alive:
		_respawn()
		health = new_health
		return CAME_BACK
	if new_health < health - 0.001:
		hit_glow = 1.0
	health = new_health
	return 0


## Keeps a destroyed body from coming back, as when a ship loses its last life.
func stay_destroyed() -> void:
	if not alive:
		_respawn_in = INF


## Lets a body that stays destroyed come back again, after the usual delay, as when the win rule changes.
func may_come_back() -> void:
	if not alive and not retired and _respawn_in == INF:
		_respawn_in = respawn_delay


## Online: the body's player left the game. It is gone, and does not come back until a new player takes its place.
## See come_back().
func leave() -> void:
	gone = true
	alive = false
	visible = false
	health = 0.0
	_respawn_in = INF


## Online: a new player takes the place of a body whose player left. It comes back at once.
func come_back() -> void:
	gone = false
	_respawn()


## Seconds until the body comes back, while it is destroyed.
func respawn_in() -> float:
	if alive:
		return 0.0
	return _picture_respawn_in if _picture_respawn_in >= 0.0 else _respawn_in


func _respawn() -> void:
	position = respawn_place.call() if respawn_place.is_valid() else home
	health = 1.0
	alive = true
	visible = true


func _show_glow() -> void:
	_material.set_shader_parameter("emission", colour.lerp(Color.WHITE, hit_glow))
	_material.set_shader_parameter("emission_energy", 0.2 + 2.0 * hit_glow)


func _build_shape(_shape_material: Material) -> void:
	pass


func _move(_delta: float) -> void:
	pass
