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
## Each player's ship is in every machine's game, in the same order.
##
## At each step of now, each machine reads its player's command, and sends it with the commands of the steps before it
## again: REPEATS commands in all. So a lost message loses no command. A joiner sends to the host, and the host passes
## the message on to the other joiners at once. Each machine keeps the commands that it gets, by player and step. See
## KnownCommands.
##
## Every ship in a machine's game flies with the commands that the machine knows of its player, step by step. When a
## command has not arrived yet, the ship uses its player's last command again. See ReplayPilot.
##
## The host's game is the true game. It runs a few steps behind now, so that it has each player's command before it
## needs it: half of the longest time there and back of any joiner, and HOST_EXTRA_STEPS more. After each step, the
## host sends a picture of that step to every joiner: every player's ship, its health, and when it comes back. A
## joiner's game still runs at now, and the joiner keeps the newest picture.
##
## Every machine draws every ship at now. It steps each ship forward from the newest picture, with the commands that it
## knows, and blends the corrections. The host's machine takes its picture from its own game. See NowShips.
##
## Every machine also flies every bolt at now. A bolt starts when the machine knows that its ship fired: at once for
## its own player, and when the fire command arrives for the others. It starts where the ship was at that step, and
## moves forward to now.
##
## Each machine decides whether its own player's bolts hit: it checks each bolt at now against the ships at now, as it
## draws them. When a bolt hits, the machine tells the host which bolt hit which ship, at which step. The host's game
## checks the hit when it reaches that step, and deals the damage when the bolt passes within HIT_MARGIN of the ship's
## true hit ball. The host's game never looks for a hit of a ship's bolt on a ship by itself. Every machine stops a
## bolt where it meets a ship at now.

## The time of one step of the game, in milliseconds.
const STEP_MSEC := 1000.0 / 60.0
## How long a joiner waits for the host's answer before it asks again, in milliseconds. A message can be lost.
const ASK_AGAIN_MSEC := 100.0
## How often a joiner asks the host the time, in milliseconds.
const ASK_TIME_MSEC := 100.0
## An answer that comes back after longer than this, in milliseconds, is too old to trust.
const OLDEST_ANSWER_MSEC := 5000.0
## How many commands of one player each message carries: the newest, and the ones before it again.
const REPEATS := 8
## A machine ignores commands of a step more than this many steps after its own now. The machines' clocks agree to a
## step, so only a broken message is so far ahead.
const AHEAD_STEPS := 30
## How many more steps the host's game runs behind now than half of the longest time there and back. They cover a
## late or lost message.
const HOST_EXTRA_STEPS := 2
## The most steps that the host's game runs behind now: half a second.
const MOST_BEHIND := 30
## When the host's game can run fewer steps behind now, it waits this many steps before each step less. So a single
## slow message does not make it go back and forth.
const LOWER_AFTER_STEPS := 60
## How many steps a ship's thrust and afterburner wait online, unless the host asks for another delay. See
## KnownCommands.acted().
const THRUST_DELAY := 2
## The longest thrust delay that a host can ask for, in steps.
const MOST_THRUST_DELAY := 3
## How far outside a ship's true hit ball a bolt may pass in the host's game, and still hit, in metres. The shooter's
## machine draws the ship at now from guesses, so it can be a little off.
const HIT_MARGIN := 1.0
## The version of the messages. A host ignores a joiner with another version.
const VERSION := 21

## The kind of each message, in its first byte. After it, each kind has its own fixed size:
## - HELLO: the version, the joiner's time, then how many players it brings, then the seat that each asks for, then
##   its build as UTF-8. See Build, and _seat_bytes() for a seat.
## - A seat is 3 bytes: the colour's index in Palette.COLOURS (255 in a hello: any free colour), the ship's kind as
##   its index in ShipKinds.ALL, and the handicap. The host gives each player a colour that no other player has.
## - MATCH: the win rule as its index in Setup.WIN_RULES, the count, 1 when the match is over, the winner's player
##   number (254 for a bot, 255 for nobody), how many players, then each player's kills (2 bytes) and lost lives.
## - WRONG_BUILD: the host's build as UTF-8. The host refuses a joiner of another build. Its kind and layout never
##   change, so that a joiner of any build can read it.
## - WELCOME: the level, how many players the joiner brings, 4 bytes for their numbers (255 for none), how many
##   players there are, and the thrust delay, then the joiner's time from its hello, and the host's time, then the
##   pause as in PAUSE, then each player's seat. A player's number is free again when their machine leaves, and the next machine takes it.
## - LEAVE: nothing more. A machine that quits says so, and the host drops it at once. A host that quits says so too.
## - DROPPED: why the host dropped this machine. See Ended.
## - SEAT: a joiner's player number and the seat they now ask for, as in a hello. A player changes their colour or
##   handicap in the menu. The host settles the seat, and its pictures carry it to every machine.
## - READY: nothing more. A joiner sends it again and again while the game stands still at the start of a level, once
##   its frames are steady. See wait_until_ready().
## - NEXT_LEVEL: the level, as its place in Levels.ALL. The host sends it to each joiner when it goes to the next level,
##   and again while a joiner still sends commands of the level before.
## - WHAT_TIME: the joiner's time, then the longest time there and back that it measured, and the network's time there
##   and back (see HostClock.network_trip_msec), as 32-bit floats.
## - TIME: the joiner's time from its question, the host's time, and the length of the host's frame in which the
##   question could wait, as a 32-bit float.
## - COMMANDS: a player number, the newest step number as 4 bytes, how many commands follow, and then the commands,
##   from the newest step back. Each command is ShipCommand.PACKED_SIZE bytes. This kind is the only one whose size
##   changes.
## - DRONES: the step, the first drone's number, how many drones follow, and how many drones the game has. Then each
##   drone's state. See Drone.pack_into().
## - MENUS: a player's number, then 1 when their menu is open. A joiner sends it for each of its players.
## - PAUSE: a mark that the host counts up at each change, as 2 bytes, the step to stop at as 4 bytes (-1 for none),
##   then as 8-byte floats: the time that the step count leaves out, and the host's time to go on (-1 for not yet),
##   then how many players have their menu open, and how many players play.
##   See _due().
## - RIBBONS: the step, and how many strands follow. Then each strand: the player who laid it, its serial as 2 bytes,
##   when it started and stopped (-1 while it is laid), how many blades it has and each blade's angle, its reach,
##   and how many points follow. Then each point: its number as 4 bytes, the point, the side, the up, when it was
##   laid, and its hue. See Ribbons.take_strand().
## - PICTURE: the step number as 4 bytes, how many ships follow, and then each player's ship in order: its state, its
##   health, the seconds until it comes back, its flags (1: it fired at this step, 2: its player left the game, 4: its
##   player's connection is slow), its player's kills and drones as 2 bytes each, its seat, and the machine of its
##   player (255 when it has none). See ShipState.pack_into().
## - HIT: the shooter's player number, the step at which it fired the bolt as 4 bytes, the player number of the ship
##   that the bolt hit, and the step of the hit as 4 bytes.
## Each time is in milliseconds, as a 64-bit float.
enum Kind { HELLO = 1, WELCOME = 2, WHAT_TIME = 3, TIME = 4, COMMANDS = 5, PICTURE = 6, HIT = 7, DRONES = 8, RIBBONS = 9,
		MENUS = 10, PAUSE = 11, LEAVE = 12, DROPPED = 13, MATCH = 14, NEXT_LEVEL = 15, SEAT = 16, READY = 17,
		WRONG_BUILD = 200 }
const HELLO_SIZE := 11
const WELCOME_SIZE := 49
const WHAT_TIME_SIZE := 17
const TIME_SIZE := 21
const HIT_SIZE := 11
const MENUS_SIZE := 3
const PAUSE_SIZE := 25
## How often a machine sends its menus, and the host the pause, when nothing changes, in milliseconds. A lost message
## is sent again by then.
const PAUSE_AGAIN_MSEC := 250.0
## The host drops a machine that sends nothing for this long, in milliseconds. A joiner stops when the host sends
## nothing for this long.
const QUIET_MSEC := 5000.0
## A machine whose network's time there and back is this long, or longer, is too slow, in milliseconds. The time does
## not count the frames that the messages waited for: see HostClock.network_trip_msec. The host refuses it in its
## first JOIN_CHECK_MSEC, and drops it when it stays too slow for SLOW_MSEC.
const SLOW_TRIP_MSEC := 250.0
## A player whose machine's network's time there and back is this long, or longer, sees that their connection is slow, in
## milliseconds.
const SLOW_MARK_MSEC := 150.0
const JOIN_CHECK_MSEC := 2000.0
## A frame this long, or longer, holds the messages that arrive during it until the next frame, in milliseconds. So a
## time there and back that the next frame reads says how long the frame was, not how slow the connection is. A
## machine has such frames as a match starts, while it builds the level and draws it for the first time.
const LONG_FRAME_MSEC := 100.0
const SLOW_MSEC := 10000.0
## Why this machine's online game ended. NONE while it plays.
enum Ended { NONE, LOST, TOO_SLOW, REFUSED, HOST_LEFT, LEFT, WRONG_BUILD }
## A flag of a ship in a picture: it fired at this step, or its player left the game.
const FIRED := 1
const LEFT := 2
const SLOW := 4
## The size of a COMMANDS message before its commands.
const COMMANDS_HEAD := 7
## The size of a PICTURE message before its ships, and the size of each ship in it.
const PICTURE_HEAD := 6
const PICTURE_SHIP_SIZE := ShipState.PACKED_SIZE + 13 + SEAT_SIZE + 1
## In a picture: a ship whose player has no machine, as one who left.
const NO_MACHINE := 255
## The size of a DRONES message before its drones: the kind, the step, the first drone's number, how many drones the
## message has, and how many drones the game has.
const DRONES_HEAD := 8
## The most drones in one DRONES message, so that a message fits in one packet on the internet.
const DRONES_PER_MESSAGE := 16
## The host sends every drone's state each DRONE_EVERY steps, and at once when a drone is hit, dings, dies, comes
## back, or retires. A drone moves the same way on every machine until a ship bumps it, so it needs few messages.
const DRONE_EVERY := 6
## The size of a RIBBONS message before its strands, and the size of each point in it.
const RIBBONS_HEAD := 6
const RIBBON_POINT_SIZE := 48
## The most strands in one RIBBONS message: one for each player, so that it fits in one packet.
const STRANDS_PER_MESSAGE := 4

