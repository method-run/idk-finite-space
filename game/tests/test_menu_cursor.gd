extends SceneTree
## Checks the menu cursor: how a stick moves it, and the cursor on the start screen, in Customize, on the credits page,
## and in the in-game menu in split screen. See MenuCursor.
## Run from the repository root: npm test
##
## The sticks here are on controllers 4 and 5. They are not connected, so a real controller on this machine does not
## move the cursors. Each check lets the sticks go before its frame ends, so the game's own frames do not move the
## cursors on.

## One frame, in seconds.
const FRAME := 1.0 / 60.0

var _failures := 0
var _frame := 0
## The viewport that the start screen draws in, as the window would.
var _screen: SubViewport
var _intro: Intro
var _world: World
## The players of the start screen: player 1 on controller 4, player 2 on controller 5, and player 3 on the keyboard
## and mouse.
var _one: LobbyPlayer
var _two: LobbyPlayer
var _typist: LobbyPlayer
## How far player 2's cursor moved in a window of 1280 by 720: see _check_window_size().
var _moved_720 := 0.0


func _init() -> void:
	Controls.register()
	_check_the_stick()
	_check_arrow_targets()
	_reset()
	_screen = SubViewport.new()
	_screen.size = Vector2i(1280, 720)
	root.add_child(_screen)
	_intro = load("res://intro.tscn").instantiate()
	_screen.add_child(_intro)


## The game's choices as they are when it starts, so that this test does not depend on the others.
func _reset() -> void:
	Seat.all.clear()
	Lobby.current = null
	Levels.current = 0
	Setup.bots = 1
	Setup.bot_difficulties.clear()
	Setup.difficulty = 0
	Setup.drones = -1
	Setup.win_rule = &"none"


func _process(_delta: float) -> bool:
	_frame += 1
	match _frame:
		3:
			_join()
		4:
			_check_showing()
			_check_hover_and_press()
			_check_other_cards()
			_check_cycling()
			_check_two_cursors()
			_check_shared_places()
			_check_the_mouse()
			_open_customize()
		6:
			_check_customize()
		8:
			_click(_rect(_typist.id, "credits", 0).get_center())
			_check(_intro._credits.visible, "a click on Credits & licences opens the page")
		10:
			_check_credits()
		11:
			_check_window_size()
		13:
			_check_window_size()
			_screen.queue_free()
			_reset()
		15:
			_world = load("res://world.tscn").instantiate()
			root.add_child(_world)
		18:
			_open_world_menus()
		20:
			_check_world_menus()
		22:
			_check_world_layout_page()
		24:
			return _finish()
	return false


func _finish() -> bool:
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)
	return true


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


