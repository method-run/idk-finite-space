class_name Machine
extends RefCounted
## One machine in an online game: its own game, its connection to the other machines, and its player.
##
## The host's machine starts its game at once. A joiner's machine asks the host to join, and starts its game when the
## host welcomes it. Each machine steps its own game 60 times a second, by the time that tick() gives it. So a test
## gives every machine a clock that the test moves, and runs faster than real time.
##
## Several machines can run in one Godot, for tests. Each has its own game, with its own ships and its own physics
## space for the structures. But the level, the size of space, and the hole's pull are the same for the whole Godot,
## so the machines in one Godot must play the same level.
##
## Each player's ship is in every machine's game, in the same order. On this machine, only its own player's pilot
## flies its ship. The other ships have pilots that do nothing, until the machines send their commands.

## The time of one step of the game, in milliseconds.
const STEP_MSEC := 1000.0 / 60.0
## How long a joiner waits for the host's answer before it asks again, in milliseconds. A message can be lost.
const ASK_AGAIN_MSEC := 100.0
## The version of the messages. A host ignores a joiner with another version.
const VERSION := 1

## The kind of each message, in its first byte.
enum Kind { HELLO = 1, WELCOME = 2 }

## This machine's game. Null on a joiner until the host welcomes it.
var game: Game
var connection: Connection
## The number of this machine's player in the game, from 0: the host's player is 0, and the game calls them player 1.
## -1 until the host welcomes a joiner.
var player_number := -1
## The ship of this machine's player. Null until the game starts.
var ship: Ship
## The time when the game started on this machine, in milliseconds.
var started_msec := -1.0
## How many times this machine asked the host to join.
var asks := 0

var _parent: Node
var _pilot: Pilot
## The number of steps that this machine's game has made since it started.
var _stepped := 0
var _asked_msec := -INF
## On the host: the player number of each machine that joined, by its machine number.
var _player_of_machine := {}


func _init(parent: Node, link: Connection, pilot: Pilot) -> void:
	_parent = parent
	connection = link
	_pilot = pilot


## Starts the host's machine and its game, in the level that Levels.current gives. Its player number is 0.
static func host(parent: Node, link: Connection, pilot: Pilot, now_msec: float) -> Machine:
	var machine := Machine.new(parent, link, pilot)
	machine._start(Levels.current, 1, 0, now_msec)
	return machine


## Starts a joiner's machine. It asks the host to join at its first tick().
static func join(parent: Node, link: Connection, pilot: Pilot) -> Machine:
	return Machine.new(parent, link, pilot)


func is_host() -> bool:
	return connection.machine() == Connection.HOST


## True once the game runs on this machine.
func is_playing() -> bool:
	return game != null


## Moves the machine on to the time now_msec. The game makes each step that is due, and reads its messages first.
## A joiner that waits for the host reads its messages at each tick, and asks again when the host is slow.
func tick(now_msec: float) -> void:
	if not is_playing():
		_read_messages(now_msec)
		if not is_playing() and now_msec - _asked_msec >= ASK_AGAIN_MSEC:
			_ask_to_join(now_msec)
		return
	while now_msec - started_msec >= (_stepped + 1) * STEP_MSEC:
		_read_messages(now_msec)
		game.step(STEP_MSEC / 1000.0)
		_stepped += 1


## Takes this machine's game away. The machine can not play again.
func leave() -> void:
	if game != null:
		game.free()
		game = null
		ship = null


func _ask_to_join(now_msec: float) -> void:
	connection.send(Connection.HOST, PackedByteArray([Kind.HELLO, VERSION]))
	_asked_msec = now_msec
	asks += 1


func _read_messages(now_msec: float) -> void:
	for message in connection.receive():
		var bytes := message.bytes
		if bytes.is_empty():
			continue
		match int(bytes[0]):
			Kind.HELLO:
				_on_hello(message.from, bytes)
			Kind.WELCOME:
				_on_welcome(message.from, bytes, now_msec)


## On the host: a joiner asks to join. The host adds a player for it, and welcomes it. A joiner that asks again, after a
## lost welcome, gets the same welcome. When the game is full, the host does not answer.
func _on_hello(from: int, bytes: PackedByteArray) -> void:
	if not is_host() or bytes.size() != 2 or bytes[1] != VERSION or from == Connection.HOST:
		return
	if not _player_of_machine.has(from):
		if game.players.size() >= Screens.MOST_PLAYERS:
			return
		_player_of_machine[from] = game.players.size()
		game.add_player(_seat(game.players.size()), Pilot.new())
	var welcome := PackedByteArray([Kind.WELCOME, Levels.current, _player_of_machine[from], game.players.size()])
	connection.send(from, welcome)


## On a joiner: the host welcomes it, with the level, its player number, and how many players there are. The joiner
## starts its game. It ignores a welcome that does not come from the host, or that does not make sense.
func _on_welcome(from: int, bytes: PackedByteArray, now_msec: float) -> void:
	if is_playing() or is_host() or from != Connection.HOST or bytes.size() != 4:
		return
	var level := int(bytes[1])
	var number := int(bytes[2])
	var count := int(bytes[3])
	if level >= Levels.ALL.size() or count > Screens.MOST_PLAYERS or number >= count:
		return
	_start(level, count, number, now_msec)


## Starts this machine's game in a level, with count players. This machine's player is player number.
func _start(level: int, count: int, number: int, now_msec: float) -> void:
	Levels.current = level
	game = Game.new()
	_parent.add_child(game)
	game.set_up_level()
	for each in count:
		var added := game.add_player(_seat(each), _pilot if each == number else Pilot.new())
		if each == number:
			ship = added
	player_number = number
	started_msec = now_msec
	_stepped = 0


## The seat of a player: its colour and handicap. Each player number has its own colour on every machine.
static func _seat(number: int) -> Seat:
	return Seat.new(-1, false, number % Palette.COLOURS.size())
