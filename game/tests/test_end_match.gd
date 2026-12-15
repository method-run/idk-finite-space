extends SceneTree
## Checks that ending a match goes back to the start screen, and does not close the game.
## Run from the repository root: npm test

var _failures := 0
var _frame := 0


func _init() -> void:
	change_scene_to_file("res://world.tscn")


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 5:
		_check(current_scene is World, "the match starts")
		var world := current_scene as World
		world._open_menu(world.views[0])
		world._on_menu_chosen("quit", 0, world.views[0])
	if _frame == 15:
		_check(current_scene is Intro, "player 1's Quit goes back to the start screen")
		_check(Seat.all.size() >= 1, "the players stay joined")
		print("%d failed" % _failures if _failures > 0 else "all passed")
		quit(1 if _failures > 0 else 0)
	return false


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)