## How the stick moves a cursor: the dead zone, the speed for a push, the build-up, the room it stays in, and the
## modes.
func _check_the_stick() -> void:
	_check(MenuCursor.push_of(Vector2(0.2, 0.0)) == 0.0 and MenuCursor.push_of(Vector2(0.15, -0.15)) == 0.0, "a push inside the game's dead zone does nothing")
	_check(MenuCursor.push_of(Vector2(1.0, 0.0)) == 1.0 and is_equal_approx(MenuCursor.push_of(Vector2(0.0, 0.61)), 0.5), "past the dead zone, the push grows to 1 at the edge")
	_check(MenuCursor.top_speed(1.0) == MenuCursor.FASTEST and MenuCursor.top_speed(0.5) < MenuCursor.FASTEST / 3.0, "a full push is fastest, and a half push much slower, for fine control")
	var cursor := MenuCursor.new()
	root.add_child(cursor)
	cursor.area = Rect2(0.0, 0.0, 1280.0, 720.0)
	var targets := [
		MenuCursor.target("a", Rect2(100.0, 100.0, 200.0, 40.0)),
		MenuCursor.target("a", Rect2(90.0, 100.0, 40.0, 40.0), -1),
		MenuCursor.target("b", Rect2(100.0, 300.0, 200.0, 40.0)),
	]
	var list := func() -> Array: return targets
	cursor.update(Vector2(0.18, 0.1), FRAME, list, "b")
	_check(not cursor.shown, "the cursor hides while the stick is in its dead zone")
	var found := cursor.update(Vector2(0.3, 0.0), FRAME, list, "b")
	_check(cursor.shown and found.get("place") == "b" and cursor.point.distance_to(Vector2(200.0, 320.0)) < 2.0, "a push past the dead zone shows the cursor over the player's place")
	var start := cursor.point.x
	for i in 6:
		cursor.update(Vector2(1.0, 0.0), FRAME, list, "b")
	var first := cursor.point.x - start
	for i in 6:
		cursor.update(Vector2(1.0, 0.0), FRAME, list, "b")
	_check(cursor.point.x - start - first > first * 2.0, "the speed builds up while the stick is pushed")
	cursor.point_at(Vector2.ZERO)
	for i in 60:
		cursor.update(Vector2(1.0, 0.0), FRAME, list, "b")
	var x := cursor.point.x
	cursor.update(Vector2(1.0, 0.0), FRAME, list, "b")
	_check(absf(cursor.point.x - x - MenuCursor.FASTEST * FRAME) < 0.01, "it builds up to the top speed, and no more")
	cursor.point_at(Vector2(0.0, 600.0))
	cursor.update(Vector2.ZERO, FRAME, list, "b")
	for i in 60:
		cursor.update(Vector2(0.61, 0.0), FRAME, list, "b")
	x = cursor.point.x
	cursor.update(Vector2(0.61, 0.0), FRAME, list, "b")
	_check(cursor.point.x - x < MenuCursor.FASTEST * FRAME / 3.0, "a half push moves it slower")
	cursor.update(Vector2.ZERO, FRAME, list, "b")
	x = cursor.point.x
	cursor.update(Vector2(1.0, 0.0), FRAME, list, "b")
	_check(cursor.point.x - x < 1.0, "when the stick comes back, the speed stops at once, so the next push starts slow")
	for i in 120:
		cursor.update(Vector2(-1.0, -1.0), FRAME, list, "b")
	_check(cursor.point == Vector2.ZERO, "the cursor stays in its area")
	cursor.area = Rect2(640.0, 0.0, 640.0, 720.0)
	_check(cursor.point == Vector2(640.0, 0.0), "a new area moves it in at once")
	cursor.area = Rect2(0.0, 0.0, 1280.0, 720.0)
	cursor.point_at(Vector2(100.0, 120.0))
	_check(cursor.hover(targets).get("way") == -1, "where an arrow and its value meet, the arrow comes first")
	cursor.point_at(Vector2(700.0, 600.0))
	_check(cursor.hover(targets).is_empty() and cursor.hovered.is_empty(), "over nothing, the cursor finds nothing, so it is dim")
	cursor.disappear()
	cursor.update(Vector2(1.0, 0.0), FRAME, list, "b")
	_check(not cursor.shown, "after cycling hides it, a stick that is still pushed does not show it")
	cursor.update(Vector2.ZERO, FRAME, list, "b")
	cursor.update(Vector2(1.0, 0.0), FRAME, list, "b")
	_check(cursor.shown, "a new push after the stick comes back shows it")
	cursor.wait_for_centre()
	x = cursor.point.x
	cursor.update(Vector2(-1.0, 0.0), FRAME, list, "b")
	_check(cursor.point.x == x, "while it waits for the stick to come back, the stick does not move it")
	cursor.free()


## The arrows of a value on the start screen are where StartDraw.choice() draws them, and the value is between them.
func _check_arrow_targets() -> void:
	var item := Control.new()
	root.add_child(item)
	var at := Vector2(100.0, 50.0)
	var size := 18
	var width := StartDraw.choice_width(item, "Easiest", size)
	var arrows := StartDraw.arrow_rects(at, width, size, 30.0)
	var reach := StartDraw.ARROW * size
	var left := Vector2(at.x + reach / 2.0, at.y)
	var right := Vector2(at.x + width - reach / 2.0, at.y)
	var middle := Vector2(at.x + width / 2.0, at.y)
	_check(arrows[0].has_point(left) and arrows[1].has_point(right), "each arrow's target holds its arrow")
	_check(not arrows[0].has_point(middle) and not arrows[1].has_point(middle), "the value between them is not an arrow")
	item.free()


