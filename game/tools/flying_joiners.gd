extends SceneTree
## Joins a host with machines whose ships fly, fire, and boost, for a play test or a measure of the host. Each machine
## has its own ENet link, as on its own computer. Run from the repository root:
##   sh scripts/godot.sh --headless --path game -s tools/flying_joiners.gd -- ADDRESS [machines] [seconds] [port]
## - ADDRESS: the host's address.
## - machines: how many machines join, from 1 to 3: 3 if not given.
## - seconds: how long they play before they leave: 60 if not given.
## - port: the host's port: EnetConnection.PORT if not given.
## The host must run the same build: run scripts/build-id.sh before both, so that both have the same build_id.gd.

const WanderPilot := preload("res://tools/traffic.gd").WanderPilot

var _machines: Array[Machine] = []
var _until_msec := 0.0
var _started := false


func _process(_delta: float) -> bool:
	var now := Time.get_ticks_usec() / 1000.0
	if not _started:
		_started = true
		var words := OS.get_cmdline_user_args()
		if words.is_empty():
			print("Give the host's address.")
			quit(1)
			return true
		var address := words[0]
		var count := clampi(int(words[1]) if words.size() > 1 else 3, 1, 3)
		var seconds := float(words[2]) if words.size() > 2 else 60.0
		var port := int(words[3]) if words.size() > 3 else EnetConnection.PORT
		Levels.current = 0
		for number in count:
			var link := EnetConnection.join(address, port)
			if link == null:
				print("%s is not an address." % address)
				quit(1)
				return true
			_machines.append(Machine.join(root, link, WanderPilot.new(10.0 + number * 10.0)))
		_until_msec = now + seconds * 1000.0
		print("%d machines join %s on port %d, for %d s, with build %s." % [count, address, port, seconds, Build.id()])
		return false
	for machine in _machines:
		machine.tick(now)
	if now >= _until_msec:
		var playing := _machines.filter(func(machine: Machine) -> bool: return machine.is_playing()).size()
		print("%d of %d machines played. They leave." % [playing, _machines.size()])
		for machine in _machines:
			machine.leave()
			machine.connection.close()
		quit(0)
		return true
	return false
