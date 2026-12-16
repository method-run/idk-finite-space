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

## Every camera that sees the hole uses this.
var compositor := Compositor.new()
var _effect := BlackHoleEffect.new()


func _init() -> void:
	_effect.radius = RADIUS
	_effect.disk_inner = DISK_INNER
	_effect.disk_outer = DISK_OUTER
	_effect.reach = REACH
	compositor.compositor_effects = [_effect]


func _ready() -> void:
	_effect.hole = global_position
