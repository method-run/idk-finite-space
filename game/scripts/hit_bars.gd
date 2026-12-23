class_name HitBars
extends Control
## Tiny health bars under the bodies that a player hit lately: ships, bots, and drones. A bar shows for TIME seconds
## after the last hit, and fades in its last half second. Each player's HUD shows the bars of their own hits on their
## own screen: see Hud. In a top-down level, the shared view shows the bars of every player's hits: see TopDownView.
## The caller says where each bar goes, as the body shows on its screen.

## How long a bar shows after the last hit, in seconds. It fades in the last FADE seconds.
const TIME := 2.0
const FADE := 0.5
const SIZE := Vector2(40.0, 4.0)
## How far under the bottom edge of the body the bar is, in pixels.
const DROP := 6.0
## The bar's back. The HUD's own health bar uses it too.
const BACK := Color(0.0, 0.0, 0.0, 0.55)

## The bodies hit lately, and the seconds left to show each one's bar.
var _hits := {}
var _bars: Array[ColorRect] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## A player hit body: its bar shows for TIME seconds from now.
func note_hit(body: Body) -> void:
	_hits[body] = TIME


## Counts down the time of each bar, and puts each bar where its body shows. top_middle_of(body) gives the middle of
## the top edge of the body's bar, on the screen, or null when the body does not show there. A bar goes away when its
## time is up, or when its body is destroyed.
func show_bars(delta: float, top_middle_of: Callable) -> void:
	var shown := 0
	for body: Body in _hits.keys():
		_hits[body] -= delta
		if _hits[body] <= 0.0 or not is_instance_valid(body) or not body.alive:
			_hits.erase(body)
			continue
		var at: Variant = top_middle_of.call(body)
		if at == null:
			continue
		var bar := _bar(shown)
		shown += 1
		var fill: ColorRect = bar.get_child(0)
		bar.position = (at as Vector2) - Vector2(SIZE.x / 2.0, 0.0)
		bar.modulate.a = clampf(_hits[body] / FADE, 0.0, 1.0)
		fill.size = Vector2(SIZE.x * clampf(body.health, 0.0, 1.0), SIZE.y)
		fill.color = body.colour
		bar.visible = true
	for i in range(shown, _bars.size()):
		_bars[i].visible = false


## The bar with this number, made when it is needed: a dark back, with a fill of the body's colour as long as its
## share of health.
func _bar(index: int) -> ColorRect:
	while _bars.size() <= index:
		var bar := ColorRect.new()
		bar.color = BACK
		bar.size = SIZE
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fill := ColorRect.new()
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_child(fill)
		add_child(bar)
		_bars.append(bar)
	return _bars[index]