## This machine's game. Null on a joiner until the host welcomes it.
var game: Game
var connection: Connection
## The number of this machine's first player in the game, from 0: the host's first player is 0, and the game calls them
## player 1. -1 until the host welcomes a joiner.
var player_number := -1
## The numbers of this machine's players, in order: player_number and the numbers that follow it. A machine with
## more than one player shows split screen. Empty until the host welcomes a joiner.
var players := PackedInt32Array()
## How many steps each ship's thrust and afterburner wait. The host decides, and tells each joiner in its welcome.
var thrust_delay := THRUST_DELAY
## The ship of this machine's first player. Null until the game starts.
var ship: Ship
## The ship of each of this machine's players, in the order of players.
var ships: Array[Ship] = []
## The time when the game started on this machine, in milliseconds, by this machine's own clock.
var started_msec := -1.0
## How many times this machine asked the host to join.
var asks := 0
## On a joiner: its copy of the host's clock.
var clock := HostClock.new()
## The step that this machine shows now. It has read its player's command of every step up to this one.
var step_now := 0
## How many steps of now this machine has made. A joiner starts at the host's step, so it makes only the steps since it
## joined.
var steps_made := 0
## How many steps this machine's game runs behind now. The host's game runs behind. A joiner's game runs at now.
var behind := 0
## The commands that this machine knows of each player's ship, by player number, its own player's too.
var commands: Array[KnownCommands] = []
## On a joiner: the step of the newest picture from the host, or -1 before the first.
var picture_step := -1
## On a joiner: each player's ship in the newest picture, by player number: its state, its health, and the seconds
## until it comes back.
var picture: Array[ShipState] = []
var picture_health := PackedFloat32Array()
var picture_respawn_in := PackedFloat32Array()
## On a joiner: whether each player in the newest picture has left the game.
var picture_left: Array[bool] = []
## On a joiner: whether each player in the newest picture has a slow connection.
var picture_slow: Array[bool] = []
## On a joiner: the machine of each player in the host's newest picture, or NO_MACHINE.
var picture_machine := PackedInt32Array()
## Every player's ship at now, as this machine draws it.
var now := NowShips.new()
## Every bolt at now, as this machine draws it. Each bolt knows the step at which its ship fired it.
var now_bolts := Bolts.new()
## How many steps each new bolt at now was behind now when it started, in all, and how many bolts.
var bolt_lateness := 0
var bolt_count := 0
## How many of this machine's own bolts a bolt of the same shot replaced. See _start_bolts().
var bolts_replaced := 0
## How many hits this machine's player's bolts made at now, and sent to the host.
var hits_claimed := 0
## On the host: how many hits its game checked and counted, and how many it refused.
var hits_counted := 0
var hits_refused := 0
## On the host: the host's game counts a hit, by the bolt that the shooter fired at the step fired.
signal hit_counted(shooter: int, fired: int, target: int)
## One of this machine's players, shooter, hits a player's ship, on this machine's screen. The host checks the hit
## later.
signal hit_claimed(shooter: int, target: int)
## On a joiner: the host goes to the next level. The world keeps the connection, loads the level, and joins again.
signal next_level_asked(level: int)
## On the host: the farthest that a bolt of a counted hit passed outside the ship, in metres. 0 when every counted
## bolt passed through the ship.
var widest_hit := 0.0

## Online pause. The game stops while half or more of the players, or the host's player 1, have their menu open, as
## on one machine. The host decides, and every machine stops at the same step. See _due().
## The step at which every machine stops, or -1 when the game does not pause.
var pause_step := -1
## The host's time at which every machine goes on from pause_step. INF until the host says.
var resume_at_msec := INF
## The host's time that the step count leaves out: the time of the pauses so far.
var _paused_msec := 0.0
## How many players have their menu open, and how many play, on every machine. The host counts them, and tells the
## joiners. See menus_open().
var _open_menus := 0
var _playing := 0
## The host counts this up at each change of the pause, so that a joiner ignores an older PAUSE message.
var _pause_mark := 0
var _pause_sent_msec := -INF
## Online, at the start of each level, the game stands still at step 0 until the frames of every machine are steady.
## See GettingReady. The host waits for its own world, and for each machine that it expects or that joined, or
## GETTING_READY_MSEC at most.
const GETTING_READY_MSEC := 10000.0
## On the host: true while the game waits for the machines to get ready.
var getting_ready := false
## True once this machine's world draws steadily. The world sets it.
var settled := false
var _ready_machines := {}
var _expected_machines: Array[int] = []
var _ready_until_msec := 0.0
var _ready_sent_msec := -INF
## The host's time at this machine's last tick.
var _host_now := 0.0
## Whether each of this machine's players has their menu open, in the order of players. The world sets it.
var _own_menus: Array[bool] = []
var _menus_sent_msec := -INF
## On the host: whether each player's menu is open, by player number.
var _menus := {}

## This machine's build. Every machine must run the host's build. See Build.
var build := Build.id()
## The seat that each player's ship has, by player number, on every machine. See _seat_bytes().
var _seats: Array[PackedByteArray] = []
## On a joiner that the host refused for its build: the host's build.
var host_build := ""
## Why this machine's online game ended: see Ended. A machine that ended stops: it reads and sends nothing more.
var ended := Ended.NONE
## On the host: when it last heard from each machine, by its own clock, and when it welcomed it, by machine number.
var _heard_msec := {}
## On a joiner: the seat that each of its players asked for in the menu, by their place on this machine, until the host
## takes it. See change_seat().
var _asked_seats := {}
var _seat_asks := {}
var _seat_asked_msec := {}
## On the host, after the next level: each joiner of the level before that has not joined again yet, with its players'
## kills and drones, so that they keep them. See next_level() and took_over().
var _moving := {}
## When the host last asked each moving joiner to go to the next level, in milliseconds.
var _moving_asked_msec := {}
## On the host: when it last answered each machine's hello, by machine number. A joiner asks until it starts, so its
## join check starts when it starts.
var _welcomed_msec := {}
## On the host: since when each machine has been too slow, by machine number.
var _slow_since_msec := {}
## On the host: the numbers of players who left, free for the next machine.
var _free_players := PackedInt32Array()
## On a joiner: when it last heard from the host, by its own clock.
var _heard_host_msec := -INF
## On a joiner: when it first skipped a slow welcome, by its own clock.
var _slow_welcome_msec := INF

var _parent: Node
## The pilot of each of this machine's players, in the order of players. Each reads its own player's controls.
var _pilots: Array[Pilot] = []
## The pilot of this machine's first player. A test sets it.
var _pilot: Pilot:
	get:
		return _pilots[0]
	set(value):
		_pilots[0] = value
var _asked_msec := -INF
var _asked_time_msec := -INF
## When this machine last read its messages, and true when the frame before this tick was short. See LONG_FRAME_MSEC.
var _read_msec := -INF
var _short_frame := false
## The length of the frame before this tick, in milliseconds. A message that this tick reads waited at most this long.
var _frame_msec := 0.0
## On the host: the player numbers of each machine that joined, by its machine number.
var _players_of_machine := {}
## On the host: the longest time there and back that each joiner measured, by its machine number. The host's game runs
## behind now for it.
var _trip_of_machine := {}
## On the host: the network's time there and back that each joiner measured, by its machine number. The slow checks use
## it.
var _network_trip_of_machine := {}
## The step of now when the host's game last changed how far behind now it runs.
var _behind_changed_at := 0
## A command to read each command of a message into, before the machine keeps them.
var _unpacked := ShipCommand.new()
## This machine's player's command of the step now.
var _own := ShipCommand.new()
## A state to pack each ship into, or to read each ship of a picture into.
var _state := ShipState.new()
## Each player's ship at the step that NowShips steps forward from.
var _from_states: Array[ShipState] = []
## The step that NowShips last stepped forward from, and true when a command has arrived since then.
var _now_from := -1
var _now_dirty := false
## This machine's time at its last tick, in milliseconds.
var _ticked_msec := -INF
## The step that the bolts at now are at.
var _bolts_step := -1
## The bolts at now that this machine has started, by player and step: the step, by a key from both.
var _started_bolts := {}
## On the host: the hits that wait for its game to reach their step. Each is the shooter, the step at which it fired,
## the ship that it hit, and the step of the hit.
var _claims: Array[PackedInt32Array] = []
## On a joiner: the hit messages that it sent at this step. It sends each again at the next step, so that one lost
## message does not lose a hit.
var _hits_to_send_again: Array[PackedByteArray] = []
## On the host: the hits that it heard, by shooter and the step that the bolt was fired, with the step of the host's
## game when it heard them. A bolt hits only once, so the host ignores a second message about it.
var _heard_hits := {}
## The places and the hit balls of the ships at now, to check bolts against.
var _places := PackedVector3Array()
var _radii := PackedFloat32Array()


## Flies a ship in a machine's game with the commands that the machine knows of its player, step by step, and the
## thrust delay. When a command has not arrived, it uses the newest command that it knows: a guess.
class ReplayPilot extends Pilot:
	## How many steps it guessed a part of, after the player's first command.
	var guesses := 0
	var _known: KnownCommands
	var _machine: Machine
	var _command := ShipCommand.new()

	func _init(known: KnownCommands, machine: Machine) -> void:
		_known = known
		_machine = machine

	func read(_ship: Ship) -> ShipCommand:
		if _known.acted(_machine.game.step_number, _machine.thrust_delay, _command):
			guesses += 1
		return _command


var _made := Callable()
## On the host: what each drone was like in the last DRONES message, to see when one changes. See _send_drones().
var _drone_marks := PackedFloat32Array()
## On a joiner: the host's step of each drone's newest state.
var _drone_steps := PackedInt32Array()


## pilot is a Pilot, or an Array of them: one for each of this machine's players.
func _init(parent: Node, link: Connection, pilot: Variant) -> void:
	_parent = parent
	connection = link
	if pilot is Pilot:
		_pilots.append(pilot)
	else:
		_pilots.assign(pilot)


## Starts the host's machine and its game, in the level that Levels.current gives. Its player number is 0.
## made, when given, gets the machine's game before the game sets up its level and adds its ships. So it can hear
## every ship that the game makes.
static func host(parent: Node, link: Connection, pilot: Variant, now_msec: float, delay := THRUST_DELAY,
		made := Callable()) -> Machine:
	var machine := Machine.new(parent, link, pilot)
	machine._made = made
	machine.thrust_delay = clampi(delay, 0, MOST_THRUST_DELAY)
	var numbers := PackedInt32Array()
	var seats: Array[PackedByteArray] = []
	for i in machine._pilots.size():
		numbers.append(i)
		seats.append(machine._settled_seat(machine._own_seat_bytes(i), i, seats))
	machine._start(Levels.current, seats, numbers, now_msec)
	machine.game.add_drones()
	machine.behind = HOST_EXTRA_STEPS
	return machine