## Player 1's first press takes controller 4. Controller 5 joins player 2, and the keyboard player 3. A press on a
## controller that no player has counts a few frames later: see DevicePresses.
func _join() -> void:
	var lobby := _intro.lobby
	_one = lobby.players[0]
	_press(4, JOY_BUTTON_X)
	_press(5, JOY_BUTTON_Y)
	for i in DevicePresses.GHOST_FRAMES + 1:
		_intro.take_presses()
	_key(KEY_ENTER)
	_two = lobby.players[1] if lobby.players.size() > 1 else _one
	_typist = lobby.players[-1]
	_check(lobby.players.size() == 3 and _one.device == 4 and not _one.keyboard and _two.device == 5 and _typist.keyboard, "player 1 takes controller 4 with their first press, player 2 joins on controller 5, and player 3 on the keyboard")
	_intro.refresh()


func _check_showing() -> void:
	var cursor := _intro.cursor_of(_two.id)
	_check(cursor != null and not cursor.shown, "each player has a cursor, hidden at first")
	_hold(5, Vector2(0.15, 0.1), 20)
	_check(not cursor.shown, "a push inside the dead zone does not show it")
	_stick(5, Vector2(0.6, 0.0))
	_intro.steer_cursors(FRAME)
	_check(cursor.shown and _rect(_two.id, "vote", 0).has_point(cursor.point), "a push past the dead zone shows it over the player's place")
	var from := cursor.point
	_hold(5, Vector2(0.6, 0.0), 10)
	_check(cursor.point.x > from.x and is_equal_approx(cursor.point.y, from.y), "the stick moves it")
	_check(cursor.colour == _intro.card_of(_two.id).colour(), "it is in the player's colour")


func _check_hover_and_press() -> void:
	var lobby := _intro.lobby
	var cursor := _intro.cursor_of(_two.id)
	_check(_steer_to(5, cursor, _rect(_two.id, "colour", 0), _intro_frame), "player 2 steers their cursor to their Colour row")
	_check(_intro.focus_of(_two.id) == "colour", "the row under the cursor is the player's focus")
	_intro.refresh()
	_check(_intro.card_of(_two.id).focus == "colour", "so it is gold")
	var hue := lobby.next_free_hue(_two.hue, 1, _two.id)
	_press(5, JOY_BUTTON_A)
	_check(_two.hue == hue, "A acts on it: the colour steps on")
	var kind := _two.ship_kind
	_point(_two.id, "ship", -1)
	_check(_intro.focus_of(_two.id) == "ship" and cursor.hovered.get("way") == -1, "the cursor finds the left arrow of the Ship row")
	_press(5, JOY_BUTTON_A)
	_check(_two.ship_kind == ShipKinds.step(kind, -1), "A on the left arrow steps the value back")
	_point(_two.id, "ship", 1)
	_press(5, JOY_BUTTON_START)
	_check(_two.ship_kind == kind, "Start on the right arrow steps it on, as A does")
	_point(_two.id, "ship", 0)
	_press(5, JOY_BUTTON_A)
	_check(_two.ship_kind == ShipKinds.step(kind, 1), "A on the value steps it on")
	_point(_two.id, "ready", 0)
	_press(5, JOY_BUTTON_A)
	_check(_two.ready, "A on the Ready bar says that the player is ready")
	_press(5, JOY_BUTTON_A)
	_check(not _two.ready, "and once more, that they are not")


## A player's cursor finds nothing on another player's card, so it leaves their focus where it was.
func _check_other_cards() -> void:
	var cursor := _intro.cursor_of(_two.id)
	var at := _intro.focus_of(_two.id)
	var choices := _choices()
	cursor.point_at(_intro.card_of(_one.id).get_global_rect().get_center())
	_intro.steer_cursors(FRAME)
	_check(cursor.shown and cursor.hovered.is_empty() and _intro.focus_of(_two.id) == at, "over player 1's card, player 2's cursor is dim, and their focus stays where it was")
	_press(5, JOY_BUTTON_A)
	_check(_choices() == choices and _intro.focus_of(_two.id) == at, "A there does nothing")
	var title: Rect2 = _intro._board.layout["title"]
	cursor.point_at(title.get_center())
	_intro.steer_cursors(FRAME)
	_press(5, JOY_BUTTON_A)
	_check(cursor.hovered.is_empty() and _choices() == choices and _intro.focus_of(_two.id) == at, "over the title, too, the cursor is dim, and A does nothing")


## The choices of both players, to see that a press changed none of them.
func _choices() -> Array:
	var out := []
	for player: LobbyPlayer in [_one, _two]:
		out.append_array([player.ship_kind, player.hue, player.level_vote, player.layout, player.handicap, player.ready])
	return out


