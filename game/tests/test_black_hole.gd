extends SceneTree
## Checks the black hole level in the running game without a window: a ship that falls into the black sphere comes
## out at the edge, mirrored, and its ribbon does not cross the gap.
## Run from the repository root: npm test

const STEP := 1.0 / 60.0

var _failures := 0
var _world: World
var _started := false


## Flies forward on the afterburner.
class BurnPilot:
	extends Pilot

	func read(_ship: Ship) -> ShipCommand:
		var command := ShipCommand.new()
		command.thrust = Vector3(0.0, 0.0, -1.0)
		command.boost = true
		return command


func _init() -> void:
	Levels.current = 2
	_world = load("res://world.tscn").instantiate()
	root.add_child(_world)


## The world is ready only once the tree runs, so the checks start on the first frame.
func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run()
	return false


func _run() -> void:
	_check(Levels.has_black_hole(), "level 2 is the black hole level")
	_test_a_ship_goes_through_the_wormhole()
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


func _test_a_ship_goes_through_the_wormhole() -> void:
	var ship: Ship = _world.game.players[0]
	var pilot := BurnPilot.new()
	ship.add_child(pilot)
	ship.pilot = pilot
	ship.position = Vector3(-30.0, 0.0, 0.0)
	ship.basis = Basis.looking_at(Vector3.RIGHT, Vector3.UP)
	ship.velocity = Vector3.ZERO
	ship.fall = Vector3.ZERO
	ship.health = 1.0
	var through_at := -1
	var came_out := Vector3.ZERO
	for i in 120:
		_world._physics_process(STEP)
		# Keep the disk from burning the ship up, so that this checks only the wormhole.
		ship.health = 1.0
		if ship.mirrored and through_at < 0:
			through_at = i
			came_out = ship.position
	_check(through_at >= 0, "a ship that flies into the black sphere goes through the wormhole")
	_check(ship.alive, "the ship is not destroyed")
	_check(came_out.x > 140.0, "it comes out near the wall on the side it was heading for: x is %.0f" % came_out.x)
	_check(ship.forward().x < -0.9, "it faces back toward the hole")
	_world.views[0].update(STEP)
	_check(_world.views[0].hud.mirrored, "the player's view is mirrored")
	var widest := 0.0
	for strand in _world.game.ribbons.strands:
		for i in strand.points.size() - 1:
			widest = maxf(widest, strand.points[i].distance_to(strand.points[i + 1]))
	_check(widest > 0.0 and widest < 20.0, "the ribbon does not cross the gap from the hole to the edge: widest step %.0f m" % widest)