## Starts a joiner's machine. It asks the host to join at its first tick(). made, when given, gets the machine's game
## when the host welcomes it, as for host().
static func join(parent: Node, link: Connection, pilot: Variant, made := Callable()) -> Machine:
	var machine := Machine.new(parent, link, pilot)
	machine._made = made
	return machine


## The pilot that reads the controls of this machine's first player.
func player_pilot() -> Pilot:
	return _pilots[0]


## The pilot that reads the controls of one of this machine's players, by ship. Null for another machine's player.
func pilot_of(of_ship: Ship) -> Pilot:
	var index := ships.find(of_ship)
	return _pilots[index] if index >= 0 else null


## Gives one of this machine's players a new pilot, as a test does.
func set_pilot(index: int, pilot: Pilot) -> void:
	_pilots[index] = pilot


func is_host() -> bool:
	return connection.machine() == Connection.HOST


## True once the game runs on this machine.
func is_playing() -> bool:
	return game != null


## Moves the machine on to the time now_msec, by its own clock. It reads its messages, reads and sends its player's
## command of each step of now that is due by the host's clock, and steps its game up to behind steps before now. Call
## it each frame: the time questions and answers wait for it, so a machine that reads its messages only at each step
## makes its clock up to half a step wrong.
func tick(now_msec: float) -> void:
	if ended != Ended.NONE:
		return
	_short_frame = now_msec - _read_msec < LONG_FRAME_MSEC
	_frame_msec = now_msec - _read_msec if _read_msec > -INF else 0.0
	_read_msec = now_msec
	_read_messages(now_msec)
	if ended != Ended.NONE:
		return
	if not is_playing():
		if now_msec - _asked_msec >= ASK_AGAIN_MSEC:
			_ask_to_join(now_msec)
		return
	if not is_host() and now_msec - _asked_time_msec >= ASK_TIME_MSEC:
		_ask_time(now_msec)
	if is_host():
		_check_machines(now_msec)
	elif now_msec - _heard_host_msec >= QUIET_MSEC:
		ended = Ended.LOST
		return
	_host_now = host_time(now_msec)
	_send_menus(now_msec)
	_send_seats(now_msec)
	_send_ready(now_msec)
	if is_host():
		_check_ready()
		_decide_pause()
		_send_pause(now_msec)
		_send_match(now_msec)
	var due := _due(_host_now)
	while step_now < due:
		step_now += 1
		steps_made += 1
		_read_pilot()
		_send_commands()
		_send_hits_again()
	if is_host():
		_set_behind()
	while game.step_number < step_now - behind:
		game.step(STEP_MSEC / 1000.0)
		if is_host():
			_check_claims()
			_send_picture()
			_send_drones()
			_send_ribbons()
	_update_now(now_msec)


## The step that is due at the host's time host_now. The steps count the host's time, less the time of the pauses so far.
## While the game pauses, the count stops at pause_step. To go on, the host picks a time a little ahead, and leaves out
## the time since pause_step, so that the count goes on from pause_step at that time on every machine.
func _due(host_now: float) -> int:
	var count := floori((host_now - _paused_msec) / STEP_MSEC)
	if pause_step >= 0:
		if host_now < resume_at_msec:
			return mini(count, pause_step)
		pause_step = -1
		resume_at_msec = INF
	return count


## How many players have their menu open, on every machine. A joiner's count is as new as the host's last PAUSE
## message.
func menus_open() -> int:
	return _open_menus


## How many players play, on every machine, without the players who left.
func players_playing() -> int:
	return _playing


## On the host: how many other machines play in its game.
func joiners_count() -> int:
	return _players_of_machine.size()


## True while the game stands still at the step of a pause. The world shows the pause then.
func is_paused() -> bool:
	return pause_step >= 0 and step_now >= pause_step and _host_now < resume_at_msec


## The world tells the machine whose menus are open: one for each of this machine's players, in order.
func set_menus(open: Array[bool]) -> void:
	if open == _own_menus:
		return
	_own_menus = open.duplicate()
	_menus_sent_msec = -INF
	if is_host():
		for index in mini(open.size(), players.size()):
			_menus[players[index]] = open[index]


## On a joiner: sends whether each of its players' menu is open, at a change, and again now and then.
func _send_menus(now_msec: float) -> void:
	if is_host() or now_msec - _menus_sent_msec < PAUSE_AGAIN_MSEC:
		return
	_menus_sent_msec = now_msec
	for index in mini(_own_menus.size(), players.size()):
		connection.send(Connection.HOST, PackedByteArray([Kind.MENUS, players[index], 1 if _own_menus[index] else 0]))


## On the host: a joiner says whether its player's menu is open. The host ignores it for another machine's player.
func _on_menus(from: int, bytes: PackedByteArray) -> void:
	if not is_host() or bytes.size() != MENUS_SIZE or bytes[2] > 1:
		return
	if not int(bytes[1]) in _players_of_machine.get(from, PackedInt32Array()):
		return
	_menus[int(bytes[1])] = bytes[2] == 1


## On the host, at the start of a level: the game stands still at step 0 until this machine and every machine in
## machines, and every machine that joins meanwhile, is ready, or GETTING_READY_MSEC passes.
func wait_until_ready(machines: Array[int], now_msec: float) -> void:
	getting_ready = true
	_expected_machines = machines.duplicate()
	# The joiners of the level before come to this level too.
	for machine: int in _moving:
		if not machine in _expected_machines:
			_expected_machines.append(machine)
	_ready_until_msec = host_time(now_msec) + GETTING_READY_MSEC
	pause_step = 0
	resume_at_msec = INF
	_pause_mark = (_pause_mark + 1) % 65536
	_pause_sent_msec = -INF


## True while the game stands still for the machines to get ready. A joiner knows it from the pause: a pause with no
## menu open, that has no time to go on yet, is the wait to get ready.
func is_getting_ready() -> bool:
	if is_host():
		return getting_ready
	return is_paused() and resume_at_msec == INF and _open_menus == 0


## On the host: the wait ends when every machine is ready, or at its time.
func _check_ready() -> void:
	if not getting_ready:
		return
	var waiting := not settled
	for machine in _expected_machines + _players_of_machine.keys():
		if not _ready_machines.has(machine):
			waiting = true
	if not waiting or _host_now >= _ready_until_msec:
		getting_ready = false


## On a joiner: says that it is ready, again and again while the game waits.
func _send_ready(now_msec: float) -> void:
	if is_host() or not settled or not is_getting_ready() or now_msec - _ready_sent_msec < PAUSE_AGAIN_MSEC:
		return
	_ready_sent_msec = now_msec
	connection.send(Connection.HOST, PackedByteArray([Kind.READY]))


func _on_ready(from: int) -> void:
	if is_host() and (_players_of_machine.has(from) or from in _expected_machines):
		_ready_machines[from] = true


## On the host: pauses or goes on, by the rule of one machine: half or more of the players, or the host's player 1,
## have their menu open. The pause starts at a step a little ahead, and the game goes on at a time a little ahead, so
## that every machine hears of it before it reaches it.
func _decide_pause() -> void:
	var open := 0
	var playing := 0
	# A player who left counts for nothing.
	for player in game.players.size():
		if game.players[player].gone:
			continue
		playing += 1
		if _menus.get(player, false):
			open += 1
	if open != _open_menus or playing != _playing:
		_open_menus = open
		_playing = playing
		_pause_sent_msec = -INF
	var wanted := getting_ready or World.should_pause(open, playing, _menus.get(0, false))
	var pausing := pause_step >= 0 and resume_at_msec == INF
	var ahead := behind + HOST_EXTRA_STEPS
	if wanted and not pausing:
		if pause_step < 0:
			pause_step = step_now + ahead
		resume_at_msec = INF
		_pause_mark = (_pause_mark + 1) % 65536
		_pause_sent_msec = -INF
	elif not wanted and pausing:
		resume_at_msec = _host_now + ahead * STEP_MSEC
		_paused_msec = resume_at_msec - pause_step * STEP_MSEC
		_pause_mark = (_pause_mark + 1) % 65536
		_pause_sent_msec = -INF


## On the host: sends the pause at a change, and again now and then.
func _send_pause(now_msec: float) -> void:
	if _players_of_machine.is_empty() or now_msec - _pause_sent_msec < PAUSE_AGAIN_MSEC:
		return
	_pause_sent_msec = now_msec
	var message := PackedByteArray([Kind.PAUSE])
	message.resize(PAUSE_SIZE)
	message.encode_u16(1, _pause_mark)
	message.encode_s32(3, pause_step)
	message.encode_double(7, _paused_msec)
	message.encode_double(15, resume_at_msec if resume_at_msec != INF else -1.0)
	message[23] = _open_menus
	message[24] = _playing
	for machine in _players_of_machine:
		connection.send(machine, message)


## On a joiner: the host says when the game pauses and goes on. The joiner ignores an older or broken message.
func _on_pause(from: int, bytes: PackedByteArray) -> void:
	if not is_playing() or is_host() or from != Connection.HOST or bytes.size() != PAUSE_SIZE:
		return
	var mark := int(bytes.decode_u16(1))
	var newer := (mark - _pause_mark + 65536) % 65536
	if newer == 0 or newer >= 32768:
		return
	var step := int(bytes.decode_s32(3))
	var paused_msec := bytes.decode_double(7)
	var resume_at := bytes.decode_double(15)
	if not is_finite(paused_msec) or not is_finite(resume_at) or step < -1 or bytes[24] > Screens.MOST_PLAYERS \
			or bytes[23] > bytes[24]:
		return
	_open_menus = bytes[23]
	_playing = bytes[24]
	_pause_mark = mark
	pause_step = step
	_paused_msec = paused_msec
	resume_at_msec = resume_at if resume_at >= 0.0 else INF


## The host's time at this machine's time now_msec, in milliseconds. The host's clock starts at 0 when the host's
## game starts.
func host_time(now_msec: float) -> float:
	if is_host():
		return now_msec - started_msec
	return clock.host_time(now_msec)


## Takes this machine's game away. The machine can not play again.
## On the host: every machine goes to level. The host sends the message to each joiner, and returns what the host's
## next machine needs: give it to took_over(). The world then keeps the connection and loads the level.
func next_level(level: int) -> Dictionary:
	var joiners := {}
	for machine: int in _players_of_machine:
		var scores: Array = []
		for number in _players_of_machine[machine]:
			var seat := game.seat_of(game.players[number])
			scores.append([seat.kills, seat.drones])
		joiners[machine] = scores
		var message := PackedByteArray([Kind.NEXT_LEVEL, level])
		connection.send(machine, message)
	return {"joiners": joiners, "level": level}