## The D-pad and Select hide the cursor, and then move on from the place that the cursor was on.
func _check_cycling() -> void:
	var lobby := _intro.lobby
	var cursor := _intro.cursor_of(_two.id)
	_point(_two.id, "colour", 0)
	_press(5, JOY_BUTTON_DPAD_DOWN)
	_check(not cursor.shown and _intro.focus_of(_two.id) == StartFocus.move(lobby, _two.id, "colour", 1), "the D-pad hides the cursor, and moves on from the place that the cursor was on")
	_point(_two.id, "ship", 0)
	_press(5, JOY_BUTTON_BACK)
	_check(not cursor.shown and _intro.focus_of(_two.id) == "colour", "Select hides it too, and moves on from there")
	_point(_two.id, "ship", 0)
	var kind := _two.ship_kind
	_press(5, JOY_BUTTON_DPAD_RIGHT)
	_check(not cursor.shown and _two.ship_kind == ShipKinds.step(kind, 1) and _intro.focus_of(_two.id) == "ship", "right on the D-pad hides the cursor, and steps the value, as always")
	_intro.steer_cursors(FRAME)
	_stick(5, Vector2(0.9, 0.0))
	_intro.steer_cursors(FRAME)
	_check(cursor.shown, "the stick shows the cursor again")
	_press(5, JOY_BUTTON_DPAD_UP)
	for i in 10:
		_intro.steer_cursors(FRAME)
	_check(not cursor.shown and _intro.focus_of(_two.id) == "vote", "after the D-pad, the cursor stays hidden while the stick is still pushed")
	_stick(5, Vector2.ZERO)
	_intro.steer_cursors(FRAME)
	_stick(5, Vector2(0.3, 0.0))
	_intro.steer_cursors(FRAME)
	_stick(5, Vector2.ZERO)
	_intro.steer_cursors(FRAME)
	_check(cursor.shown and _rect(_two.id, "vote", 0).has_point(cursor.point) and _intro.focus_of(_two.id) == "vote", "a new push shows it over the place that the player went to")


func _check_two_cursors() -> void:
	var one := _intro.cursor_of(_one.id)
	var two := _intro.cursor_of(_two.id)
	_point(_one.id, "vote", 0)
	_point(_two.id, "vote", 0)
	var one_from := one.point
	var two_from := two.point
	_hold(4, Vector2(0.0, 0.7), 12)
	_check(one.point.y > one_from.y and two.point == two_from, "player 1's stick moves only player 1's cursor")
	# Over a row that only names something, such as the device row, the focus stays on the row that it passed.
	var under := _target_under(_one.id)
	_check(_intro.focus_of(_one.id) != "vote" and (under == "" or _intro.focus_of(_one.id) == under) and _intro.focus_of(_two.id) == "vote", "and only player 1's focus follows it")
	one_from = one.point
	_stick(4, Vector2(0.8, 0.0))
	_stick(5, Vector2(-0.8, 0.0))
	for i in 8:
		_intro.steer_cursors(FRAME)
	_stick(4, Vector2.ZERO)
	_stick(5, Vector2.ZERO)
	_intro.steer_cursors(FRAME)
	_check(one.point.x > one_from.x and two.point.x < two_from.x, "two players move their cursors at once, each their own way")


## The place under a player's cursor, or "".
func _target_under(id: int) -> String:
	return MenuCursor.target_at(_intro.targets_of(id), _intro.cursor_of(id).point).get("place", "")


