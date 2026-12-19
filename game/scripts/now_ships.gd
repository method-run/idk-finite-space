class_name NowShips
extends RefCounted
## Every player's ship at now, on one machine: what the machine draws.
##
## A machine knows each ship's true state only at the step of its newest picture. The host's machine takes it from its
## own game, which runs behind now. A joiner takes it from the host's newest picture. From that step, this class steps
## each ship forward to now with the commands that the machine knows. When the command of a step has not arrived, it
## uses the newest command that it knows: a guess. See ShipState.step().
##
## When a new picture or a new command arrives, this class steps each ship again from the picture. A guess that was
## wrong moves the ship. The machine does not draw that move at once: it blends it over about BLEND_TIME, so the ship
## does not twitch. The blend goes the short way across the edges of looping space. A move longer than JUMP_DISTANCE
## is not a correction, but a ship that comes back or passes through the wormhole. It jumps, and does not blend.

## The time to blend a correction away, in seconds. After it, 5 % of the correction is left.
const BLEND_TIME := 0.1
## A move longer than this, in metres, jumps and does not blend.
const JUMP_DISTANCE := 10.0

## The step of now that the states are at, or -1 before the first update.
var step := -1
## Each player's ship at now, by player number: its true state, as far as this machine knows.
var states: Array[ShipState] = []
## The longest correction of each player's ship, in metres, since clear_corrections(). A jump does not count.
var largest_correction := PackedFloat32Array()
## How many times each player's ship jumped, since clear_corrections().
var jumps := PackedInt32Array()

## What the machine draws is the true state, moved by an offset and turned by a turn. Both blend away.
var _offsets := PackedVector3Array()
var _turns: Array[Quaternion] = []
## The command that each ship used at the step now. A guess uses it again when a command is missing.
var _used: Array[ShipCommand] = []
var _from := ShipState.new()


## Steps each ship from the states at step from_step to the step to_step, with the commands that the machine knows of
## each player. Then it keeps the move from where it had each ship, to blend it away. The game gives the numbers of
## each ship, such as its top speed, and its structures and wormholes.
func update(from_step: int, from_states: Array[ShipState], to_step: int, commands: Array[KnownCommands],
		game: Game) -> void:
	var count := from_states.size()
	_resize(count)
	var had := step >= 0
	if had:
		advance(to_step, commands, game)
	for i in count:
		if had:
			_from.take_state(states[i])
		var state := states[i]
		state.take_state(from_states[i])
		_used[i].take(_start_command(commands[i], from_step))
		for number in range(from_step + 1, to_step + 1):
			_step_ship(i, number, commands[i], game)
		if had:
			_keep_correction(i, _from, state)
	step = to_step


## Steps each ship on to the step to_step, with the commands that it knows. Nothing new has arrived, so the ships go
## exactly where update() would take them.
func advance(to_step: int, commands: Array[KnownCommands], game: Game) -> void:
	for number in range(step + 1, to_step + 1):
		for i in states.size():
			_step_ship(i, number, commands[i], game)
	step = maxi(step, to_step)


## Blends the corrections away, for seconds of time.
func fade(seconds: float) -> void:
	# exp(-3) is 5 %: so after BLEND_TIME, 5 % is left.
	var keep := exp(-3.0 * seconds / BLEND_TIME)
	for i in _offsets.size():
		_offsets[i] *= keep
		_turns[i] = Quaternion.IDENTITY.slerp(_turns[i], keep)


## Where the machine draws a player's ship: its true state at now, moved by the part of a correction that has not
## blended away yet.
func drawn(player: int) -> Transform3D:
	var state := states[player]
	return Transform3D(Basis(_turns[player]) * state.basis, Space.wrap(state.position + _offsets[player]))


## How far a player's ship is drawn from its true state at now, in metres.
func drawn_offset(player: int) -> float:
	return _offsets[player].length()


func clear_corrections() -> void:
	largest_correction.fill(0.0)
	jumps.fill(0)


func _resize(count: int) -> void:
	while states.size() < count:
		states.append(ShipState.new())
		_used.append(ShipCommand.new())
		_turns.append(Quaternion.IDENTITY)
	_offsets.resize(count)
	largest_correction.resize(count)
	jumps.resize(count)


## The command that a ship used at step from_step: the one that the machine knows, or the newest one before it.
func _start_command(known: KnownCommands, from_step: int) -> ShipCommand:
	for number in range(from_step, maxi(known.first, from_step - KnownCommands.ROOM) - 1, -1):
		var command := known.at(number)
		if command != null:
			return command
	return ShipCommand.new()


## Steps one ship one step. A missing command is the newest that the machine knows, or else the one that the ship used
## at the step before.
func _step_ship(i: int, number: int, known: KnownCommands, game: Game) -> void:
	var command := known.at(number)
	if command == null and known.newest >= 0 and known.newest < number:
		command = known.at(known.newest)
	if command != null:
		_used[i].take(command)
	states[i].step(_used[i], game.players[i], Machine.STEP_MSEC / 1000.0, game.structures, game.interior)


## The ship was at before, and now is at after. The machine keeps drawing it where it was, and blends the difference
## away. A long move jumps.
func _keep_correction(i: int, before: ShipState, after: ShipState) -> void:
	var move := Space.offset(after.position, before.position)
	if move.length() > JUMP_DISTANCE:
		_offsets[i] = Vector3.ZERO
		_turns[i] = Quaternion.IDENTITY
		jumps[i] += 1
		return
	largest_correction[i] = maxf(largest_correction[i], move.length())
	_offsets[i] += move
	var turn := before.basis.get_rotation_quaternion() * after.basis.get_rotation_quaternion().inverse()
	_turns[i] = (_turns[i] * turn).normalized()