## On the host: this machine takes over from the host's machine of the level before. Each joiner of that level joins
## again, and keeps its scores.
func took_over(from_before: Dictionary) -> void:
	var joiners: Dictionary = from_before.get("joiners", {})
	for machine: int in joiners:
		_moving[machine] = joiners[machine]


## On the host: asks a joiner of the level before to go to this level, at most every PAUSE_AGAIN_MSEC.
func _ask_to_move(machine: int, now_msec: float) -> void:
	if now_msec - _moving_asked_msec.get(machine, -INF) < PAUSE_AGAIN_MSEC:
		return
	_moving_asked_msec[machine] = now_msec
	connection.send(machine, PackedByteArray([Kind.NEXT_LEVEL, Levels.current]))


## On a joiner: the host goes to the next level.
func _on_next_level(from: int, bytes: PackedByteArray) -> void:
	if is_host() or from != Connection.HOST or bytes.size() != 2 or not is_playing():
		return
	if int(bytes[1]) >= Levels.ALL.size():
		return
	next_level_asked.emit(int(bytes[1]))


func leave() -> void:
	# The others hear at once that this machine left, and do not wait for it to go quiet.
	if is_playing() and ended == Ended.NONE:
		connection.send(Connection.EVERYONE if is_host() else Connection.HOST, PackedByteArray([Kind.LEAVE]))
	if ended == Ended.NONE:
		ended = Ended.LEFT
	if game != null:
		game.free()
		game = null
		ship = null
		ships.clear()
	if now_bolts != null:
		now_bolts.free()
		now_bolts = null


func _ask_to_join(now_msec: float) -> void:
	var hello := PackedByteArray([Kind.HELLO, VERSION])
	hello.resize(HELLO_SIZE)
	hello.encode_double(2, now_msec)
	hello[10] = _pilots.size()
	for index in _pilots.size():
		hello.append_array(_own_seat_bytes(index))
	hello.append_array(build.to_utf8_buffer())
	connection.send(Connection.HOST, hello)
	_asked_msec = now_msec
	asks += 1


func _ask_time(now_msec: float) -> void:
	var question := PackedByteArray([Kind.WHAT_TIME])
	question.resize(WHAT_TIME_SIZE)
	question.encode_double(1, now_msec)
	question.encode_float(9, clock.longest_trip_msec)
	question.encode_float(13, clock.network_trip_msec)
	connection.send(Connection.HOST, question)
	_asked_time_msec = now_msec


func _read_messages(now_msec: float) -> void:
	for message in connection.receive():
		var bytes := message.bytes
		if bytes.is_empty():
			# The link to that machine closed.
			_on_leave(message.from)
			continue
		if is_host() and _players_of_machine.has(message.from):
			_heard_msec[message.from] = now_msec
		elif not is_host() and message.from == Connection.HOST:
			_heard_host_msec = now_msec
		match int(bytes[0]):
			Kind.HELLO:
				_on_hello(message.from, bytes, now_msec)
			Kind.WELCOME:
				_on_welcome(message.from, bytes, now_msec)
			Kind.WHAT_TIME:
				_on_what_time(message.from, bytes, now_msec)
			Kind.TIME:
				_on_time(message.from, bytes, now_msec)
			Kind.COMMANDS:
				_on_commands(message.from, bytes, now_msec)
			Kind.PICTURE:
				_on_picture(message.from, bytes)
			Kind.HIT:
				_on_hit(message.from, bytes)
			Kind.DRONES:
				_on_drones(message.from, bytes)
			Kind.RIBBONS:
				_on_ribbons(message.from, bytes)
			Kind.MENUS:
				_on_menus(message.from, bytes)
			Kind.PAUSE:
				_on_pause(message.from, bytes)
			Kind.LEAVE:
				_on_leave(message.from)
			Kind.MATCH:
				_on_match(message.from, bytes)
			Kind.NEXT_LEVEL:
				_on_next_level(message.from, bytes)
			Kind.WRONG_BUILD:
				_on_wrong_build(message.from, bytes)
			Kind.DROPPED:
				_on_dropped(message.from, bytes)
			Kind.SEAT:
				_on_seat(message.from, bytes)
			Kind.READY:
				_on_ready(message.from)


## Reads the command of the step now of each of this machine's players, and keeps it. Each pilot reads its player's
## ship in this machine's game. While it reads, every player's ship is where this machine draws it at now, so the
## pilot sees what the player sees: see _put_ships_at_now().
func _read_pilot() -> void:
	var kept := _put_ships_at_now()
	for index in players.size():
		_own.take(_pilots[index].read(ships[index]))
		_own.round_for_message()
		commands[players[index]].put(step_now, _own)
	_put_ships_back(kept)


## Puts every player's ship in this machine's game where the machine draws it at now, and its mirror as at now. Returns
## where each ship was, and its mirror, for _put_ships_back().
## The host's game runs behind now, and a joiner's game does not take the host's pictures, so its ships go astray. A
## lock that aimed from either swung its nose back and forth over the target, and never stopped on it. The controls
## also swap left and right by the mirror at now: the host's game may not have passed the wormhole yet.
func _put_ships_at_now() -> Array:
	var kept := []
	for player in mini(game.players.size(), now.states.size()):
		var ship := game.players[player]
		kept.append([ship.transform, ship.mirrored])
		ship.transform = now.drawn(player)
		ship.mirrored = now.states[player].mirrored
	return kept


func _put_ships_back(kept: Array) -> void:
	for player in kept.size():
		game.players[player].transform = kept[player][0]
		game.players[player].mirrored = kept[player][1]


## Sends the command of the step now of each of this machine's players, with the commands of the steps before it
## again: one message for each player. A joiner sends to the host. The host sends to every joiner.
func _send_commands() -> void:
	for player in players:
		var known := commands[player]
		var count := 0
		while count < REPEATS and known.at(step_now - count) != null:
			count += 1
		var message := PackedByteArray([Kind.COMMANDS, player])
		message.resize(COMMANDS_HEAD + count * ShipCommand.PACKED_SIZE)
		message.encode_u32(2, step_now)
		message[6] = count
		for i in count:
			known.at(step_now - i).pack_into(message, COMMANDS_HEAD + i * ShipCommand.PACKED_SIZE)
		if not is_host():
			# Every machine gets it at once when every machine links to every other. Otherwise the host passes it on.
			connection.send(Connection.EVERYONE if connection.links_every_machine() else Connection.HOST, message)
			continue
		for machine in _players_of_machine:
			connection.send(machine, message)


## A machine sends its player's commands. This machine keeps them. Unless every machine links to every other, the host
## also passes them on to every other joiner at once. A machine ignores a message that is broken, that does not come from that player's machine, or that has
## steps far after its own now. A joiner ignores a player who joined after it until the host's picture has their ship.
func _on_commands(from: int, bytes: PackedByteArray, now_msec := 0.0) -> void:
	if is_host() and _moving.has(from) and not _players_of_machine.has(from):
		# A joiner that still plays the level before. It lost the message, so the host sends it again.
		_ask_to_move(from, now_msec)
		return
	if not is_playing() or bytes.size() < COMMANDS_HEAD:
		return
	var player := int(bytes[1])
	var newest := int(bytes.decode_u32(2))
	var count := int(bytes[6])
	if count < 1 or count > REPEATS or bytes.size() != COMMANDS_HEAD + count * ShipCommand.PACKED_SIZE:
		return
	if player in players or player >= commands.size() or newest < count - 1 or newest > step_now + AHEAD_STEPS:
		return
	if is_host() and not player in _players_of_machine.get(from, PackedInt32Array()):
		return
	# A joiner takes a player's commands from the host, or straight from that player's machine when every machine
	# links to every other.
	if not is_host() and from != Connection.HOST \
			and not (connection.links_every_machine() and player < picture_machine.size() and picture_machine[player] == from):
		return
	for i in count:
		if not _unpacked.unpack_from(bytes, COMMANDS_HEAD + i * ShipCommand.PACKED_SIZE):
			return
	for i in count:
		_unpacked.unpack_from(bytes, COMMANDS_HEAD + i * ShipCommand.PACKED_SIZE)
		commands[player].put(newest - i, _unpacked)
	if newest - count < step_now:
		_now_dirty = true
	# The host passes a joiner's commands on to the other joiners, unless each joiner sent them to every machine.
	if is_host() and not connection.links_every_machine():
		for machine in _players_of_machine:
			if machine != from:
				connection.send(machine, bytes)


## On the host: sets how many steps its game runs behind now, from the longest time there and back of any joiner. It
## runs further behind at once, and less far behind one step at a time.
func _set_behind() -> void:
	var longest := 0.0
	for machine in _trip_of_machine:
		longest = maxf(longest, _trip_of_machine[machine])
	var wanted := mini(HOST_EXTRA_STEPS + ceili(longest / 2.0 / STEP_MSEC), MOST_BEHIND)
	if wanted > behind:
		behind = wanted
		_behind_changed_at = step_now
	elif wanted < behind and step_now - _behind_changed_at >= LOWER_AFTER_STEPS:
		behind -= 1
		_behind_changed_at = step_now


## On the host: sends a picture of the step that its game just made to every joiner.
func _send_picture() -> void:
	var count := game.players.size()
	var message := PackedByteArray([Kind.PICTURE])
	message.resize(PICTURE_HEAD + count * PICTURE_SHIP_SIZE)
	message.encode_u32(1, game.step_number)
	message[5] = count
	# The ships that fired at this step. A joiner may get a shooter's command after this picture, through the host,
	# and so not see the shot when it steps that ship. The picture has it.
	var fired := {}
	for bolt in game.bolts.bolts:
		if bolt.fired_at == game.step_number and not bolt.sparks and not bolt.shard:
			fired[bolt.shooter] = true
	for i in count:
		var at := PICTURE_HEAD + i * PICTURE_SHIP_SIZE
		var each := game.players[i]
		_state.take(each)
		_state.pack_into(message, at)
		message.encode_float(at + ShipState.PACKED_SIZE, each.health)
		# A ship that never comes back, as with no lives left, says so with a number that a message carries.
		message.encode_float(at + ShipState.PACKED_SIZE + 4, minf(each.respawn_in(), NEVER_BACK))
		message[at + ShipState.PACKED_SIZE + 8] = (FIRED if fired.has(each) else 0) | (LEFT if each.gone else 0) \
				| (SLOW if is_slow(i) else 0)
		if each.gone:
			# A ship whose player left never comes back by itself: it waits for a new player.
			message.encode_float(at + ShipState.PACKED_SIZE + 4, 0.0)
		# The host's game counts the kills, so every machine shows the host's count.
		var seat := game.seat_of(each)
		message.encode_s16(at + ShipState.PACKED_SIZE + 9, clampi(seat.kills, -32768, 32767))
		message.encode_u16(at + ShipState.PACKED_SIZE + 11, clampi(seat.drones, 0, 65535))
		for k in SEAT_SIZE:
			message[at + ShipState.PACKED_SIZE + 13 + k] = _seats[i][k]
		message[at + PICTURE_SHIP_SIZE - 1] = NO_MACHINE if each.gone else _machine_of_player(i)
	for machine in _players_of_machine:
		connection.send(machine, message)


