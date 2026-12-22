class_name Sounds
extends Node
## Plays the game's sound effects. One copy runs as an autoload, named Sound, so that a sound goes on playing
## when the scene changes, as when Begin starts the match. Call the static functions: Sounds.play() and the
## others find the autoload, and do nothing without it, as in the tests.
##
## A sound in a match belongs to the player nearest to it. It is quieter the further it is, and higher or lower
## with the blue and red shift: things coming closer sound higher, things going away lower.
## - With one player, sounds are 3D: each comes from where the player sees its source, through the bend.
## - With more players, sounds are not panned, as the players share the speakers.
## - Either way, the edges of the nearest player's screen that face the sound glow in the sound's colour
##   (see Aura). A player's own shots and engine do not glow.
##
## The jsfxr sounds have their settings in sounds/sfxr, to open in jsfxr and change. The join and engine
## sounds are made by tools/make_sounds.gd, in three versions each: change the number below to hear another.

const SOUNDS := {
	"laser": preload("res://sounds/laser.wav"),
	"ship_explosion": preload("res://sounds/ship_explosion.wav"),
	"drone_explosion": preload("res://sounds/drone_explosion.wav"),
	"begin": preload("res://sounds/begin.wav"),
	"click": preload("res://sounds/click.wav"),
	"join": preload("res://sounds/join_3.wav"),
	"engine": preload("res://sounds/engine_1.wav"),
	"afterburner": preload("res://sounds/afterburner.wav"),
	"tick": preload("res://sounds/tick.wav"),
	"ding": preload("res://sounds/ding.wav"),
}
## How loud each sound is, in decibels. Ships fire 10 bolts a second, so the laser is quiet.
const VOLUMES := {
	"laser": -14.0,
	"ship_explosion": -2.0,
	"drone_explosion": -5.0,
	"begin": -4.0,
	"click": -8.0,
	"join": -6.0,
	"engine": -4.0,
	"afterburner": -6.0,
	"tick": -2.0,
	"ding": -3.0,
}
## The colour of each sound's glow in split screen: the more dangerous, the redder.
const COLOURS := {
	"laser": Color(1.0, 0.1, 0.08),
	"ship_explosion": Color(1.0, 0.5, 0.08),
	"drone_explosion": Color(1.0, 0.5, 0.08),
	"engine": Color(0.6, 0.2, 1.0),
	"tick": Color(1.0, 0.85, 0.15),
	"ding": Color(1.0, 0.35, 0.05),
}
## How strong each sound's glow is, from 0 to 1, for a sound close by: how deep its blob reaches into the screen.
## The louder the sound, the deeper. An engine is quiet, so its blob stays shallow even close by, but a near
## source makes a wide blob all the same (see Aura). Ships fire 10 bolts a second, so each bolt adds a little,
## and a ship that fires on makes a blob of about 0.6.
const AURA_STRENGTHS := {
	"laser": 0.25,
	"ship_explosion": 1.0,
	"drone_explosion": 0.8,
	"engine": 0.3,
	"tick": 0.15,
	"ding": 1.0,
}
## How fast each sound's blob fades, each second. An explosion's lingers for about a second, so that it shows.
## A drone's ticks pulse: each one fades fast, but fast ticks run together into a steady glow.
## A ding lingers until the drone bursts, half a second later.
## Others fade as fast as the aura's own FADE.
const AURA_FADES := {
	"ship_explosion": 1.8,
	"drone_explosion": 2.2,
	"tick": 8.0,
	"ding": 1.5,
}
## How far the pitch changes at the full blue or red shift, in octaves.
const DOPPLER_OCTAVES := 0.5
## A sound nearer than this to its player plays at full volume. It fades out to the draw distance.
const NEAR := 20.0
## How many sounds can play at once, in split screen.
const MOST_AT_ONCE := 48
## How loud an engine is while its ship only turns, pitches, or rolls, as a part of full thrust.
const TURN_EFFORT := 0.4
## How much louder an engine is while its afterburner burns, in decibels.
const AFTERBURNER_LOUDER := 4.0
## How fast an engine fades in and out when thrust starts and stops, in full volumes a second.
## With no thrust, the engine is silent.
const ENGINE_FADE := 5.0
## A player's own engine is a little quieter, as it is always there.
const OWN_ENGINE := 0.7
## The pitch of an engine at rest, and how much higher it is at full speed. The hum is at 55 Hz, too low for
## laptop and Steam Deck speakers, so it plays higher: about 70 Hz at rest, 105 Hz at full speed.
const ENGINE_PITCH := 1.3
const ENGINE_PITCH_AT_SPEED := 0.6