func _check_shared_places() -> void:
	var lobby := _intro.lobby
	_intro._hide_cursor(_two.id)
	_intro._focus[_two.id] = "bots_add"
	_point(_one.id, "bots_add", 0)
	_check(_intro.focus_of(_one.id) == "bots_add" and _intro._board.pointing.get(_one.id) == "bots_add", "player 1's cursor goes to + on the Bots card")
	_check(_intro._board.motes_on("bots_add") == [_two], "player 2, who cycled there, has a mote, and player 1's cursor takes the place of player 1's mote")
	var bots := lobby.bots.size()
	_press(4, JOY_BUTTON_A)
	_check(lobby.bots.size() == bots + 1, "A on + adds a bot")
	_point(_one.id, "bots_remove", 0)
	_check(_intro._board.motes_on("bots_add") == [_two] and _intro._board.pointing.get(_one.id) == "bots_remove", "− is a target of its own")
	_press(4, JOY_BUTTON_A)
	_check(lobby.bots.size() == bots, "A on − takes the bot away")
	_intro.act(_one.id, "bots_add", 0)
	_intro.refresh()
	var difficulty: int = lobby.bots[0]
	_point(_one.id, "bot_0", 1)
	_press(4, JOY_BUTTON_A)
	_check(lobby.bots[0] == mini(difficulty + 1, Setup.DIFFICULTIES.size() - 1), "A on a bot's right arrow makes it harder")
	_point(_one.id, "bot_0", -1)
	_press(4, JOY_BUTTON_A)
	_check(lobby.bots[0] == difficulty, "A on its left arrow makes it easier")
	var hazards := lobby.hazards
	_point(_one.id, "hazards", -1)
	_press(4, JOY_BUTTON_A)
	_check(lobby.hazards == hazards - 1, "A on the Hazards' left arrow lowers them")
	_point(_one.id, "hazards", 0)
	_press(4, JOY_BUTTON_A)
	_check(lobby.hazards == hazards, "A on the rest of the Hazards card steps them on")
	_intro._focus[_two.id] = "vote"


## The mouse moves the keyboard player's cursor, and a click acts as A does. The keys keep their roles.
func _check_the_mouse() -> void:
	var lobby := _intro.lobby
	var cursor := _intro.cursor_of(_typist.id)
	var motion := InputEventMouseMotion.new()
	motion.position = _spot(_intro.targets_of(_typist.id), "colour", 0)
	_intro._unhandled_input(motion)
	_intro.steer_cursors(FRAME)
	_check(cursor.shown and cursor.point == motion.position and _intro.focus_of(_typist.id) == "colour", "the mouse moves the keyboard player's cursor, and the row under it is their focus")
	var hue := lobby.next_free_hue(_typist.hue, -1, _typist.id)
	_click(_rect(_typist.id, "colour", -1).get_center())
	_check(_typist.hue == hue, "a click on the left arrow steps the colour back")
	hue = lobby.next_free_hue(_typist.hue, 1, _typist.id)
	_key(KEY_ENTER)
	_check(_typist.hue == hue and cursor.shown, "Enter keeps its role: it chooses the focus, and the cursor stays")
	_key(KEY_DOWN)
	_check(not cursor.shown and _intro.focus_of(_typist.id) == StartFocus.move(lobby, _typist.id, "colour", 1), "an arrow key hides the cursor, and moves on from there")
	_point(_typist.id, "vote", 0)
	_key(KEY_TAB)
	_check(not cursor.shown and _intro.focus_of(_typist.id) == "ship", "Tab hides it too")


func _open_customize() -> void:
	_point(_two.id, "customize", 0)
	_press(5, JOY_BUTTON_A)
	_check(_intro.card_of(_two.id).customizing, "A on Customize opens it")


## In Customize, the cursor stays on the player's card, finds the places of the page, and never takes the stick from a
## change of a button.
func _check_customize() -> void:
	var card := _intro.card_of(_two.id)
	var cursor := _intro.cursor_of(_two.id)
	var seat := _intro.lobby.seat_of(_two.id)
	_hold(5, Vector2(-1.0, 0.0), 120)
	_check(cursor.shown and is_equal_approx(cursor.point.x, card.get_global_rect().position.x), "while the player customizes, their cursor stays on their card")
	_check(_steer_to(5, cursor, _rect(_two.id, "strafe_y", 0), _intro_frame), "player 2 steers to a label on the picture")
	_check(card.customize_place() == "strafe_y", "the label under the cursor is the player's place on the page")
	var preset := seat.pad.preset
	_point(_two.id, "preset", 1)
	_press(5, JOY_BUTTON_A)
	_check(seat.pad.preset != preset and card.customize_place() == "strafe_y", "A on the > of the layout steps it, and the player stays on their label")
	_point(_two.id, "preset", -1)
	_press(5, JOY_BUTTON_A)
	_check(seat.pad.preset == preset, "A on the < steps it back")
	_point(_two.id, "strafe_y", 0)
	var before: Array = seat.pad.groups["strafe_y"].duplicate(true)
	# The player still pushes the stick that brought the cursor here.
	_stick(5, Vector2(-0.9, 0.0))
	_press(5, JOY_BUTTON_A)
	_check(card.is_picking(), "A on a label starts a change")
	var at := cursor.point
	for i in 10:
		_intro.steer_cursors(FRAME)
	_check(cursor.point == at, "while the player chooses a button, the stick does not move the cursor")
	_motion(5, JOY_AXIS_LEFT_X, -0.95)
	_check(card.is_picking() and card._page._pad._first == "" and seat.pad.groups["strafe_y"] == before, "the stick that was pushed when the change started does not count")
	_stick(5, Vector2.ZERO)
	_motion(5, JOY_AXIS_LEFT_X, 0.0)
	_motion(5, JOY_AXIS_RIGHT_Y, 0.9)
	_check(not card.is_picking() and seat.pad.groups["strafe_y"] == [["rs_up", "rs_down"]], "a new push of the right stick finishes the change")
	_intro.steer_cursors(FRAME)
	_check(cursor.point == at, "and the cursor did not move")
	_press(5, JOY_BUTTON_B)
	_check(not cursor.shown and card.customize_place() == "back", "B hides the cursor, and goes to Back, as always")
	_point(_two.id, "confirm", 0)
	_check(card.customize_place() == "confirm", "the cursor finds Confirm")
	_press(5, JOY_BUTTON_A)
	_check(not card.customizing and seat.pad.groups["strafe_y"] == [["rs_up", "rs_down"]], "A on Confirm keeps the change")


