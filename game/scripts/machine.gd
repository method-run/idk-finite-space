class_name Machine
extends RefCounted
## One machine in an online game: its own game, its connection to the other machines, and its player.
##
## The host's machine starts its game at once. A joiner's machine asks the host to join, and starts its game when the
## host welcomes it.
##
## Every machine steps its game by the host's clock, 60 times a second. So every machine shows the same step at the same
## moment: now. A joiner keeps a copy of the host's clock, and asks the host the time every ASK_TIME_MSEC. See HostClock.
## Each machine reads its own time from tick(). So a test gives every machine a clock that the test moves, and runs
## faster than real time.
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
## How often a joiner asks the host the time, in milliseconds.
const ASK_TIME_MSEC := 100.0
## An answer that comes back after longer than this, in milliseconds, is too old to trust.
const OLDEST_ANSWER_MSEC := 5000.0
## The version of the messages. A host ignores a joiner with another version.
const VERSION := 2

## The kind of each message, in its first byte. After it, each kind has its own fixed size:
## - HELLO: the version, then the joiner's time.
## - WELCOME: the level, the joiner's player number, and how many players there are, then the joiner's time from its
##   hello, and the host's time.
## - WHAT_TIME: the joiner's time.
## - TIME: the joiner's time from its question, then the host's time.
## Each time is in milliseconds, as a 64-bit float.
enum Kind { HELLO = 1, WELCOME = 2, WHAT_TIME = 3, TIME = 4 }
const HELLO_SIZE := 10
const WELCOME_SIZE := 20
const WHAT_TIME_SIZE := 9
const TIME_SIZE := 17

## This machine's game. Null on a joiner until the host welcomes it.
var game: Game
var connection: Connection
## The number of this machine's player in the game, from 0: the host's player is 0, and the game calls them player 1.
## -1 until the host welcomes a joiner.
var player_number := -1
## The ship of this machine's player. Null until the game starts.
var ship: Ship
## The time when the game started on this machine, in milliseconds, by this machine's own clock.
var started_msec := -1.0
## How many times this machine asked the host to join.
var asks := 0
## On a joiner: its copy of the host's clock.
var clock := HostClock.new()
## The step that this machine shows now. Its game has made every step up to this one.
var step_now := 0
## How many steps this machine's game has made. A joiner's game starts at the host's step, so it makes only the steps
## since it joined.
var steps_made := 0

var _parent: Node
var _pilot: Pilot
var _asked_msec := -INF
var _asked_time_msec := -INF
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


## Moves the machine on to the time now_msec, by its own clock. It reads its messages, and its game makes each step
## that is due by the host's clock. Call it each frame: the time questions and answers wait for it, so a machine that
## reads its messages only at each step makes its clock up to half a step wrong.
func tick(now_msec: float) -> void:
	_read_messages(now_msec)
	if not is_playing():
		if now_msec - _asked_msec >= ASK_AGAIN_MSEC:
			_ask_to_join(now_msec)
		return
	if not is_host() and now_msec - _asked_time_msec >= ASK_TIME_MSEC:
		_ask_time(now_msec)
	var due := floori(host_time(now_msec) / STEP_MSEC)
	while step_now < due:
		game.step(STEP_MSEC / 1000.0)
		step_now += 1
		steps_made += 1


## The host's time at this machine's time now_msec, in milliseconds. The host's clock starts at 0 when the host's
## game starts.
func host_time(now_msec: float) -> float:
	if is_host():
		return now_msec - started_msec
	return clock.host_time(now_msec)


## Takes this machine's game away. The machine can not play again.
func leave() -> void:
	if game != null:
		game.free()
		game = null
		ship = null


func _ask_to_join(now_msec: float) -> void:
	var hello := PackedByteArray([Kind.HELLO, VERSION])
	hello.resize(HELLO_SIZE)
	hello.encode_double(2, now_msec)
	connection.send(Connection.HOST, hello)
	_asked_msec = now_msec
	asks += 1


func _ask_time(now_msec: float) -> void:
	var question := PackedByteArray([Kind.WHAT_TIME])
	question.resize(WHAT_TIME_SIZE)
	question.encode_double(1, now_msec)
	connection.send(Connection.HOST, question)
	_asked_time_msec = now_msec


