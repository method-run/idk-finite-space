class_name BlackHole
extends Node3D
## The black hole at the centre of the sphere level. Each player's camera draws it with BlackHoleEffect.
## See docs/black-hole.md.

## The radius of the black sphere, in metres.
const RADIUS := 6.0
## The accretion disk's inside and outside edges, in radii of the black sphere.
const DISK_INNER := 2.6
const DISK_OUTER := 7.0
## In the Gravity well, the top-down level, the disk ends nearer the hole: it is about 0.6 as wide as in 3D, so ships
## have more room to slingshot around it. See disk_outer().
const PLANAR_DISK_OUTER := 5.2
## Light bends only within this many radii of the centre.
const REACH := 9.0
## A ship's shield fits in a ball this many times its size. The afterburner's flame reaches past it, but it is small.
const GLOW_BALL := 2.2
## How hard the hole pulls: the pull in m/s² at 1 m from the centre. At the black sphere it is 540 m/s², and at
## 12 m it is 135 m/s², as strong as the afterburner. See Space.pull().
const PULL := 19440.0
## Ships start to stretch toward the hole this far from the centre, in metres. See stretch_at().
const STRETCH_FROM := 40.0
## Half the disk's thickness, in metres. A ship that touches this slab, between the disk's edges, burns.
const DISK_HALF_THICKNESS := 0.5
## Damage a second where the disk is hottest, at its inside edge. 1.0 destroys a ship.
const DISK_BURN := 1.0

## The ships whose glows stay sharp in front of the hole. The world gives its own list.
var ships: Array[Ship] = []
## One effect for each player's view, since each shows its own picture through the wormhole.
var _effects: Array[BlackHoleEffect] = []


## The effects that draw the hole for one player's view: a snapshot before the glows, then the hole.
func effects_for_view() -> Array[CompositorEffect]:
	var effect := BlackHoleEffect.new()
	effect.radius = RADIUS
	effect.disk_inner = DISK_INNER
	effect.disk_outer = DISK_OUTER
	effect.reach = REACH
	effect.hole = position
	_effects.append(effect)
	return [BlackHoleSnapshot.new(effect), effect]


## The accretion disk's outside edge, in radii of the black sphere: narrower in a top-down level.
static func disk_outer() -> float:
	return PLANAR_DISK_OUTER if Space.planar else DISK_OUTER


## How far a ship this far from the centre has fallen past the point of no return, from 0 to 1. At 0, the hole
## pulls as hard as the ship's thrust, so that only the afterburner can pull it out. At 1, it is at the black sphere.
static func past_no_return(distance: float, ship_acceleration: float) -> float:
	var no_return := sqrt(PULL / ship_acceleration)
	return clampf((no_return - distance) / (no_return - RADIUS), 0.0, 1.0)


## How far a ship this far from the centre has started to stretch, from 0 to 1. It starts STRETCH_FROM metres out,
## grows slowly at first, and is full at the black sphere. A ship that climbs back out unstretches the same way.
static func stretch_at(distance: float) -> float:
	var t := clampf((STRETCH_FROM - distance) / (STRETCH_FROM - RADIUS), 0.0, 1.0)
	return t * t


## How hot the disk is at a point, from 0 to 1. The point is from the centre of the hole. margin widens the slab,
## so that a ship's ball can touch it. The heat follows the disk's picture in BlackHoleEffect: it fades in over the
## inside edge, is brightest there, dims outward, and fades out over the outer half.
static func disk_heat(point: Vector3, margin := 0.0) -> float:
	if absf(point.y) > DISK_HALF_THICKNESS + margin:
		return 0.0
	var outer := disk_outer()
	var r := Vector2(point.x, point.z).length() / RADIUS
	if r < DISK_INNER or r > outer:
		return 0.0
	var edge := smoothstep(DISK_INNER, DISK_INNER + 0.35, r) \
		* (1.0 - smoothstep(outer - (outer - DISK_INNER) * 0.45, outer, r))
	var t := clampf(1.0 - (r - DISK_INNER) / (outer - DISK_INNER), 0.0, 1.0)
	return edge * (0.35 + 1.4 * t * t) / 1.75


func _process(_delta: float) -> void:
	var balls := PackedFloat32Array()
	for ship in ships:
		if is_instance_valid(ship) and ship.visible:
			var centre := ship.global_position
			balls.append_array([centre.x, centre.y, centre.z, GLOW_BALL * ship.size])
	for effect in _effects:
		effect.balls = balls
