class_name StartLayout
extends RefCounted
## Where each part of the start screen goes, for a size of the screen and a number of players. See Intro.
##
## The title is at the top left, the game mode and the game length at the top in the middle, and the level at the top
## right. The player cards fill the left part. The side cards stand in two columns on the right: Join locally, Host
## online, and Join online in the first, and Bots and Hazards in the second. Quit, Credits, and Start are at the bottom.
##
## With 1 player, one big card. With 2, two cards side by side. With 3 or 4, a grid of 2 by 2. The side cards keep
## their columns, so they do not move as players join.
##
## Customize needs room for the picture of the controller. So in the grid, a card that customizes takes the whole
## height of its column, and the other card of that column becomes a strip at its end: see StartCard.compact.
##
## Every size on the start screen is in layout units. The screen is 1280 by 720 units, or wider or taller to match the
## shape of the window. Godot stretches the units to fill the window, as it does for the HUD: see display/window/stretch
## in project.godot (canvas_items, expand). So every word and line grows and shrinks with the window, and a window of
## another shape gets a layout of its own. Nothing on the start screen reads the window's size in pixels, and no size
## of words depends on what the words say, so a press never changes a size.

const MARGIN := 24.0
const GAP := 12.0
## The height of the band at the top, for the title, the game mode, and the level.
const TOP := 92.0
## The height of the band at the bottom, for Quit, Credits, and Start.
const BOTTOM := 62.0
## How wide each column of side cards is.
const SIDE_WIDTH := 232.0
## The side cards in each column, top to bottom, each with its share of the column's height. Host online is the
## tallest: a host by address shows whether it lists the game on this network, and where friends on this network and on
## the internet join.
const FIRST_COLUMN := [["join_here", 0.19], ["host", 0.46], ["join", 0.35]]
const SECOND_COLUMN := [["bots", 0.58], ["hazards", 0.42]]
const BUTTON_HEIGHT := 40.0
const QUIT_WIDTH := 130.0
const CREDITS_WIDTH := 220.0
const START_WIDTH := 170.0
## The height of a card that is a strip.
const STRIP := 46.0


## The rect of each part, by name: "cards" (an Array of Rect2, in player order), "title", "mode", "length", "level",
## each side card ("join_here", "host", "join", "bots", "hazards"), and the buttons ("quit", "credits", "start").
## customizing has true for each card, in player order, that customizes.
static func of(size: Vector2, players: int, customizing: Array = []) -> Dictionary:
	var out := {}
	var middle := Rect2(MARGIN, TOP, size.x - 2.0 * MARGIN, size.y - TOP - BOTTOM)
	var second := Rect2(middle.end.x - SIDE_WIDTH, middle.position.y, SIDE_WIDTH, middle.size.y)
	var first := Rect2(second.position.x - GAP - SIDE_WIDTH, middle.position.y, SIDE_WIDTH, middle.size.y)
	var area := Rect2(middle.position, Vector2(first.position.x - GAP - middle.position.x, middle.size.y))
	out["area"] = area
	out["cards"] = cards(area, players, customizing)
	_column(out, first, FIRST_COLUMN)
	_column(out, second, SECOND_COLUMN)
	out["title"] = Rect2(MARGIN, 12.0, 300.0, 56.0)
	var top_width := 560.0
	out["mode"] = Rect2((size.x - top_width) / 2.0, 10.0, top_width, 32.0)
	out["length"] = Rect2((size.x - top_width) / 2.0, 46.0, top_width, 32.0)
	out["level"] = Rect2(size.x - MARGIN - 300.0, 10.0, 300.0, 68.0)
	var button_y := size.y - BOTTOM + (BOTTOM - BUTTON_HEIGHT) / 2.0
	out["quit"] = Rect2(MARGIN, button_y, QUIT_WIDTH, BUTTON_HEIGHT)
	out["credits"] = Rect2((size.x - CREDITS_WIDTH) / 2.0, button_y, CREDITS_WIDTH, BUTTON_HEIGHT)
	out["start"] = Rect2(size.x - MARGIN - START_WIDTH, button_y, START_WIDTH, BUTTON_HEIGHT)
	return out


## The player cards in an area: the whole area for 1, two side by side for 2, and a grid of 2 by 2 for 3 or 4, in the
## order top left, top right, bottom left, bottom right. In the grid, a card that customizes takes its column, and the
## other card of the column is a strip. When both cards of a column customize, each keeps its half.
static func cards(area: Rect2, count: int, customizing: Array = []) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var half := Vector2((area.size.x - GAP) / 2.0, (area.size.y - GAP) / 2.0)
	match clampi(count, 1, Screens.MOST_PLAYERS):
		1:
			out.append(area)
		2:
			out.append(Rect2(area.position, Vector2(half.x, area.size.y)))
			out.append(Rect2(area.position + Vector2(half.x + GAP, 0.0), Vector2(half.x, area.size.y)))
		_:
			for i in count:
				out.append(Rect2(area.position + Vector2(i % 2, i / 2) * (half + Vector2.ONE * GAP), half))
			for column in 2:
				_share_column(out, area, column, column + 2, customizing)
	return out


## True when a card's rect is a strip.
static func is_strip(rect: Rect2) -> bool:
	return rect.size.y <= STRIP + 0.5


## Gives the whole column to its card that customizes, when only one of its cards does.
static func _share_column(out: Array[Rect2], area: Rect2, top: int, bottom: int, customizing: Array) -> void:
	var top_on: bool = top < customizing.size() and customizing[top]
	var bottom_on: bool = bottom < out.size() and bottom < customizing.size() and customizing[bottom]
	if top_on == bottom_on:
		return
	var whole := Rect2(out[top].position.x, area.position.y, out[top].size.x, area.size.y)
	if bottom >= out.size():
		out[top] = whole
	elif top_on:
		out[top] = Rect2(whole.position, Vector2(whole.size.x, whole.size.y - STRIP - GAP))
		out[bottom] = Rect2(whole.position.x, whole.end.y - STRIP, whole.size.x, STRIP)
	else:
		out[top] = Rect2(whole.position, Vector2(whole.size.x, STRIP))
		out[bottom] = Rect2(whole.position.x, whole.position.y + STRIP + GAP, whole.size.x, whole.size.y - STRIP - GAP)


## Puts side cards one above the other in a column, each with its share of the height, and gaps between them.
static func _column(out: Dictionary, column: Rect2, cards_in_column: Array) -> void:
	var room := column.size.y - GAP * (cards_in_column.size() - 1)
	var y := column.position.y
	for entry: Array in cards_in_column:
		var height: float = room * entry[1]
		out[entry[0]] = Rect2(column.position.x, y, column.size.x, height)
		y += height + GAP