func _read_messages(now_msec: float) -> void:
	for message in connection.receive():
		var bytes := message.bytes
		if bytes.is_empty():
			continue
		match int(bytes[0]):
			Kind.HELLO:
				_on_hello(message.from, bytes, now_msec)
			Kind.WELCOME:
				_on_welcome(message.from, bytes, now_msec)
			Kind.WHAT_TIME:
				_on_what_time(message.from, bytes, now_msec)
			Kind.TIME:
				_on_time(message.from, bytes, now_msec)


## On the host: a joiner asks to join. The host adds a player for it, and welcomes it. A joiner that asks again, after a
## lost welcome, gets the same welcome. When the game is full, the host does not answer.
func _on_hello(from: int, bytes: PackedByteArray, now_msec: float) -> void:
	if not is_host() or bytes.size() != HELLO_SIZE or bytes[1] != VERSION or from == Connection.HOST:
		return
	var asked_at := bytes.decode_double(2)
	if not is_finite(asked_at):
		return
	if not _player_of_machine.has(from):
		if game.players.size() >= Screens.MOST_PLAYERS:
			return
		_player_of_machine[from] = game.players.size()
		game.add_player(_seat(game.players.size()), Pilot.new())
	var welcome := PackedByteArray([Kind.WELCOME, Levels.current, _player_of_machine[from], game.players.size()])
	welcome.resize(WELCOME_SIZE)
	welcome.encode_double(4, asked_at)
	welcome.encode_double(12, host_time(now_msec))
	connection.send(from, welcome)


## On the host: a joiner asks the time. The host answers only a machine that has joined.
func _on_what_time(from: int, bytes: PackedByteArray, now_msec: float) -> void:
	if not is_host() or bytes.size() != WHAT_TIME_SIZE or not _player_of_machine.has(from):
		return
	var asked_at := bytes.decode_double(1)
	if not is_finite(asked_at):
		return
	var answer := PackedByteArray([Kind.TIME])
	answer.resize(TIME_SIZE)
	answer.encode_double(1, asked_at)
	answer.encode_double(9, host_time(now_msec))
	connection.send(from, answer)


## On a joiner: the host answers with the time. The joiner's copy of the host's clock follows it.
func _on_time(from: int, bytes: PackedByteArray, now_msec: float) -> void:
	if not is_playing() or is_host() or from != Connection.HOST or bytes.size() != TIME_SIZE:
		return
	var asked_at := bytes.decode_double(1)
	var host_now := bytes.decode_double(9)
	if _is_answer(asked_at, host_now, now_msec):
		clock.add_answer(asked_at, host_now, now_msec)


## True when an answer from the host makes sense: this machine asked at a time that has passed, not too long ago, and
## the host's time is a number.
static func _is_answer(asked_at: float, host_now: float, now_msec: float) -> bool:
	return is_finite(asked_at) and is_finite(host_now) and host_now >= 0.0 and asked_at <= now_msec \
			and now_msec - asked_at <= OLDEST_ANSWER_MSEC


## On a joiner: the host welcomes it, with the level, its player number, how many players there are, and the time.
## The joiner sets its clock, and starts its game at the host's step. It ignores a welcome that does not come from the
## host, or that does not make sense.
func _on_welcome(from: int, bytes: PackedByteArray, now_msec: float) -> void:
	if is_playing() or is_host() or from != Connection.HOST or bytes.size() != WELCOME_SIZE:
		return
	var level := int(bytes[1])
	var number := int(bytes[2])
	var count := int(bytes[3])
	var asked_at := bytes.decode_double(4)
	var host_now := bytes.decode_double(12)
	if level >= Levels.ALL.size() or count > Screens.MOST_PLAYERS or number >= count:
		return
	if not _is_answer(asked_at, host_now, now_msec):
		return
	clock.add_answer(asked_at, host_now, now_msec)
	_start(level, count, number, now_msec)
	step_now = floori(clock.host_time(now_msec) / STEP_MSEC)
	game.start_at(step_now, STEP_MSEC / 1000.0)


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
	step_now = 0


## The seat of a player: its colour and handicap. Each player number has its own colour on every machine.
static func _seat(number: int) -> Seat:
	return Seat.new(-1, false, number % Palette.COLOURS.size())