var _player := AudioStreamPlayer.new()
var _playback: AudioStreamPlaybackPolyphonic
## The engine sound of each ship, by ship.
var _engines := {}
## How loud each ship's engine is now, from 0 to 1, by ship. It follows the thrust, with a short fade.
var _engine_levels := {}
## True while the engines play in 3D, for one player.
var _engines_in_3d := false
var _engine_stream: AudioStreamWAV
## The names of the last sounds played, newest last, for the tests.
var played: Array[String] = []
## The mixer channel that every engine plays on, so that the engines can be measured and mixed together.
const ENGINE_BUS := &"Engines"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, ENGINE_BUS)
	AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")
	var stream := AudioStreamPolyphonic.new()
	stream.polyphony = MOST_AT_ONCE
	_player.stream = stream
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback()
	_engine_stream = (SOUNDS["engine"] as AudioStreamWAV).duplicate()
	_engine_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_engine_stream.loop_begin = 0
	_engine_stream.loop_end = roundi(_engine_stream.get_length() * _engine_stream.mix_rate)


## The autoload, or null when it is not there.
static func _board() -> Sounds:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null("Sound") as Sounds


## Plays a sound as it is, not from a place: for the menus and the start screen.
static func play(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	var board := _board()
	if board != null and board._playback != null:
		board._note(sound)
		board._playback.play_stream(SOUNDS[sound], 0.0, VOLUMES[sound] + volume_db, pitch)


## Plays a sound at a place in the level, made by source, which moves at velocity.
## views are the players' views, by player number.
static func play_at(sound: String, point: Vector3, velocity: Vector3, views: Array, source: Body = null) -> void:
	var board := _board()
	if board == null or views.is_empty():
		return
	var heard := hearing(point, velocity, _ships_of(views))
	if heard.is_empty():
		return
	var view: PlayerView = views[heard["screen"]]
	if views.size() == 1:
		board._play_3d(sound, heard_at(view, point), heard)
	else:
		play(sound, heard["volume_db"], heard["pitch"])
	if sound in COLOURS:
		var key := "%s %d" % [sound, source.get_instance_id() if source != null else randi()]
		_show_aura(key, sound, point, velocity, views, source, AURA_STRENGTHS[sound], 0.0)


## Shows a sound's blob on the screen of every player who hears it, other than the player who made it,
## as strong as the sound is loud for each of them. delta is the step's length for a sound that goes on, as an
## engine, or 0 for a short one.
static func _show_aura(key: String, sound: String, point: Vector3, velocity: Vector3, views: Array, source: Body, strength: float, delta: float) -> void:
	for view: PlayerView in views:
		if view.ship == source:
			continue
		var heard := hearing(point, velocity, [view.ship])
		if heard.is_empty():
			continue
		var direction := direction_on_screen(view, point)
		if delta > 0.0:
			view.hud.aura.hold(key, COLOURS[sound], direction, heard["loudness"] * strength, delta)
		else:
			view.hud.aura.flash(key, COLOURS[sound], direction, heard["loudness"] * strength, AURA_FADES.get(sound, Aura.FADE))


## Keeps each ship's engine humming: louder with thrust, higher with speed, and with the blue and red shift.
## Call it once a frame, with the game time since the last call as delta. The world calls it after the game's steps.
static func update_engines(ships: Array, views: Array, delta: float) -> void:
	var board := _board()
	if board != null:
		board._update_engines(ships, views, delta)


## Stops every engine, as when the match ends.
static func stop_engines() -> void:
	var board := _board()
	if board != null:
		board._stop_engines()


## Who hears a sound at point, and how: the screen of the nearest listener, how loud it is from 0 to 1,
## the volume change in decibels, and the pitch. Empty when the sound is too far from every listener to hear.
static func hearing(point: Vector3, velocity: Vector3, listeners: Array) -> Dictionary:
	var nearest := -1
	var nearest_distance := INF
	for i in listeners.size():
		var distance := Space.offset(listeners[i].position, point).length()
		if distance < nearest_distance:
			nearest = i
			nearest_distance = distance
	if nearest < 0 or nearest_distance >= Space.DRAW_TO:
		return {}
	var listener: Ship = listeners[nearest]
	var loudness := 1.0 - smoothstep(NEAR, Space.DRAW_TO, nearest_distance)
	var shift := Space.shift(point, velocity, listener.position, listener.velocity)
	return {
		"screen": nearest,
		"loudness": loudness,
		"volume_db": linear_to_db(loudness),
		"pitch": pow(2.0, -shift * DOPPLER_OCTAVES),
	}


## Where point is, seen from the view's camera, through the bend: x to the right, y up, and z behind.
static func direction_on_screen(view: PlayerView, point: Vector3) -> Vector3:
	var camera := view.camera()
	var seen_at := Space.bend(point, view.ship.position, view.curve)
	var direction := camera.global_basis.inverse() * (seen_at - camera.global_position)
	if view.ship.mirrored:
		direction.x = -direction.x
	return direction


## Where a sound at point plays, for the one player's 3D sound: through the bend, and in a mirrored view, mirrored
## left to right around the camera, so that the stereo flips with the picture.
static func heard_at(view: PlayerView, point: Vector3) -> Vector3:
	var at := Space.bend(point, view.ship.position, view.curve)
	if view.ship.mirrored:
		var camera := view.camera()
		var right := camera.global_basis.x.normalized()
		at -= right * 2.0 * (at - camera.global_position).dot(right)
	return at


static func _ships_of(views: Array) -> Array:
	return views.map(func(view: PlayerView) -> Ship: return view.ship)


func _note(sound: String) -> void:
	played.append(sound)
	if played.size() > 32:
		played.pop_front()


func _play_3d(sound: String, at: Vector3, heard: Dictionary) -> void:
	_note(sound)
	var player := _player_3d(SOUNDS[sound])
	player.volume_db = VOLUMES[sound] + heard["volume_db"]
	player.pitch_scale = heard["pitch"]
	player.finished.connect(player.queue_free)
	add_child(player)
	player.global_position = at
	player.play()


## A 3D sound player that leaves the volume and the pitch to the game: the game works out distance and the
## shift itself, in its looping space.
func _player_3d(stream: AudioStream) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	player.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	return player


func _update_engines(ships: Array, views: Array, delta: float) -> void:
	var in_3d := views.size() == 1
	if in_3d != _engines_in_3d:
		_stop_engines()
		_engines_in_3d = in_3d
	for ship in _engines.keys():  # not typed: a ship in the list may be freed
		if not is_instance_valid(ship) or not ship in ships:
			_engines[ship].queue_free()
			_engines.erase(ship)
			_engine_levels.erase(ship)
	var listeners := _ships_of(views)
	for ship: Ship in ships:
		if not _engines.has(ship):
			_engines[ship] = _start_engine(in_3d)
		var engine: Node = _engines[ship]
		var level: float = move_toward(_engine_levels.get(ship, 0.0), engine_effort(ship), ENGINE_FADE * delta)
		_engine_levels[ship] = level
		var heard := hearing(ship.position, ship.velocity, listeners)
		if level < 0.001 or heard.is_empty():
			engine.volume_db = -80.0
			continue
		var key := "engine %d" % ship.get_instance_id()
		_show_aura(key, "engine", ship.position, ship.velocity, views, ship, level * AURA_STRENGTHS["engine"], delta)
		var loudness := level * (OWN_ENGINE if ship in listeners else 1.0)
		engine.volume_db = VOLUMES["engine"] + heard["volume_db"] + linear_to_db(loudness) + AFTERBURNER_LOUDER * ship.flame
		var speed := minf(ship.velocity.length() / maxf(ship.max_speed, 0.001), ship.boost_speed)
		engine.pitch_scale = maxf((ENGINE_PITCH + ENGINE_PITCH_AT_SPEED * speed) * heard["pitch"], 0.1)
		var view: PlayerView = views[heard["screen"]]
		if in_3d:
			engine.global_position = heard_at(view, ship.position)


func _start_engine(in_3d: bool) -> Node:
	var engine: Node
	if in_3d:
		engine = _player_3d(_engine_stream)
	else:
		engine = AudioStreamPlayer.new()
		engine.stream = _engine_stream
	engine.volume_db = -80.0
	engine.bus = ENGINE_BUS
	add_child(engine)
	engine.play()
	return engine


func _stop_engines() -> void:
	for engine: Node in _engines.values():
		engine.queue_free()
	_engines.clear()
	_engine_levels.clear()


## How hard a ship's engine works, from 0 to 1: as hard as its thrust, and softer for turning, pitching, and
## rolling. Full while the afterburner burns. 0 for a ship that is destroyed.
static func engine_effort(ship: Ship) -> float:
	if not ship.alive:
		return 0.0
	if ship.boosting:
		return 1.0
	if ship.spooling:
		return 0.8  # the engine rumbles as the afterburner spools up
	var thrust := clampf(ship.command.thrust.length(), 0.0, 1.0)
	var turning := clampf(ship.command.turn.length(), 0.0, 1.0) * TURN_EFFORT
	return maxf(thrust, turning)
