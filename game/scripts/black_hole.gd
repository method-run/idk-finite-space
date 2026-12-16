class_name BlackHole
extends Node3D
## The black hole at the centre of the sphere level. Each player's camera draws it with BlackHoleEffect.
## See docs/milestones/8-black-holes-and-portals.md.

## The radius of the black sphere, in metres.
const RADIUS := 6.0
## The accretion disk's inside and outside edges, in radii of the black sphere.
const DISK_INNER := 2.6
const DISK_OUTER := 7.0
## Light bends only within this many radii of the centre.
const REACH := 9.0
## A ship's shield fits in a ball this many times its size. The afterburner's flame reaches past it, but it is small.
const GLOW_BALL := 2.2
## How hard the hole pulls: the pull in m/s² at 1 m from the centre. At the black sphere it is 360 m/s², and at
## 12 m it is 90 m/s², as strong as the afterburner. See Space.pull().
const PULL := 12960.0

## Every camera that sees the hole uses this.
var compositor := Compositor.new()
## The ships whose glows stay sharp in front of the hole. The world gives its own list.
var ships: Array[Ship] = []
var _effect := BlackHoleEffect.new()


func _init() -> void:
	_effect.radius = RADIUS
	_effect.disk_inner = DISK_INNER
	_effect.disk_outer = DISK_OUTER
	_effect.reach = REACH
	compositor.compositor_effects = [BlackHoleSnapshot.new(_effect), _effect]


func _ready() -> void:
	_effect.hole = global_position


func _process(_delta: float) -> void:
	var balls := PackedFloat32Array()
	for ship in ships:
		if is_instance_valid(ship) and ship.visible:
			var centre := ship.global_position
			balls.append_array([centre.x, centre.y, centre.z, GLOW_BALL * ship.size])
	_effect.balls = balls
