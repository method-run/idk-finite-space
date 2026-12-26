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
## A level with "top_down" true is one flat plane, which every player sees from straight above, on one shared screen.
## Its x and z loop at the edges of the screen. It is local only: online play refuses it. See TopDown.
## A top-down level with "rocks" has a rock on its plane for each entry: [place, radius], in metres. See
## Asteroids.place_on_plane().
## A top-down level with "strip" true is one long, narrow strip, which the screen shows as diagonal bands, with portals.
## Its size along x is Strip.length(), which the game sets. See Strip.
## A top-down level with a ball radius is a disc with a wall, and does not loop. With "black_hole" true, it is the
## Black hole level on one plane. See GravityWell.
##
## A new level goes at the end of the list. Online, a joiner finds the host's level by its number in the list, so the
## levels before it must keep their numbers.

const ALL := [
	{"name": "Noodleverse", "size": Vector3(80.0, 1500.0, 80.0), "drones": 10, "rocks_between_walls": 10.0},
	{"name": "Mine", "size": Vector3.ZERO, "drones": 6, "interior": "res://levels/mine.tscn", "crash_damage": false},
	{"name": "Black hole", "size": Vector3.ZERO, "drones": 5, "black_hole": true, "ball_radius": 250.0, "orbiters": true},
	# The rocks are halfway between the players' starts: in the middle, on the middle of the side edges, on the middle
	# of the top and bottom edges, and on the corners. So every player has the same rocks around them, and each straight
	# way between two players who start in opposite corners goes through a rock.
	{"name": "Arena", "size": Vector3(160.0, 0.0, 90.0), "drones": 6, "top_down": true, "rocks": [
		[Vector3(0.0, 0.0, 0.0), 6.0], [Vector3(80.0, 0.0, 0.0), 4.5], [Vector3(0.0, 0.0, 45.0), 4.0],
		[Vector3(80.0, 0.0, 45.0), 5.0]]},
	# The rocks sit on the strip's side edge, so each shows at both sides and narrows the way to 39 m or more. Each is
	# behind a player's start, halfway to the portal behind it: about 30 m from the start, and 15 m clear of the portal.
	{"name": "Strip", "size": Vector3(276.9567, 0.0, 49.0), "drones": 6, "top_down": true, "strip": true, "rocks": [
		[Vector3(-121.169, 0.0, 24.5), 4.5], [Vector3(-51.930, 0.0, 24.5), 5.0], [Vector3(17.310, 0.0, 24.5), 4.0],
		[Vector3(86.549, 0.0, 24.5), 5.0]]},
	# The hole is the Black hole level's own, so the disc is big enough for its accretion disk, a way around it, and
	# room to fight. It has no rocks that orbit the hole.
	{"name": "Gravity well", "size": Vector3.ZERO, "drones": 5, "top_down": true, "black_hole": true, "ball_radius": 90.0},
	# A ring of tunnel that winds round a core as six petals. It is to take the Mine's place once it plays well.
	{"name": "Pretzel", "size": Vector3.ZERO, "drones": 6, "interior": "res://levels/pretzel.tscn", "crash_damage": false},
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


## True in a level that every player sees from straight above, on one flat plane. See TopDown.
static func is_top_down() -> bool:
	return level().get("top_down", false)


static func is_noodle() -> bool:
	return level()["size"].y > 0.0
