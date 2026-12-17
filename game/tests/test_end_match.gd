extends SceneTree
## Checks that ending a match goes back to the start screen, and does not close the game:
## after a real match, with two players, shots, hits, and an open menu.
## Run from the repository root: npm test

var _failures := 0
var _frame := 0


func _init() -> void:
	Seat.all.clear()
	Seat.ensure_first()
	Seat.all[0].device = 0
	Seat.join(1)
	change_scene_to_file("res://world.tscn")


func _process(_delta: float) -> bool:
	_frame += 1
	var world := current_scene as World
	if _frame == 5:
		_check(world != null and world.game.players.size() == 2, "the match starts with two players")
		for ship in world.game.players:
			ship.command.fire = true
	if _frame > 5 and _frame < 90 and world != null:
		for ship in world.game.ships:
			world.game._fire(ship, 1.0 / 60.0)
		for body in world.game.bodies:
			if body is Drone and body.alive:
				world.views[0].hud.note_hit(body)
				world.views[1].hud.note_hit(body)
	if _frame == 90:
		world._open_menu(world.views[0])
		world._open_menu(world.views[1])
		var press := InputEventJoypadButton.new()
		press.device = 0
		press.button_index = JOY_BUTTON_A
		press.pressed = true
		world.views[0].menu.selected = PlayerMenu.ITEMS.find("quit")
		world._unhandled_input(press)
	if _frame == 110:
		_check(current_scene is Intro, "player 1's Quit goes back to the start screen")
		_check(Seat.all.size() == 2, "the players stay joined")
	if _frame == 120:
		print("%d failed" % _failures if _failures > 0 else "all passed")
		quit(1 if _failures > 0 else 0)
	return false


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)
