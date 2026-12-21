extends SceneTree
## Checks the rules that win a game: first to a number of kills, and lives with the last ship standing.
## Then plays a match with two players and one life each, and checks that the winner shows and the game goes back
## to the start screen.
## Run from the repository root: npm test

var _failures := 0
var _frame := 0
var _winner_seen := false
var _started := 0.0


func _init() -> void:
	_test_no_rule_never_ends()
	_test_first_to_kills()
	_test_destroying_yourself_takes_a_kill_away()
	_test_lives_and_last_standing()
	_test_one_ship_alone_ends_with_no_winner()
	_test_command_line_words()
	Seat.all.clear()
	Seat.ensure_first()
	Seat.all[0].device = 0
	Seat.join(1)
	Setup.bots = 0
	Setup.win_rule = &"lives"
	Setup.win_count = 1
	change_scene_to_file("res://world.tscn")


func _process(_delta: float) -> bool:
	_frame += 1
	var world := current_scene as World
	if _frame == 5:
		_check(world != null and world.game.players.size() == 2, "the match starts with two players")
		world.game.match_over.connect(func(winner: Ship) -> void: _winner_seen = winner == world.game.players[0])
		var loser: Ship = world.game.players[1]
		loser.take_damage(2.0)
		world.game._on_body_destroyed(world.game.players[0], loser)
		_check(_winner_seen, "with one life each, player 1 wins when player 2 is destroyed")
		_check(loser.respawn_in() == INF, "player 2 is out of lives, and does not come back")
		_started = Time.get_ticks_msec() / 1000.0
	# Headless frames run faster than real time, and the winner shows for WINNER_TIME real seconds.
	var waited := Time.get_ticks_msec() / 1000.0 - _started
	if _frame > 5 and (current_scene is Intro or waited > World.WINNER_TIME + 5.0):
		_check(current_scene is Intro, "after the winner shows, the game goes back to the start screen")
		Setup.win_rule = &"none"
		print("%d failed" % _failures if _failures > 0 else "all passed")
		quit(1 if _failures > 0 else 0)
	return false


func _ships(count: int) -> Array[Ship]:
	var ships: Array[Ship] = []
	for i in count:
		ships.append(Ship.new())
	return ships


func _free(ships: Array[Ship]) -> void:
	for ship in ships:
		ship.free()


func _test_no_rule_never_ends() -> void:
	var ships := _ships(2)
	var rules := Match.new(&"none", 0)
	var ended := false
	for i in 50:
		ended = rules.note_destroyed(ships[0], ships[1], ships) or ended
	_check(not ended, "with no rule, the game never ends")
	_free(ships)


func _test_first_to_kills() -> void:
	var ships := _ships(3)
	var rules := Match.new(&"kills", 3)
	_check(not rules.note_destroyed(ships[0], ships[1], ships), "one kill of three does not win")
	_check(not rules.note_destroyed(ships[1], ships[2], ships), "another ship's kill does not win either")
	_check(not rules.note_destroyed(ships[0], ships[2], ships), "two kills of three does not win")
	_check(rules.status(ships[0]) == "First to 3: 2", "the corner shows the count toward the win")
	_check(rules.note_destroyed(ships[0], ships[1], ships) and rules.winner == ships[0], "the third kill wins")
	_check(not rules.note_destroyed(ships[1], ships[0], ships), "after the win, nothing more counts")
	_free(ships)


func _test_destroying_yourself_takes_a_kill_away() -> void:
	var ships := _ships(2)
	var rules := Match.new(&"kills", 2)
	rules.note_destroyed(ships[0], ships[1], ships)
	rules.note_destroyed(ships[0], ships[0], ships)
	_check(rules.kills(ships[0]) == 0, "destroying yourself takes a kill away")
	_check(not rules.note_destroyed(ships[0], ships[1], ships), "so one more kill does not win")
	_free(ships)


func _test_lives_and_last_standing() -> void:
	var ships := _ships(3)
	var rules := Match.new(&"lives", 2)
	ships[2].take_damage(2.0)
	_check(not rules.note_destroyed(ships[0], ships[2], ships), "losing one life of two does not end the game")
	_check(ships[2].respawn_in() < INF, "a ship with a life left comes back")
	_check(rules.status(ships[2]) == "Lives 1 of 2", "the corner shows the lives left")
	ships[2].health = 0.0
	ships[2]._respawn()
	ships[2].take_damage(2.0)
	_check(not rules.note_destroyed(ships[1], ships[2], ships), "two ships still fly, so the game goes on")
	_check(ships[2].respawn_in() == INF and rules.status(ships[2]) == "Out", "a ship that loses its last life stays out")
	ships[1].take_damage(2.0)
	rules.note_destroyed(ships[0], ships[1], ships)
	ships[1]._respawn()
	ships[1].take_damage(2.0)
	_check(rules.note_destroyed(null, ships[1], ships) and rules.winner == ships[0], "the last ship that flies wins, also when a crash takes the last life")
	_free(ships)


func _test_one_ship_alone_ends_with_no_winner() -> void:
	var ships := _ships(1)
	var rules := Match.new(&"lives", 1)
	ships[0].take_damage(2.0)
	_check(rules.note_destroyed(null, ships[0], ships) and rules.winner == null, "a ship alone that loses its last life ends the game, and nobody wins")
	_free(ships)


func _test_command_line_words() -> void:
	_check(Setup.WIN_COUNTS[&"kills"] == 10 and Setup.WIN_COUNTS[&"lives"] == 3, "kills start at 10, and lives at 3")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)
