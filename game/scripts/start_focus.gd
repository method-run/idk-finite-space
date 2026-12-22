class_name StartFocus
extends RefCounted
## Where each player can go on the start screen, and in what order. Each player on this machine has a focus of their
## own: the place that they are on. See Intro.
##
## Up and down go through the rows, top to bottom, and round. Left and right go along a row that has more than one
## place, such as Quit, Credits, and Start. On a row with one place, left and right change its value.
##
## The order for player 1 of this machine:
## 1. The game mode, the rule for how a match ends, and its count, at the top. Only player 1 changes them.
## 2. Their own card, top to bottom: level vote, ship, colour, controller, layout, Customize, handicap, and Ready.
## 3. The Bots card and the Hazards card. They are settings for everyone, so only player 1 goes there.
## 4. Quit, Credits, and Start, at the bottom.
## The other players go through their own card, then the bottom row. The Join locally, Host online, and Join online
## cards are not places: they only show what to do, or what is coming.

## The rows of a player's card, top to bottom.
const CARD: Array[String] = ["vote", "ship", "colour", "device", "layout", "customize", "handicap", "ready"]
const BOTTOM: Array[String] = ["quit", "credits", "start"]


## The rows that a player goes through, top to bottom. Each row is a list of places.
static func rows(lobby: Lobby, id: int) -> Array:
	var out: Array = []
	var player := lobby.find(id)
	if player == null or not player.on_this_machine:
		return out
	var shared := lobby.can_change_shared(id)
	if shared:
		out.append(["mode"])
		out.append(["rule"])
		if lobby.rule != "none":
			out.append(["count"])
	for place in CARD:
		# Only the keyboard player can change their controller: a controller player keeps theirs.
		if place != "device" or player.keyboard:
			out.append([place])
	if shared:
		for i in lobby.bots.size():
			out.append(["bot_%d" % i])
		out.append(["bots_add", "bots_remove"])
		out.append(["hazards"])
	out.append(BOTTOM.duplicate())
	return out


## Every place of a player, in order.
static func places(lobby: Lobby, id: int) -> Array[String]:
	var out: Array[String] = []
	for row: Array in rows(lobby, id):
		out.append_array(row)
	return out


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
## limit, or a bot's row when the bot goes. Then the player goes to the nearest place that is still there.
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