func _check_credits() -> void:
	var credits := _intro._credits
	var cursor := _intro.cursor_of(_one.id)
	var targets := _intro.targets_of(_two.id)
	_check(targets.size() == 1 and targets[0]["place"] == "back", "on the credits, each player's cursor finds Back only")
	var text := credits.scroller().get_global_rect()
	cursor.point_at(text.get_center())
	_intro.steer_cursors(FRAME)
	_press(4, JOY_BUTTON_A)
	_check(credits.visible and cursor.hovered.is_empty(), "over the text, the cursor is dim, and A does nothing")
	cursor.point_at(Vector2(text.get_center().x, text.end.y - 4.0))
	for i in 20:
		_intro.steer_cursors(FRAME)
	_check(credits.scroller().scroll_vertical > 0, "at the bottom edge of the text, the cursor scrolls it")
	_point(_one.id, "back", 0)
	_press(4, JOY_BUTTON_START)
	_check(not credits.visible, "Start on Back closes the page")


## The cursor moves in the layout's units, so in a bigger window it crosses the screen in the same time.
func _check_window_size() -> void:
	var cursor := _intro.cursor_of(_two.id)
	_point(_two.id, "vote", 0)
	var from := cursor.point
	_hold(5, Vector2(1.0, 0.0), 10)
	var moved := cursor.point.x - from.x
	if _moved_720 == 0.0:
		_moved_720 = moved
		_screen.size = Vector2i(1920, 1080)
		_screen.size_2d_override = Vector2i(1280, 720)
		_screen.size_2d_override_stretch = true
		return
	_check(_intro.size == Vector2(1280.0, 720.0) and moved > 0.0 and is_equal_approx(moved, _moved_720), "in a window of 1920 by 1080, the same push moves the cursor as far across the screen")


func _open_world_menus() -> void:
	_press_world(4, JOY_BUTTON_X)
	_press_world(5, JOY_BUTTON_A)
	_check(_world.views.size() == 2, "two players play in split screen")
	_press_world(4, JOY_BUTTON_START)
	_press_world(5, JOY_BUTTON_START)