## On the host: the machine of player number.
func _machine_of_player(number: int) -> int:
	if number in players:
		return Connection.HOST
	for machine: int in _players_of_machine:
		if number in _players_of_machine[machine]:
			return machine
	return NO_MACHINE


## On the host: sends every drone's state, each DRONE_EVERY steps, or at once when a drone changed in a way that it
## does not when it only moves.
func _send_drones() -> void:
	var drones := game.drones()
	if drones.is_empty() or _players_of_machine.is_empty():
		return
	var marks := PackedFloat32Array()
	for drone in drones:
		marks.append_array([drone.health, 1.0 if drone.alive else 0.0, 1.0 if drone.retired else 0.0,
				1.0 if drone.is_lit() else 0.0])
	if game.step_number % DRONE_EVERY != 0 and marks == _drone_marks:
		return
	_drone_marks = marks
	for first in range(0, drones.size(), DRONES_PER_MESSAGE):
		var count := mini(DRONES_PER_MESSAGE, drones.size() - first)
		var message := PackedByteArray([Kind.DRONES])
		message.resize(DRONES_HEAD + count * Drone.PACKED_SIZE)
		message.encode_u32(1, game.step_number)
		message[5] = first
		message[6] = count
		message[7] = drones.size()
		for i in count:
			drones[first + i].pack_into(message, DRONES_HEAD + i * Drone.PACKED_SIZE)
		for machine in _players_of_machine:
			connection.send(machine, message)


## On a joiner: the host sends the state of some drones at a step. The joiner makes drones until it has as many as
## the host, and takes the state of each drone in the message, when it is newer than the state that the drone has. It
## moves each drone on to its own game's step. It ignores a message that is broken, or that does not come from the
## host.
func _on_drones(from: int, bytes: PackedByteArray) -> void:
	if not is_playing() or is_host() or from != Connection.HOST or bytes.size() < DRONES_HEAD:
		return
	var number := int(bytes.decode_u32(1))
	var first := int(bytes[5])
	var count := int(bytes[6])
	var total := int(bytes[7])
	if count < 1 or count > DRONES_PER_MESSAGE or first + count > total or total > Setup.MOST_DRONES \
			or bytes.size() != DRONES_HEAD + count * Drone.PACKED_SIZE:
		return
	if number > step_now + AHEAD_STEPS or number < game.step_number - MOST_BEHIND * 2:
		return
	for i in count:
		if not Drone.is_packed(bytes, DRONES_HEAD + i * Drone.PACKED_SIZE):
			return
	game.keep_drones(total)
	var drones := game.drones()
	_drone_steps.resize(drones.size())
	var steps := maxi(game.step_number - number, 0)
	for i in count:
		var index := first + i
		if _drone_steps[index] > 0 and number <= _drone_steps[index]:
			continue
		_drone_steps[index] = number
		var drone := drones[index]
		if drone.take_packed(bytes, DRONES_HEAD + i * Drone.PACKED_SIZE, steps, STEP_MSEC / 1000.0) == Body.DIED:
			drone.burst.emit(drone)


## On the host: sends each ribbon that a ship lays now, or that stopped a moment ago, with its newest points, each
## time that ribbons lay a point.
func _send_ribbons() -> void:
	if _players_of_machine.is_empty() or game.step_number % _RIBBON_EVERY_STEPS != 0:
		return
	var sending := game.ribbons.strands_to_send()
	for first in range(0, sending.size(), STRANDS_PER_MESSAGE):
		var message := PackedByteArray([Kind.RIBBONS])
		message.resize(RIBBONS_HEAD)
		message.encode_u32(1, game.step_number)
		var count := 0
		for strand: Ribbons.Strand in sending.slice(first, first + STRANDS_PER_MESSAGE):
			var player := game.players.find(strand.ship)
			if player < 0:
				continue
			count += 1
			var head := PackedByteArray([player, 0, 0])
			head.encode_u16(1, strand.serial)
			message.append_array(head)
			message.append_array(_floats([strand.started, strand.stopped if strand.stopped != INF else -1.0]))
			message.append(strand.blades.size())
			message.append_array(_floats(strand.blades))
			message.append_array(_floats([strand.reach]))
			var newest := mini(strand.points.size(), Ribbons.POINTS_PER_MESSAGE)
			message.append(newest)
			for i in range(strand.points.size() - newest, strand.points.size()):
				var point := PackedByteArray()
				point.resize(4)
				point.encode_u32(0, strand.last_index - (strand.points.size() - 1 - i))
				message.append_array(point)
				var p := strand.points[i]
				var side := strand.sides[i]
				var up := strand.ups[i]
				message.append_array(_floats([p.x, p.y, p.z, side.x, side.y, side.z, up.x, up.y, up.z, strand.laid[i],
						strand.hues[i]]))
		if count == 0:
			continue
		message[5] = count
		for machine in _players_of_machine:
			connection.send(machine, message)


## How often ribbons lay a point, in steps.
const _RIBBON_EVERY_STEPS := 3


static func _floats(values: Array) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(values.size() * 4)
	for i in values.size():
		bytes.encode_float(i * 4, values[i])
	return bytes


## On a joiner: the host sends some ribbons, with their newest points. The joiner adds the points that it does not
## have. It ignores a message that is broken, or that does not come from the host. A broken strand stops the rest of
## the message.
func _on_ribbons(from: int, bytes: PackedByteArray) -> void:
	if not is_playing() or is_host() or from != Connection.HOST or bytes.size() < RIBBONS_HEAD:
		return
	var count := int(bytes[5])
	var at := RIBBONS_HEAD
	for strand in count:
		if at + 12 > bytes.size():
			return
		var player := int(bytes[at])
		var serial := int(bytes.decode_u16(at + 1))
		var started := bytes.decode_float(at + 3)
		var stopped := bytes.decode_float(at + 7)
		var blade_count := int(bytes[at + 11])
		at += 12
		if blade_count > 8 or at + blade_count * 4 + 5 > bytes.size():
			return
		var blades: Array[float] = []
		for i in blade_count:
			blades.append(bytes.decode_float(at + i * 4))
		at += blade_count * 4
		var reach := bytes.decode_float(at)
		var point_count := int(bytes[at + 4])
		at += 5
		if point_count > Ribbons.POINTS_PER_MESSAGE or at + point_count * RIBBON_POINT_SIZE > bytes.size():
			return
		var points := []
		for i in point_count:
			var values := []
			for j in 11:
				values.append(bytes.decode_float(at + 4 + j * 4))
			points.append([int(bytes.decode_u32(at)), Vector3(values[0], values[1], values[2]),
					Vector3(values[3], values[4], values[5]), Vector3(values[6], values[7], values[8]), values[9], values[10]])
			at += RIBBON_POINT_SIZE
		var numbers := [started, stopped, reach]
		numbers.append_array(blades)
		for each: Array in points:
			numbers.append_array([each[1].x, each[1].y, each[1].z, each[2].x, each[2].y, each[2].z, each[3].x, each[3].y,
					each[3].z, each[4], each[5]])
		if player >= game.players.size() or numbers.any(func(number: float) -> bool: return not is_finite(number)):
			return
		game.ribbons.take_strand(game.players[player], serial, started, stopped if stopped >= 0.0 else INF, blades,
				reach, points)


## Moves every ship at now on to the step now. When a picture or a command has arrived, it steps each ship again from
## the newest picture: from the host's own game, or from the host's picture on a joiner. A joiner that has no picture
## yet steps from its own game. Then it blends the corrections for the time since the last tick.
func _update_now(now_msec: float) -> void:
	if _bolts_step < 0:
		_bolts_step = step_now - 1
	_update_ships(now_msec)
	_start_bolts()
	_move_bolts()


## Moves the bolts at now on to the step now, against the ships at now. A bolt that meets a ship stops there. When it
## is this machine's player's bolt, the machine claims the hit.
func _move_bolts() -> void:
	var delta := STEP_MSEC / 1000.0
	var count := now.states.size()
	_places.resize(count)
	_radii.resize(count)
	for i in count:
		_places[i] = now.drawn(i).origin
		_radii[i] = now.states[i].radius if now.states[i].alive else 0.0
	while _bolts_step < step_now:
		_bolts_step += 1
		for hit: Array in now_bolts.step_against(delta, _places, _radii, game.players, game.structures,
				[game.ribbons, game.hue_walls]):
			var bolt: Bolts.Bolt = hit[0]
			var shooter := ships.find(bolt.shooter)
			if shooter >= 0:
				_claim(players[shooter], bolt.fired_at, hit[1], _bolts_step)


## Tells the host that the bolt of shooter, one of this machine's players, fired at step fired, hit player target's
## ship at step number. The host's machine keeps the claim for its own game.
func _claim(shooter: int, fired: int, target: int, number: int) -> void:
	hits_claimed += 1
	hit_claimed.emit(shooter, target)
	if is_host():
		_claims.append(PackedInt32Array([shooter, fired, target, number]))
		return
	var message := PackedByteArray([Kind.HIT, shooter])
	message.resize(HIT_SIZE)
	message.encode_u32(2, fired)
	message[6] = target
	message.encode_u32(7, number)
	connection.send(Connection.HOST, message)
	_hits_to_send_again.append(message)


## Sends each hit message of the last step again.
func _send_hits_again() -> void:
	for message in _hits_to_send_again:
		connection.send(Connection.HOST, message)
	_hits_to_send_again.clear()


