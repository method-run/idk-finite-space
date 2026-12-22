class_name StartFocus
extends RefCounted
## Where each player can go on the start screen, and in what order. Each player on this machine has a focus of their
## own: the place that they are on. See Intro.
##
## Up and down go through the rows, and round. Left and right go along a row that has more than one place, such as
## Quit, Credits, and Start. On a row with one place, left and right change its value.
##
## Every player goes through the same places, in the same order. The order follows the screen:
## 1. Their own card, top to bottom: level vote, ship, colour, controller, layout, Customize, handicap, Drop out, and
##    Ready. No player goes into another player's card.
## 2. The side cards, one column at a time, left to right, each top to bottom: Join locally, Host online, and Join
##    online, then Bots (each bot, then + and −) and Hazards.
## 3. Quit, Credits, and Start, at the bottom.
## 4. Round to the top: the game mode, the rule for how a match ends, and its count. They sit just above the cards, so
##    up from the top of a card goes to them, and down from them goes back to the card.
## The places outside the cards are shared: every player can be on them, and change their settings for everyone. On a
## machine that joins another online, the host owns those settings, so its players have only their own card and the
## bottom row.
##
## Two menu buttons have their own meaning on the start screen: Select moves down, and Start chooses, as A does. See
## is_select() and is_start().

## The rows of a player's card, top to bottom.
const CARD: Array[String] = ["vote", "ship", "colour", "device", "layout", "customize", "handicap", "drop_out", "ready"]
## The side cards that only show what to do, or what is coming.
const SIDE: Array[String] = ["join_here", "host", "join"]
const BOTTOM: Array[String] = ["quit", "credits", "start"]


## True for a press of Select on a controller (View on Xbox, Create on PlayStation, Minus on Nintendo), or of Tab on the
## keyboard. On the start screen, it moves to the next place, as down does.
static func is_select(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo and event.physical_keycode == KEY_TAB
	return event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_BACK


## True for a press of Start on a controller. On the start screen, it chooses, as A does. Esc, the keyboard's menu key,
## does not count.
static func is_start(event: InputEvent) -> bool:
	return event is InputEventJoypadButton and event.is_action_pressed("menu")


## The rows that a player goes through, in order. Each row is a list of places.
static func rows(lobby: Lobby, id: int) -> Array:
	var out: Array = []
	var player := lobby.find(id)
	if player == null or not player.on_this_machine:
		return out
	for place in CARD:
		# The Controller row is there only when the player has more than one way to play. Player 1 cannot drop out.
		if place == "device" and lobby.inputs_of(id).size() < 2:
			continue
		if place == "drop_out" and not lobby.can_drop_out(id):
			continue
		out.append([place])
	var shared := lobby.can_change_shared(id)
	if shared:
		for place in SIDE:
			out.append([place])
		for i in lobby.bots.size():
			out.append(["bot_%d" % i])
		out.append(["bots_add", "bots_remove"])
		out.append(["hazards"])
	out.append(BOTTOM.duplicate())
	if shared:
		out.append(["mode"])
		out.append(["rule"])
		if lobby.rule != "none":
			out.append(["count"])
	return out


## Every place of a player, in order.
static func places(lobby: Lobby, id: int) -> Array[String]:
	var out: Array[String] = []
	for row: Array in rows(lobby, id):
		out.append_array(row)
	return out


## True when a place is outside the players' cards, so every player can be on it at once.
static func is_shared(place: String) -> bool:
	return place != "" and not place in CARD


## The place after a press of up (direction -1) or down (direction 1): the first place of the row above or below, and
## round from the last row to the first.
static func move(lobby: Lobby, id: int, at: String, direction: int) -> String:
	var all := rows(lobby, id)
	if all.is_empty():
		return ""
	var row := _row_of(all, fix(lobby, id, at))
	return all[posmod(row + direction, all.size())][0]


## The place after a press of left (direction -1) or right (direction 1) on a row with more than one place. It stops at
## the ends. On a row with one place, it stays.
static func along(lobby: Lobby, id: int, at: String, direction: int) -> String:
	var all := rows(lobby, id)
	var row: Array = all[_row_of(all, at)] if _row_of(all, at) >= 0 else []
	var i := row.find(at)
	if i < 0:
		return at
	return row[clampi(i + direction, 0, row.size() - 1)]


## True when left and right go along the row of this place, and do not change a value.
static func is_in_wide_row(at: String) -> bool:
	return at in BOTTOM or at in ["bots_add", "bots_remove"]


## A place that the player can be on now. A place can go away under a player: the count when the rule becomes No
## limit, a bot's row when the bot goes, or the Controller row when another player takes the keyboard. Then the player
## goes to the nearest place that is still there.
static func fix(lobby: Lobby, id: int, at: String) -> String:
	var all := places(lobby, id)
	if all.is_empty() or at in all:
		return at if not all.is_empty() else ""
	if at == "count" and "rule" in all:
		return "rule"
	if at.begins_with("bot_") and "bots_add" in all:
		var last := lobby.bots.size() - 1
		return "bot_%d" % last if last >= 0 else "bots_add"
	if at == "device" and "layout" in all:
		return "layout"
	if at == "drop_out" and "ready" in all:
		return "ready"
	# A player who can no longer change the settings for everyone starts on their own card.
	return "vote"


## The first place of a player: the top of their own card.
static func first(lobby: Lobby, id: int) -> String:
	return fix(lobby, id, "vote")


static func _row_of(all: Array, at: String) -> int:
	for i in all.size():
		if at in all[i]:
			return i
	return -1