## In split screen, each player's cursor stays in their own view, and works their own menu.
func _check_world_menus() -> void:
	var one := _world.views[0].menu
	var two := _world.views[1].menu
	_check(one.is_open and two.is_open and not one.cursor().shown and not two.cursor().shown, "both menus open, with their cursors hidden")
	_check(two.screen_position == _world.views[1].position and _world.views[1].position != Vector2.ZERO, "each menu knows where its view is")
	_hold_menu(4, one, Vector2(1.0, -1.0), 150)
	var room := one.cursor().get_global_rect()
	var view := _world.views[0]
	_check(one.cursor().shown and one.cursor().point.is_equal_approx(Vector2(room.end.x, room.position.y)), "player 1's cursor stops at the edge of their menu")
	_check(room.size.distance_to(view.size * view.scale) < 1.5, "which is their own part of the screen")
	_check(not two.cursor().shown, "player 1's stick does not show player 2's cursor")
	_check(_steer_to(5, two.cursor(), _menu_rect(two, "bots", 0), _menu_frame.bind(two)), "player 2 steers to the Bots item")
	var bots := PlayerMenu.ITEMS.find("bots")
	_check(two.selected == bots, "the item under the cursor is the one that the player is on")
	_check(_menu_rect(two, "bots", -1).has_area() and _menu_rect(two, "bots", 1).has_area(), "the setting has < and > at the ends of its value, which the cursor can point at")
	var count := Setup.bots
	_point_menu(two, "bots", -1)
	_press_world(5, JOY_BUTTON_A)
	_check(Setup.bots == maxi(count - 1, 0), "A on < takes a bot away")
	_point_menu(two, "bots", 1)
	_press_world(5, JOY_BUTTON_A)
	_check(Setup.bots == count, "A on > adds one")
	_point_menu(two, "bots", 0)
	_press_world(5, JOY_BUTTON_A)
	_check(Setup.bots == count + 1, "A on the rest of the item does what A does")
	_press_world(5, JOY_BUTTON_DPAD_DOWN)
	_check(not two.cursor().shown and two.selected == bots + 1 and two._card.focus == PlayerMenu.ITEMS[bots + 1], "the D-pad hides the cursor, and moves on from the item that it was on")
	_press_world(4, JOY_BUTTON_BACK)
	_check(not one.cursor().shown and one.is_open, "Select hides player 1's cursor, and the menu stays")
	var motion := InputEventMouseMotion.new()
	motion.position = _world.views[1].position + Vector2(40.0, 40.0)
	_world._unhandled_input(motion)
	_check(one.cursor().shown and room.grow(0.5).has_point(one.cursor().point) and not two.cursor().shown, "the mouse moves the keyboard player's cursor, which stays in their own view")
	_point_menu(two, "resume", 0)
	_press_world(5, JOY_BUTTON_START)
	_check(not two.is_open, "Start closes the menu, as always")
	_point_menu(one, "controller", 0)
	_press_world(4, JOY_BUTTON_A)
	_check(one.is_showing_layout(), "A on Customize controller opens the layout page")


## On the layout page, the cursor finds the labels, and leaves the stick to a change of a button.
func _check_world_layout_page() -> void:
	var menu := _world.views[0].menu
	var cursor := menu.cursor()
	var seat := menu._seat
	_point_menu(menu, "strafe_y", 0)
	_check(menu.place() == "strafe_y", "the label under the cursor is the player's place on the page")
	_stick(4, Vector2(-0.9, 0.0))
	_press_world(4, JOY_BUTTON_A)
	_check(menu.is_picking(), "A on it starts a change")
	var at := cursor.point
	for i in 10:
		menu._process(FRAME)
	_check(cursor.point == at, "while the player chooses a button, the stick does not move the cursor")
	_motion_world(4, JOY_AXIS_LEFT_X, -0.95)
	_check(menu.is_picking() and menu._pad_page._first == "", "the stick that was pushed when the change started does not count")
	_stick(4, Vector2.ZERO)
	_motion_world(4, JOY_AXIS_RIGHT_Y, 0.9)
	_check(not menu.is_picking() and seat.pad.groups["strafe_y"] == [["rs_up", "rs_down"]], "a new push of the right stick finishes the change")
	_press_world(4, JOY_BUTTON_START)
	_check(not menu.is_open, "Start closes the menu")


## Pushes a left stick toward the middle of a rect, a frame at a time, as a player would, until the cursor is there.
## step runs one frame of the menu. Then the stick comes back to the middle. Returns true when the cursor is in the
## rect.
func _steer_to(device: int, cursor: MenuCursor, goal: Rect2, step: Callable) -> bool:
	for i in 600:
		var to := goal.get_center() - cursor.point
		if cursor.shown and to.length() < 3.0:
			break
		var way := to.normalized() if to.length() > 0.5 else Vector2.RIGHT
		_stick(device, way * clampf(to.length() / 120.0, 0.3, 1.0))
		step.call()
	_stick(device, Vector2.ZERO)
	step.call()
	return goal.has_area() and goal.has_point(cursor.point)


func _intro_frame() -> void:
	_intro.steer_cursors(FRAME)


func _menu_frame(menu: PlayerMenu) -> void:
	menu._process(FRAME)