## On the host: a joiner claims that its player's bolt hit a ship. The host keeps the claim until its game reaches the
## step of the hit. It ignores a claim that is broken, that is not from the shooter's machine, or that makes no sense.
func _on_hit(from: int, bytes: PackedByteArray) -> void:
	if not is_host() or bytes.size() != HIT_SIZE:
		return
	var shooter := int(bytes[1])
	var fired := int(bytes.decode_u32(2))
	var target := int(bytes[6])
	var number := int(bytes.decode_u32(7))
	if not shooter in _players_of_machine.get(from, PackedInt32Array()) or target >= game.players.size():
		return
	if fired > number or number > step_now + AHEAD_STEPS or number < game.step_number - ShipHistory.STEPS:
		return
	var key := fired * Screens.MOST_PLAYERS + shooter
	if _heard_hits.has(key):
		return
	_heard_hits[key] = game.step_number
	_claims.append(PackedInt32Array([shooter, fired, target, number]))


## On the host: checks each claim whose step its game has reached. A hit counts when the bolt is still in flight in the
## host's game, the ship is alive, and the bolt's step at the hit passes within HIT_MARGIN of the ship's hit ball, as
## the host's game has them. Then the host's game deals the damage, and the bolt ends. A claim that comes after its
## step checks the ship's place from its history.
func _check_claims() -> void:
	var waiting: Array[PackedInt32Array] = []
	for claim in _claims:
		if claim[3] > game.step_number:
			waiting.append(claim)
		elif _counts(claim):
			hits_counted += 1
			hit_counted.emit(claim[0], claim[1], claim[2])
		else:
			hits_refused += 1
	_claims = waiting
	if game.step_number % KnownCommands.ROOM == 0:
		for key: int in _heard_hits.keys():
			if _heard_hits[key] < game.step_number - KnownCommands.ROOM:
				_heard_hits.erase(key)


func _counts(claim: PackedInt32Array) -> bool:
	var shooter := game.players[claim[0]]
	var target := game.players[claim[2]]
	var state := target.history.state_at(claim[3])
	if state == null or not state.alive or not target.alive:
		return false
	for bolt in game.bolts.bolts:
		if bolt.shooter != shooter or bolt.fired_at != claim[1]:
			continue
		# The bolt has flown on since the step of the hit, in a straight line.
		var step_length := bolt.speed * STEP_MSEC / 1000.0
		var end := bolt.position - bolt.direction * step_length * (game.step_number - claim[3])
		var start := end - bolt.direction * step_length
		var to_ship := Space.offset(start, state.position)
		var along := clampf(to_ship.dot(bolt.direction), 0.0, step_length)
		var outside := (to_ship - bolt.direction * along).length() - state.radius
		if outside > HIT_MARGIN:
			return false
		widest_hit = maxf(widest_hit, outside)
		game.bolts.strike(bolt, target, along)
		game.bolts.bolts.erase(bolt)
		return true
	return false


## Starts a bolt at now for each shot that a ship fired, once for each player and step. A ship fires at the end of a
## step, and the bolt moves in that step too. The bolts at now are at the step before now, here, so a bolt of step
## number catches up the steps up to that one, and moves with the others into the step now.
##
## A machine starts its own player's bolt at once, from its own guess of the ship. The host's game may fire that shot
## a few steps later or sooner, when the player's command reached it late. A newer picture then gives the shot at
## another step. That is the same shot, not a second one: the ship can not fire twice so soon. So the new bolt takes
## the place of the old one.
func _start_bolts() -> void:
	for i in now.shot_steps.size():
		var player := now.shot_players[i]
		var number := now.shot_steps[i]
		var key := number * Screens.MOST_PLAYERS + player
		if _started_bolts.has(key):
			continue
		_started_bolts[key] = number
		var bolt := now_bolts.fire_from_state(game.players[player], now.shot_states[i], number)
		if bolt != null and player in players:
			_replace_own_bolt(bolt)
		if bolt != null:
			now_bolts.catch_up(bolt, _bolts_step - number + 1, STEP_MSEC / 1000.0, game.structures)
			bolt_lateness += step_now - number
			bolt_count += 1
	now.clear_shots()
	if step_now % KnownCommands.ROOM == 0:
		for key: int in _started_bolts.keys():
			if _started_bolts[key] < step_now - 2 * KnownCommands.ROOM:
				_started_bolts.erase(key)


## Ends each bolt of the same ship that the ship fired less than one reload before or after bolt. The newest guess is
## the best, so bolt stays. See _start_bolts().
func _replace_own_bolt(bolt: Bolts.Bolt) -> void:
	var reload_steps := 1000.0 / bolt.shooter.fire_rate / STEP_MSEC
	for older: Bolts.Bolt in now_bolts.bolts.duplicate():
		if older != bolt and older.shooter == bolt.shooter and older.fired_at >= 0 and not older.sparks \
				and not older.shard and absf(older.fired_at - bolt.fired_at) < reload_steps:
			now_bolts.bolts.erase(older)
			bolts_replaced += 1


func _update_ships(now_msec: float) -> void:
	if _ticked_msec > -INF:
		now.fade((now_msec - _ticked_msec) / 1000.0)
	_ticked_msec = now_msec
	var count := game.players.size()
	var from_step := game.step_number
	var from_picture := not is_host() and picture_step >= 0 and picture.size() == count
	if from_picture:
		from_step = picture_step
	if from_step == _now_from and not _now_dirty and now.states.size() == count:
		now.advance(step_now, commands, game)
		return
	while _from_states.size() < count:
		_from_states.append(ShipState.new())
	_from_states.resize(count)
	for i in count:
		if from_picture:
			_from_states[i].take_state(picture[i])
		else:
			_from_states[i].take(game.players[i])
	now.thrust_delay = thrust_delay
	now.update(from_step, _from_states, step_now, commands, game)
	_now_from = from_step
	_now_dirty = false


## On a joiner: the host sends a picture of a step of its game. The joiner keeps it, when it is newer than the picture
## that it has. It ignores a picture that is broken, that does not come from the host, or that has a step far after its
## own now. It keeps only the players that it knows.
func _on_picture(from: int, bytes: PackedByteArray) -> void:
	if not is_playing() or is_host() or from != Connection.HOST or bytes.size() < PICTURE_HEAD:
		return
	var number := int(bytes.decode_u32(1))
	var count := int(bytes[5])
	if count < 1 or bytes.size() != PICTURE_HEAD + count * PICTURE_SHIP_SIZE:
		return
	if number <= picture_step or number > step_now + AHEAD_STEPS:
		return
	for i in count:
		var at := PICTURE_HEAD + i * PICTURE_SHIP_SIZE
		if not _state.unpack_from(bytes, at) or not is_finite(bytes.decode_float(at + ShipState.PACKED_SIZE)) \
				or not is_finite(bytes.decode_float(at + ShipState.PACKED_SIZE + 4)) or bytes[at + ShipState.PACKED_SIZE + 8] > FIRED | LEFT | SLOW \
				or not _is_seat(bytes.slice(at + ShipState.PACKED_SIZE + 13, at + ShipState.PACKED_SIZE + 13 + SEAT_SIZE)):
			return
	# A player who joined after this machine: the host's picture has their ship, so this machine adds them, in order.
	# A player whose seat changed, as a new player in the place of one who left, gets it. A player who left keeps
	# their old ship, which _take_health() hides.
	for i in count:
		var at := PICTURE_HEAD + i * PICTURE_SHIP_SIZE
		if i < game.players.size() and bytes[at + ShipState.PACKED_SIZE + 8] & LEFT:
			continue
		_set_seat(i, bytes.slice(at + ShipState.PACKED_SIZE + 13, at + ShipState.PACKED_SIZE + 13 + SEAT_SIZE))
	var known := count
	while picture.size() < known:
		picture.append(ShipState.new())
	picture_health.resize(known)
	picture_respawn_in.resize(known)
	picture_left.resize(known)
	picture_slow.resize(known)
	picture_machine.resize(known)
	for i in known:
		var at := PICTURE_HEAD + i * PICTURE_SHIP_SIZE
		picture[i].unpack_from(bytes, at)
		picture_health[i] = bytes.decode_float(at + ShipState.PACKED_SIZE)
		picture_respawn_in[i] = bytes.decode_float(at + ShipState.PACKED_SIZE + 4)
		if picture_respawn_in[i] >= NEVER_BACK:
			picture_respawn_in[i] = INF
		picture_left[i] = bytes[at + ShipState.PACKED_SIZE + 8] & LEFT != 0
		picture_slow[i] = bytes[at + ShipState.PACKED_SIZE + 8] & SLOW != 0
		picture_machine[i] = bytes[at + PICTURE_SHIP_SIZE - 1]
		var seat := game.seat_of(game.players[i])
		seat.kills = bytes.decode_s16(at + ShipState.PACKED_SIZE + 9)
		seat.drones = bytes.decode_u16(at + ShipState.PACKED_SIZE + 11)
		# A shot: the bolt starts from the picture, unless this machine started it already. A shot of this machine's
		# player may come at another step than this machine guessed: see _start_bolts().
		if bytes[at + ShipState.PACKED_SIZE + 8] & FIRED:
			now.shot_players.append(i)
			now.shot_steps.append(number)
			now.shot_states.append(picture[i].copy())
	picture_step = number
	_take_health()


## On a joiner: each ship takes its health from the newest picture. A ship dies and comes back when the host's game
## says, and the game tells the world, for the sounds.
func _take_health() -> void:
	for i in picture_health.size():
		var ship := game.players[i]
		# A player who left: their ship goes. A new player in their place: it comes back.
		if picture_left[i]:
			if not ship.gone:
				ship.leave()
			continue
		if ship.gone:
			ship.come_back()
		match ship.take_picture(picture_health[i], picture_respawn_in[i]):
			Body.DIED:
				game.body_destroyed.emit(null, ship)


