class_name Screens
extends RefCounted
## Where each player's screen goes, and where the minimap goes, for 1 to 4 players.
##
## 1 player: the whole screen, and the minimap in the bottom right corner.
## 2 players: side by side, with the minimap at the bottom end of the border,
## or stacked, with the minimap at the right end of the border.
## 3 players: four quarters, with a big minimap in the empty quarter.
## 4 players: four quarters, with the minimap where the borders cross.

const MOST_PLAYERS := 4
## The width of the border between screens, in pixels.
const BORDER := 2.0
## The space between the minimap and the edge of the screen, in pixels.
const MARGIN := 16.0


## How many pixels on the screen one pixel of the layout takes. The layout is 1280 by 720 or more, and the game
## stretches it to fill the window, so a bigger window shows bigger text and menus. See project.godot.
static func pixel_scale(node: Node) -> float:
	var window := node.get_window()
	var laid_out := window.get_visible_rect().size
	if laid_out.x <= 0.0 or window.size.x <= 0:
		return 1.0
	return float(window.size.x) / laid_out.x


## Puts a 3D picture in a rect of the layout, drawn at the screen's full resolution so that it stays sharp. What is
## drawn in 2D inside it, such as a player's HUD and menu, keeps the layout's size, so it scales as the rest does.
static func place_sharp(container: SubViewportContainer, viewport: SubViewport, rect: Rect2) -> void:
	var factor := pixel_scale(container)
	container.custom_minimum_size = Vector2.ZERO
	container.position = rect.position
	container.scale = Vector2.ONE / factor
	container.size = rect.size * factor
	viewport.size_2d_override = Vector2i(rect.size.round())
	viewport.size_2d_override_stretch = true


## The part of the whole screen for each player, in player order.
## With 3 or 4 players: top left, top right, bottom left, bottom right.
static func rects(count: int, side_by_side: bool, whole: Vector2) -> Array[Rect2]:
	var half := whole / 2.0
	var found: Array[Rect2] = []
	match clampi(count, 1, MOST_PLAYERS):
		1:
			found.append(Rect2(Vector2.ZERO, whole))
		2:
			if side_by_side:
				found.append(Rect2(0.0, 0.0, half.x, whole.y))
				found.append(Rect2(half.x, 0.0, half.x, whole.y))
			else:
				found.append(Rect2(0.0, 0.0, whole.x, half.y))
				found.append(Rect2(0.0, half.y, whole.x, half.y))
		_:
			for i in count:
				found.append(Rect2(Vector2(i % 2, i / 2) * half, half))
	for i in found.size():
		found[i] = _inside_border(found[i], whole)
	return found


## Where the minimap goes, at the size it has when it is small.
## With 3 players, it fills the empty quarter instead.
static func minimap_rect(count: int, side_by_side: bool, whole: Vector2, small: Vector2) -> Rect2:
	var half := whole / 2.0
	match clampi(count, 1, MOST_PLAYERS):
		1:
			return Rect2(whole - small - Vector2.ONE * MARGIN, small)
		2:
			if side_by_side:
				return Rect2(Vector2(half.x - small.x / 2.0, whole.y - small.y - MARGIN), small)
			return Rect2(Vector2(whole.x - small.x - MARGIN, half.y - small.y / 2.0), small)
		3:
			return Rect2(half, half).grow(-MARGIN)
		_:
			return Rect2(half - small / 2.0, small)


## Takes half the border off each side of the rect that touches another screen.
static func _inside_border(rect: Rect2, whole: Vector2) -> Rect2:
	var cut := BORDER / 2.0
	var left := cut if rect.position.x > 0.0 else 0.0
	var top := cut if rect.position.y > 0.0 else 0.0
	var right := cut if rect.end.x < whole.x else 0.0
	var bottom := cut if rect.end.y < whole.y else 0.0
	return rect.grow_individual(-left, -top, -right, -bottom)


## The corner of a player's screen for their health bar: the corner furthest from the centre of the whole screen.
## When two corners are as far, the top one, or with 2 stacked players, the left one.
static func health_corner(count: int, side_by_side: bool, player: int) -> Control.LayoutPreset:
	match clampi(count, 1, MOST_PLAYERS):
		1:
			return Control.PRESET_TOP_LEFT
		2:
			if side_by_side:
				return Control.PRESET_TOP_LEFT if player == 0 else Control.PRESET_TOP_RIGHT
			return Control.PRESET_TOP_LEFT if player == 0 else Control.PRESET_BOTTOM_LEFT
		_:
			return [Control.PRESET_TOP_LEFT, Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT][player]