## Sets a controller's left stick, as the controller would.
func _stick(device: int, at: Vector2) -> void:
	for axis: Array in [[JOY_AXIS_LEFT_X, at.x], [JOY_AXIS_LEFT_Y, at.y]]:
		var motion := InputEventJoypadMotion.new()
		motion.device = device
		motion.axis = axis[0]
		motion.axis_value = axis[1]
		Input.parse_input_event(motion)
	Input.flush_buffered_events()


## Holds a left stick for some frames of the start screen, and then lets it go.
func _hold(device: int, at: Vector2, frames: int) -> void:
	_stick(device, at)
	for i in frames:
		_intro.steer_cursors(FRAME)
	_stick(device, Vector2.ZERO)
	_intro.steer_cursors(FRAME)


## Holds a left stick for some frames of a menu in the match, and then lets it go.
func _hold_menu(device: int, menu: PlayerMenu, at: Vector2, frames: int) -> void:
	_stick(device, at)
	for i in frames:
		menu._process(FRAME)
	_stick(device, Vector2.ZERO)
	menu._process(FRAME)


## The rect of one of a player's targets on the start screen, or an empty rect.
func _rect(id: int, place: String, way: int) -> Rect2:
	for each: Dictionary in _intro.targets_of(id):
		if each["place"] == place and each["way"] == way:
			return each["rect"]
	return Rect2()


## The rect of one of a menu's targets, or an empty rect.
func _menu_rect(menu: PlayerMenu, place: String, way: int) -> Rect2:
	for each: Dictionary in menu.targets():
		if each["place"] == place and each["way"] == way:
			return each["rect"]
	return Rect2()


## A point on a target, where the cursor finds that target: so a point on a value is on the value, and not on one of
## its arrows. Far off the screen when there is no such target.
func _spot(targets: Array, place: String, way: int) -> Vector2:
	for each: Dictionary in targets:
		if each["place"] != place or each["way"] != way:
			continue
		var rect: Rect2 = each["rect"]
		for along: float in [0.5, 0.35, 0.65, 0.2, 0.8, 0.05, 0.95]:
			var at := Vector2(rect.position.x + rect.size.x * along, rect.get_center().y)
			var found := MenuCursor.target_at(targets, at)
			if found.get("place") == place and found.get("way") == way:
				return at
	return Vector2(-1000.0, -1000.0)


## Puts a player's cursor on one of their targets on the start screen, for one frame.
func _point(id: int, place: String, way: int) -> void:
	var at := _spot(_intro.targets_of(id), place, way)
	var cursor := _intro.cursor_of(id)
	cursor.point_at(at)
	_intro.steer_cursors(FRAME)
	_check(cursor.hovered.get("place") == place and cursor.hovered.get("way") == way, "player %d's cursor finds %s, way %d" % [_intro.lobby.number_of(id), place, way])


## Puts a menu's cursor on one of its targets, for one frame.
func _point_menu(menu: PlayerMenu, place: String, way: int) -> void:
	menu.cursor().point_at(_spot(menu.targets(), place, way))
	menu._process(FRAME)
	_check(menu.cursor().hovered.get("place") == place and menu.cursor().hovered.get("way") == way, "the menu's cursor finds %s, way %d" % [place, way])


func _press(device: int, button: JoyButton) -> void:
	var press := InputEventJoypadButton.new()
	press.device = device
	press.button_index = button
	press.pressed = true
	_intro._unhandled_input(press)


func _key(key: Key) -> void:
	var press := InputEventKey.new()
	press.physical_keycode = key
	press.pressed = true
	_intro._unhandled_input(press)


func _click(at: Vector2) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = at
	_intro._unhandled_input(click)


func _motion(device: int, axis: JoyAxis, value: float) -> void:
	var motion := InputEventJoypadMotion.new()
	motion.device = device
	motion.axis = axis
	motion.axis_value = value
	_intro._unhandled_input(motion)


func _press_world(device: int, button: JoyButton) -> void:
	var press := InputEventJoypadButton.new()
	press.device = device
	press.button_index = button
	press.pressed = true
	_world._unhandled_input(press)


func _motion_world(device: int, axis: JoyAxis, value: float) -> void:
	var motion := InputEventJoypadMotion.new()
	motion.device = device
	motion.axis = axis
	motion.axis_value = value
	_world._unhandled_input(motion)