## On the host: a joiner asks to join, with its players. The host adds a player for each, and welcomes it. A joiner
## that asks again, after a lost welcome, gets the same welcome. When its players do not fit in the game, the host does
## not answer.
func _on_hello(from: int, bytes: PackedByteArray, now_msec: float) -> void:
	if not is_host() or from == Connection.HOST or bytes.size() < 2:
		return
	# A joiner of another build hears why the host does not let it in. The build alone decides, so the version of the
	# messages must match too.
	var count := int(bytes[10]) if bytes.size() > 10 else 0
	var seats_end := HELLO_SIZE + SEAT_SIZE * count
	if bytes[1] != VERSION or bytes.size() < seats_end or bytes.slice(seats_end).get_string_from_utf8() != build:
		var refusal := PackedByteArray([Kind.WRONG_BUILD])
		refusal.append_array(build.to_utf8_buffer())
		connection.send(from, refusal)
		return
	var asked_at := bytes.decode_double(2)
	if not is_finite(asked_at) or count < 1 or count > Screens.MOST_PLAYERS:
		return
	if not _players_of_machine.has(from):
		if game.players.size() - _free_players.size() + count > Screens.MOST_PLAYERS:
			return
		var numbers := PackedInt32Array()
		for i in count:
			var asked := bytes.slice(HELLO_SIZE + SEAT_SIZE * i, HELLO_SIZE + SEAT_SIZE * (i + 1))
			if not _free_players.is_empty():
				# A new player takes the place of one who left: their number, a new ship in their own seat, and a
				# clean slate.
				var number := _free_players[0]
				_free_players.remove_at(0)
				commands[number].clear()
				_set_seat(number, _settled_seat(asked, number))
				numbers.append(number)
				continue
			numbers.append(game.players.size())
			_set_seat(game.players.size(), _settled_seat(asked, game.players.size()))
		_players_of_machine[from] = numbers
		_heard_msec[from] = now_msec
		if _moving.has(from):
			# A joiner of the level before keeps its players' kills and drones, in the order of its players.
			var scores: Array = _moving[from]
			for i in mini(numbers.size(), scores.size()):
				var seat := game.seat_of(game.players[numbers[i]])
				seat.kills = scores[i][0]
				seat.drones = scores[i][1]
			_moving.erase(from)
			_moving_asked_msec.erase(from)
	_welcomed_msec[from] = now_msec
	var numbers: PackedInt32Array = _players_of_machine[from]
	var welcome := PackedByteArray([Kind.WELCOME, Levels.current, numbers.size(), 255, 255, 255, 255,
			game.players.size(), thrust_delay])
	for i in numbers.size():
		welcome[3 + i] = numbers[i]
	welcome.resize(WELCOME_SIZE)
	welcome.encode_double(9, asked_at)
	welcome.encode_double(17, host_time(now_msec))
	# The pause, so that a joiner that arrives after a pause counts the same steps.
	welcome.encode_u16(25, _pause_mark)
	welcome.encode_s32(27, pause_step)
	welcome.encode_double(31, _paused_msec)
	welcome.encode_double(39, resume_at_msec if resume_at_msec != INF else -1.0)
	welcome[47] = _open_menus
	welcome[48] = _playing
	for seat in _seats:
		welcome.append_array(seat)
	connection.send(from, welcome)


## On the host: drops a machine that went quiet, that was too slow when it joined, or that stayed too slow.
func _check_machines(now_msec: float) -> void:
	for machine: int in _players_of_machine.keys():
		var trip: float = _network_trip_of_machine.get(machine, 0.0)
		if now_msec - _heard_msec.get(machine, now_msec) >= QUIET_MSEC:
			_drop(machine, Ended.LOST)
		elif trip >= SLOW_TRIP_MSEC and now_msec - _welcomed_msec.get(machine, -INF) < JOIN_CHECK_MSEC:
			_drop(machine, Ended.REFUSED)
		elif trip >= SLOW_TRIP_MSEC:
			if not _slow_since_msec.has(machine):
				_slow_since_msec[machine] = now_msec
			elif now_msec - _slow_since_msec[machine] >= SLOW_MSEC:
				_drop(machine, Ended.TOO_SLOW)
		else:
			_slow_since_msec.erase(machine)


## On the host: takes a machine out of the game. Its players leave, and their numbers are free for the next machine.
## The host tells the machine why, unless it left by itself.
func _drop(machine: int, why: Ended) -> void:
	if not _players_of_machine.has(machine):
		return
	if why != Ended.LOST:
		connection.send(machine, PackedByteArray([Kind.DROPPED, why]))
	for number in _players_of_machine[machine]:
		game.players[number].leave()
		commands[number].clear()
		_menus.erase(number)
		_free_players.append(number)
	_free_players.sort()
	for each in [_players_of_machine, _heard_msec, _welcomed_msec, _slow_since_msec, _trip_of_machine,
			_network_trip_of_machine, _ready_machines]:
		each.erase(machine)
	_expected_machines.erase(machine)
	if game.match_state.note_left(game.ships):
		game.match_over.emit(game.match_state.winner)


## Whether a player's connection is slow: their machine's time there and back is SLOW_MARK_MSEC or more. The host
## knows each machine's time, and its pictures tell the joiners.
func is_slow(number: int) -> bool:
	if not is_playing():
		return false
	if not is_host():
		return number >= 0 and number < picture_slow.size() and picture_slow[number]
	for machine: int in _players_of_machine:
		if number in _players_of_machine[machine]:
			return _network_trip_of_machine.get(machine, 0.0) >= SLOW_MARK_MSEC
	return false


## A machine says that it quits. On the host, it leaves the game at once. On a joiner, the host ended the game.
func _on_leave(from: int) -> void:
	if not is_playing():
		return
	if is_host():
		# A machine that leaves before it joined is not waited for.
		_expected_machines.erase(from)
		_drop(from, Ended.LOST)
	elif from == Connection.HOST:
		ended = Ended.HOST_LEFT


## In a picture: the seconds until a ship comes back, for a ship that never comes back.
const NEVER_BACK := 1.0e9
const MATCH_HEAD := 6
const MATCH_PLAYER_SIZE := 3
## The host sends the match at a change, and again this often, in milliseconds.
const MATCH_AGAIN_MSEC := 1000.0
var _match_sent := PackedByteArray()
var _match_sent_msec := -INF


## On the host: the match as a message. See MATCH.
func _match_message() -> PackedByteArray:
	var state := game.match_state
	var winner := 255
	if state.winner != null:
		winner = game.players.find(state.winner) if state.winner in game.players else 254
	var message := PackedByteArray([Kind.MATCH, maxi(Setup.WIN_RULES.find(state.rule), 0), clampi(state.count, 0, 255),
			1 if state.over else 0, winner, game.players.size()])
	message.resize(MATCH_HEAD + game.players.size() * MATCH_PLAYER_SIZE)
	for i in game.players.size():
		var at := MATCH_HEAD + i * MATCH_PLAYER_SIZE
		message.encode_s16(at, clampi(state.kills(game.players[i]), -32768, 32767))
		message[at + 2] = clampi(state.count - state.lives_left(game.players[i]), 0, 255)
	return message


## On the host: sends the match at a change, and again now and then, so that a lost message does not matter.
func _send_match(now_msec: float) -> void:
	if _players_of_machine.is_empty():
		return
	var message := _match_message()
	if message == _match_sent and now_msec - _match_sent_msec < MATCH_AGAIN_MSEC:
		return
	_match_sent = message
	_match_sent_msec = now_msec
	for machine in _players_of_machine:
		connection.send(machine, message)


## On a joiner: takes the host's match. When the host's match is over, this machine's game says so too, once.
func _on_match(from: int, bytes: PackedByteArray) -> void:
	if not is_playing() or is_host() or from != Connection.HOST or bytes.size() < MATCH_HEAD:
		return
	var count := int(bytes[5])
	if bytes.size() != MATCH_HEAD + count * MATCH_PLAYER_SIZE or bytes[1] >= Setup.WIN_RULES.size() or bytes[3] > 1 \
			or count > Screens.MOST_PLAYERS:
		return
	var state := game.match_state
	state.rule = Setup.WIN_RULES[bytes[1]]
	state.count = bytes[2]
	for i in mini(count, game.players.size()):
		var at := MATCH_HEAD + i * MATCH_PLAYER_SIZE
		state.set_counts(game.players[i], bytes.decode_s16(at), bytes[at + 2])
	if bytes[3] == 1 and not state.over:
		var winner: Ship = null
		if bytes[4] < game.players.size():
			winner = game.players[bytes[4]]
		state.end_with(winner)
		game.match_over.emit(winner)


## On a joiner: the host runs another build, and does not let it in.
func _on_wrong_build(from: int, bytes: PackedByteArray) -> void:
	if is_host() or is_playing() or from != Connection.HOST:
		return
	host_build = bytes.slice(1, 1 + Build.MOST_BYTES).get_string_from_utf8()
	ended = Ended.WRONG_BUILD


## On a joiner: the host dropped it, and says why.
func _on_dropped(from: int, bytes: PackedByteArray) -> void:
	if is_host() or from != Connection.HOST or bytes.size() != 2 or bytes[1] < Ended.LOST or bytes[1] > Ended.HOST_LEFT:
		return
	ended = bytes[1] as Ended


## On the host: a joiner asks the time. The host answers only a machine that has joined.
func _on_what_time(from: int, bytes: PackedByteArray, now_msec: float) -> void:
	if not is_host() or bytes.size() != WHAT_TIME_SIZE or not _players_of_machine.has(from):
		return
	var asked_at := bytes.decode_double(1)
	var longest := bytes.decode_float(9)
	if not is_finite(asked_at):
		return
	var network := bytes.decode_float(13)
	if is_finite(longest) and longest >= 0.0 and longest <= OLDEST_ANSWER_MSEC:
		_trip_of_machine[from] = longest
	if is_finite(network) and network >= 0.0 and network <= OLDEST_ANSWER_MSEC:
		_network_trip_of_machine[from] = network
	# After a long frame, the answer would hold the frame's length. The joiner asks again soon.
	if not _short_frame:
		return
	var answer := PackedByteArray([Kind.TIME])
	answer.resize(TIME_SIZE)
	answer.encode_double(1, asked_at)
	answer.encode_double(9, host_time(now_msec))
	answer.encode_float(17, _frame_msec)
	connection.send(from, answer)


## On a joiner: the host answers with the time. The joiner's copy of the host's clock follows it.
func _on_time(from: int, bytes: PackedByteArray, now_msec: float) -> void:
	if not is_playing() or is_host() or from != Connection.HOST or bytes.size() != TIME_SIZE:
		return
	var asked_at := bytes.decode_double(1)
	var host_now := bytes.decode_double(9)
	var host_frame := bytes.decode_float(17)
	if not is_finite(host_frame) or host_frame < 0.0:
		return
	# After a long frame, the time holds the frame's length.
	if _is_answer(asked_at, host_now, now_msec) and _short_frame:
		clock.add_answer(asked_at, host_now, now_msec, host_frame + _frame_msec)


## True when an answer from the host makes sense: this machine asked at a time that has passed, not too long ago, and
## the host's time is a number.
static func _is_answer(asked_at: float, host_now: float, now_msec: float) -> bool:
	return is_finite(asked_at) and is_finite(host_now) and host_now >= 0.0 and asked_at <= now_msec \
			and now_msec - asked_at <= OLDEST_ANSWER_MSEC


