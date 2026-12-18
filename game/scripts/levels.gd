class_name Levels
extends RefCounted
## The levels. A level is the size of each looping axis.
## x and z are the short axes, across the noodle. y is the long axis, along the noodle.
## A size of 0 means the axis is open and does not loop.
## A level with a ball radius is a ball with a wall: nothing can leave it, and nothing outside it is drawn.
## A level with "rocks_between_walls" has two rocks of that radius, in metres, on the noodle's centre line, each
## halfway between the hue walls, on opposite sides of the ring.
## A level with "crash_damage" false lets ships hit structures without harm.
## A level with an "interior" is rooms and tunnels inside solid rock, from that scene. See Interior.

const ALL := [
	{"name": "Noodleverse", "size": Vector3(80.0, 1500.0, 80.0), "drones": 10, "rocks_between_walls": 10.0},
	{"name": "Mine", "size": Vector3.ZERO, "drones": 6, "interior": "res://levels/mine.tscn", "crash_damage": false},
	{"name": "Black hole", "size": Vector3.ZERO, "drones": 5, "black_hole": true, "ball_radius": 250.0, "orbiters": true},
	# Deprecated: only tests use it. It goes once no test does.
	{"name": "Asteroids", "size": Vector3(80.0, 1500.0, 80.0), "drones": 10, "asteroids": 60, "hue_walls": false},
]

static var current := 0


static func level() -> Dictionary:
	return ALL[current]


static func next() -> void:
	current = (current + 1) % ALL.size()


## True in a level with a black hole at its centre.
static func has_black_hole() -> bool:
	return level().get("black_hole", false)


## The radius of the level's ball, in metres, or 0 in a level that is not a ball.
static func ball_radius() -> float:
	return level().get("ball_radius", 0.0)


## The scene of the level's rooms and tunnels, or "" in a level that is not inside rock.
static func interior() -> String:
	return level().get("interior", "")


## True when a ship that hits a structure hard takes damage. Inside rock, ships touch walls all the time.
static func crash_damage() -> bool:
	return level().get("crash_damage", true)


static func is_noodle() -> bool:
	return level()["size"].y > 0.0
