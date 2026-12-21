extends SceneTree
## Times the online work of one frame, without drawing, to compare computers such as the Steam Deck:
##   sh scripts/godot.sh --headless --path game -s tools/deck_timing.gd
## An exported game ignores -s. To time an exported game, as on the Deck, export a copy of the project whose start
## scene runs this script, with tools/ left in the export. See "The Steam Deck, measured" in the online plan.
## It prints:
## - The time to step 4 ships at now, 12 steps each, as Machine does when a picture comes. The plan wants under 1 ms.
## - The time of each machine's tick: 4 players on 4 machines in the Noodleverse, with drones, ribbons, and firing, at
##   100 ms of lag. A tick is the machine's whole work in a frame, but for drawing: its game's steps, the ships at
##   now, the bolts at now, and the messages.

const FRAME_MSEC := 1000.0 / 60.0
## Seconds of play to time, after the machines settle.
const SECONDS := 20.0

var _now := 0.0
var _started := false


class WanderPilot extends Pilot:
	var _count := 0
	var _start := 0.0

	func _init(start: float) -> void:
		_start = start

	func read(_ship: Ship) -> ShipCommand:
		_count += 1
		var t := _start + _count * 0.13
		var command := ShipCommand.new()
		command.thrust = Vector3(sin(t), cos(t * 0.7), -absf(sin(t * 0.3)))
		command.turn = Vector3(sin(t * 1.3) * 0.5, cos(t * 0.9) * 0.3, sin(t * 0.5) * 0.2)
		command.fire = _count % 7 < 3
		command.boost = _count % 50 < 10
		command.hue = sin(t * 0.2)
		return command


func _process(_delta: float) -> bool:
	if _started:
		return true
	_started = true
	print("Online timing on %s, %s, %d threads" % [OS.get_name(), OS.get_processor_name(), OS.get_processor_count()])
	Levels.current = 0
	_time_ships_at_now()
	_time_ticks()
	quit(0)
	return true


func _start_play(count: int, lag: float) -> Array[Machine]:
	_now = 0.0
	var clock := func() -> float: return _now
	var network := LocalNetwork.new()
	var machines: Array[Machine] = []
	machines.append(Machine.host(root, network.join(), WanderPilot.new(0.0), 0.0, 2))
	for number in range(1, count):
		var link := Lag.new(network.join(), lag, 10.0, 0.0)
		link.clock = clock
		link.random.seed = number
		machines.append(Machine.join(root, link, WanderPilot.new(number * 10.0)))
	return machines


func _time_ships_at_now() -> void:
	var machines := _start_play(4, 0.0)
	_run_frames(machines, 1000.0, null)
	var host: Machine = machines[0]
	var states: Array[ShipState] = []
	for ship in host.game.players:
		states.append(ShipState.of(ship))
	var ships := NowShips.new()
	var from := host.game.step_number
	var times: Array[float] = []
	for i in 300:
		ships.step = -1
		var started := Time.get_ticks_usec()
		ships.update(from, states, from + 12, host.commands, host.game)
		times.append(Time.get_ticks_usec() - started)
	times.sort()
	print("4 ships at now, 12 steps each: best %d µs, median %d µs, slowest 1%% %d µs" % [times[0], times[150], times[297]])
	for machine in machines:
		machine.leave()


func _time_ticks() -> void:
	var machines := _start_play(4, 100.0)
	_run_frames(machines, 3000.0, null)
	var times: Array = [[], [], [], []]
	_run_frames(machines, _now + SECONDS * 1000.0, times)
	var host: Machine = machines[0]
	print("After %d s: %d drones, %d ribbons, %d bolts at now on the host" % [SECONDS, host.game.drones().size(),
			host.game.ribbons.strands.size(), host.now_bolts.bolts.size()])
	for number in 2:
		var each: Array = times[number]
		each.sort()
		var total := 0.0
		for t: float in each:
			total += t
		print("%s tick: mean %d µs, median %d µs, slowest 1%% %d µs, slowest %d µs, over %d frames" % [
				"Host" if number == 0 else "Joiner", total / each.size(), each[each.size() / 2],
				each[int(each.size() * 0.99)], each[-1], each.size()])
	for machine in machines:
		machine.leave()


## Ticks every machine once a frame, at 60 frames a second, until the time. times, when given, gets each machine's
## tick time in µs.
func _run_frames(machines: Array[Machine], until_msec: float, times: Variant) -> void:
	while _now < until_msec:
		_now += FRAME_MSEC
		for number in machines.size():
			var started := Time.get_ticks_usec()
			machines[number].tick(_now)
			if times != null:
				times[number].append(Time.get_ticks_usec() - started)