## On a joiner: the host welcomes it, with the level, its player number, how many players there are, the thrust delay,
## and the time.
## The joiner sets its clock, and starts its game at the host's step. It ignores a welcome that does not come from the
## host, or that does not make sense.
func _on_welcome(from: int, bytes: PackedByteArray, now_msec: float) -> void:
	if is_playing() or is_host() or from != Connection.HOST or bytes.size() < WELCOME_SIZE \
			or bytes.size() != WELCOME_SIZE + SEAT_SIZE * bytes[7]:
		return
	var level := int(bytes[1])
	var own := int(bytes[2])
	var count := int(bytes[7])
	var delay := int(bytes[8])
	var asked_at := bytes.decode_double(9)
	var host_now := bytes.decode_double(17)
	if level >= Levels.ALL.size() or count > Screens.MOST_PLAYERS or own != _pilots.size() or delay > MOST_THRUST_DELAY:
		return
	var seats: Array[PackedByteArray] = []
	for each in count:
		var seat := bytes.slice(WELCOME_SIZE + SEAT_SIZE * each, WELCOME_SIZE + SEAT_SIZE * (each + 1))
		if not _is_seat(seat):
			return
		seats.append(seat)
	var numbers := PackedInt32Array()
	for i in own:
		var number := int(bytes[3 + i])
		if number >= count or number in numbers:
			return
		numbers.append(number)
	if not _is_answer(asked_at, host_now, now_msec):
		return
	# Steam holds the first messages until its link works, so the first welcomes answer old hellos. The joiner waits
	# for the welcome of a newer hello, which comes soon after. A joiner that stays slow starts anyway, and the host
	# refuses it.
	# The joiner skips a welcome after a long frame of its own too.
	if now_msec - asked_at >= SLOW_TRIP_MSEC or not _short_frame:
		_slow_welcome_msec = minf(_slow_welcome_msec, now_msec)
		if now_msec - _slow_welcome_msec < JOIN_CHECK_MSEC:
			return
	var paused_msec := bytes.decode_double(31)
	var resume_at := bytes.decode_double(39)
	if not is_finite(paused_msec) or not is_finite(resume_at) or bytes.decode_s32(27) < -1:
		return
	clock.add_answer(asked_at, host_now, now_msec)
	thrust_delay = delay
	_pause_mark = bytes.decode_u16(25)
	pause_step = bytes.decode_s32(27)
	_paused_msec = paused_msec
	resume_at_msec = resume_at if resume_at >= 0.0 else INF
	_open_menus = mini(bytes[47], Screens.MOST_PLAYERS)
	_playing = mini(bytes[48], Screens.MOST_PLAYERS)
	_heard_host_msec = now_msec
	_start(level, seats, numbers, now_msec)
	_host_now = clock.host_time(now_msec)
	step_now = _due(_host_now)
	game.start_at(step_now, STEP_MSEC / 1000.0)


## Starts this machine's game in a level, with a player in each seat. This machine's players have the numbers given.
func _start(level: int, seats: Array[PackedByteArray], numbers: PackedInt32Array, now_msec: float) -> void:
	Levels.current = level
	game = Game.new()
	game.online = true
	# The host is always player 0.
	game.follows_host = numbers[0] != 0
	if _made.is_valid():
		_made.call(game)
	_parent.add_child(game)
	game.set_up_level()
	# Each player's pilot reads its controls in the game's tree, but no ship of the game flies with it.
	for pilot in _pilots:
		game.add_child(pilot)
	for each in seats.size():
		_set_seat(each, seats[each])
	for number in numbers:
		players.append(number)
		ships.append(game.players[number])
	player_number = numbers[0]
	ship = ships[0]
	started_msec = now_msec
	step_now = 0


const SEAT_SIZE := 3
## How many times a joiner asks for a seat before it stops. The host's settled seat may differ from the one it asked.
const SEAT_ASKS := 8
## In a hello: the player takes any colour that is free.
const ANY_COLOUR := 255


## One of this machine's players changed their seat in the menu: their colour or handicap. index is the player's
## place on this machine. The host settles the seat at once. A joiner asks the host, which settles it, and the host's
## pictures bring it back. A colour that another player has becomes the next free one, and the player's own seat
## follows.
func change_seat(index: int) -> void:
	if not is_playing() or index < 0 or index >= players.size():
		return
	var asked := _own_seat_bytes(index)
	if is_host():
		_set_seat(players[index], _settled_seat(asked, players[index]))
		return
	_asked_seats[index] = asked
	_seat_asks[index] = 0
	_seat_asked_msec[index] = -INF


## The next colour in direction that no other player in the game has, from the colour of this machine's player at
## index. The menu uses it online, because Seat.next_free_colour() knows only this machine's players.
func next_free_colour(index: int, direction: int) -> int:
	if not is_playing() or index < 0 or index >= players.size():
		return 0
	var number := players[index]
	var used := []
	for other in _seats.size():
		if other != number and other < game.players.size() and not game.players[other].gone:
			used.append(_seats[other][0])
	var count := Palette.COLOURS.size()
	var from := int(_seats[number][0])
	for step in range(1, count + 1):
		var candidate := posmod(from + step * direction, count)
		if not candidate in used:
			return candidate
	return from


## On a joiner: sends each seat that the host has not taken yet, every PAUSE_AGAIN_MSEC, at most SEAT_ASKS times.
## The host may settle another seat, so the joiner stops asking then too.
func _send_seats(now_msec: float) -> void:
	for index: int in _asked_seats.keys():
		var number := players[index]
		if _seats[number] == _asked_seats[index] or _seat_asks[index] >= SEAT_ASKS:
			_asked_seats.erase(index)
			# The player's own seat shows what the host settled, which may be the seat from before.
			_follow_own_seat(number, _seats[number])
			continue
		if now_msec - _seat_asked_msec[index] < PAUSE_AGAIN_MSEC:
			continue
		var message := PackedByteArray([Kind.SEAT, number])
		message.append_array(_asked_seats[index])
		connection.send(Connection.HOST, message)
		_seat_asked_msec[index] = now_msec
		_seat_asks[index] += 1


## On the host: a joiner's player asks for another seat. The host settles it, as for a player who joins.
func _on_seat(from: int, bytes: PackedByteArray) -> void:
	if not is_host() or not is_playing() or bytes.size() != 2 + SEAT_SIZE:
		return
	var number := int(bytes[1])
	if not number in _players_of_machine.get(from, PackedInt32Array()) or game.players[number].gone:
		return
	var asked := bytes.slice(2)
	if not _is_seat(asked):
		return
	_set_seat(number, _settled_seat(asked, number))


## A seat as bytes: the colour, the ship's kind, and the handicap.
static func _seat_bytes(seat: Seat) -> PackedByteArray:
	return PackedByteArray([seat.colour, _kind_index(seat.ship_kind), seat.handicap])


## A ship's kind as a number: its place in ShipKinds.ALL. Every machine runs the same build, so has the same list.
static func _kind_index(kind: String) -> int:
	var index := ShipKinds.ALL.keys().find(kind)
	return index if index >= 0 else ShipKinds.ALL.keys().find(ShipKinds.DEFAULT)


static func _is_seat(bytes: PackedByteArray) -> bool:
	return bytes.size() == SEAT_SIZE and bytes[0] < Palette.COLOURS.size() and bytes[1] < ShipKinds.ALL.size() \
			and bytes[2] <= ShipStats.MOST_HANDICAP


## A seat from its bytes.
static func _seat_of(bytes: PackedByteArray) -> Seat:
	var seat := Seat.new(-1, false, bytes[0])
	seat.ship_kind = ShipKinds.ALL.keys()[bytes[1]]
	seat.handicap = bytes[2]
	return seat


## The seat that one of this machine's players asks for: its own player's seat, from the start screen. A pilot with no
## seat, as in a test, takes any free colour.
func _own_seat_bytes(index: int) -> PackedByteArray:
	var seat: Variant = _pilots[index].get("seat")
	if seat is Seat:
		return _seat_bytes(seat)
	return PackedByteArray([ANY_COLOUR, _kind_index(ShipKinds.DEFAULT), 0])


## On the host: the seat that player number gets for the seat it asks for. A colour that another player has, or a bad
## one, becomes the next free colour, from the player's own number on. A bad kind is the usual ship, and the handicap
## stays in its range. taken lists seats that are not in the game yet.
func _settled_seat(asked: PackedByteArray, number: int, taken: Array[PackedByteArray] = []) -> PackedByteArray:
	var used := []
	for each in taken:
		used.append(each[0])
	for other in _seats.size():
		if other != number and game != null and other < game.players.size() and not game.players[other].gone:
			used.append(_seats[other][0])
	var count := Palette.COLOURS.size()
	var colour := int(asked[0]) if asked.size() == SEAT_SIZE and asked[0] < count else number % count
	for step in count:
		if not posmod(colour + step, count) in used:
			colour = posmod(colour + step, count)
			break
	var kind := int(asked[1]) if asked.size() == SEAT_SIZE and asked[1] < ShipKinds.ALL.size() \
			else _kind_index(ShipKinds.DEFAULT)
	var handicap := mini(int(asked[2]), ShipStats.MOST_HANDICAP) if asked.size() == SEAT_SIZE else 0
	return PackedByteArray([colour, kind, handicap])


## Puts player number in a seat. A new number gets a new player. A player whose seat changes gets a new ship when the
## kind changes, since a ship can not change its kind, and a new colour and handicap otherwise.
func _set_seat(number: int, seat: PackedByteArray) -> void:
	var made: Ship
	if number >= game.players.size():
		commands.append(KnownCommands.new())
		made = game.add_player(_seat_of(seat), ReplayPilot.new(commands[number], self))
		_seats.append(seat)
	elif _seats[number] == seat and not game.players[number].gone:
		return
	elif _seats[number][1] != seat[1] or game.players[number].gone:
		var own := ships.find(game.players[number])
		made = game.replace_player(number, _seat_of(seat), ReplayPilot.new(commands[number], self))
		_seats[number] = seat
		if own >= 0:
			ships[own] = made
			if own == 0:
				ship = made
	else:
		var ship_now := game.players[number]
		game.paint(ship_now, _seat_of(seat).colour_value())
		game.set_handicap(ship_now, seat[2])
		_seats[number] = seat
		game.seat_of(ship_now).colour = seat[0]
		_follow_own_seat(number, seat)
		return
	# The seat keeps the player's kills and drones, from 0.
	made.set_meta(&"seat", _seat_of(seat))
	_follow_own_seat(number, seat)
	_now_dirty = true


## One of this machine's players has the seat that the host settled. Their own seat, which the menu shows, follows it.
func _follow_own_seat(number: int, seat: PackedByteArray) -> void:
	var index := players.find(number)
	if index < 0:
		return
	var own: Variant = _pilots[index].get("seat")
	if own is Seat:
		own.colour = seat[0]
		own.handicap = seat[2]

