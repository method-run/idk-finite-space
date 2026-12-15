class_name Hud
extends CanvasLayer
## One player's HUD: the crosshair, a red flash when they are hit, and in the outer corner of their screen,
## their health bar, their kills, and a short status. The controls help is in the player's menu.
##
## When the player hits a ship or a drone, a tiny health bar shows under it on this player's screen for a moment.

const KEYBOARD_HELP := """Keyboard: W A S D move, Space up, Shift down, Q E roll
  click to turn with the mouse, click or F to fire, right-click or Ctrl for the afterburner, Z X colour
  C changes the view, F1 changes the controller layout, Esc menu"""

const MARGIN := 16.0
const HEALTH_SIZE := Vector2(180.0, 10.0)
## How long a hit bar shows under a ship that this player hit, in seconds. It fades in the last half second.
const HIT_BAR_TIME := 2.0
const HIT_BAR_SIZE := Vector2(40.0, 4.0)
## How far under the bottom edge of the ship the hit bar is, in pixels.
const HIT_BAR_DROP := 6.0
const BAR_BACK := Color(0.0, 0.0, 0.0, 0.55)

## The glow on the edges of the screen that shows where sounds come from.
var aura := Aura.new()
var _red_flash := ColorRect.new()
var _corner := VBoxContainer.new()
## The rings around the crosshair: the shield, and the afterburner's power.
var reticle := Reticle.new()
## The crosshair, in the colour of the ship's energy, so that the player always sees that colour.
var _crosshair := Label.new()
var _health_back := ColorRect.new()
var _health_fill := ColorRect.new()
var _counts := Label.new()
var _status := Label.new()
## The bodies that this player hit lately, and the seconds left to show each one's bar.
var _hits := {}
var _hit_bars: Array[ColorRect] = []
var _corner_preset := Control.PRESET_TOP_LEFT


func _ready() -> void:
	add_child(aura)
	_red_flash.color = Color(1.0, 0.0, 0.0, 0.0)
	_red_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_red_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_red_flash)

	_crosshair.text = "+"
	add_child(_crosshair)
	add_child(reticle)
	# show_aim() moves the power ring and the crosshair onto the line that shots fly, every step.
	_place_reticle(_screen_middle())

	_corner.add_theme_constant_override("separation", 4)
	_corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_corner)
	_health_back.color = BAR_BACK
	_health_back.custom_minimum_size = HEALTH_SIZE
	_health_back.add_child(_health_fill)
	_corner.add_child(_health_back)
	_counts.add_theme_font_size_override("font_size", 18)
	_corner.add_child(_counts)
	_status.add_theme_font_size_override("font_size", 13)
	_status.add_theme_color_override("font_color", Color(0.75, 0.78, 0.85))
	_corner.add_child(_status)
	set_corner(_corner_preset)


## Puts the health bar, kills, and status in one corner of the player's screen. See Screens.health_corner().
func set_corner(corner: Control.LayoutPreset) -> void:
	_corner_preset = corner
	if not is_node_ready():
		return  # _ready() puts it in the corner
	var right := corner == Control.PRESET_TOP_RIGHT or corner == Control.PRESET_BOTTOM_RIGHT
	var bottom := corner == Control.PRESET_BOTTOM_LEFT or corner == Control.PRESET_BOTTOM_RIGHT
	_corner.set_anchors_and_offsets_preset(corner, Control.PRESET_MODE_MINSIZE, int(MARGIN))
	_corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN if right else Control.GROW_DIRECTION_END
	_corner.grow_vertical = Control.GROW_DIRECTION_BEGIN if bottom else Control.GROW_DIRECTION_END
	_corner.alignment = BoxContainer.ALIGNMENT_END if bottom else BoxContainer.ALIGNMENT_BEGIN
	for label: Label in [_counts, _status]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	_health_back.size_flags_horizontal = Control.SIZE_SHRINK_END if right else Control.SIZE_SHRINK_BEGIN
	# The health bar is nearest the corner: at the top in a top corner, at the bottom in a bottom corner.
	_corner.move_child(_health_back, _corner.get_child_count() - 1 if bottom else 0)
	_corner.move_child(_status, 0 if bottom else _corner.get_child_count() - 1)


## Shows the player's health, kills, and status, and how to open their menu.
func show_status(player: Ship, seat: Seat, where: String) -> void:
	var colour := player.colour
	_health_fill.color = colour
	_health_fill.size = Vector2(HEALTH_SIZE.x * clampf(player.health, 0.0, 1.0) if player.alive else 0.0, HEALTH_SIZE.y)
	reticle.show_ship(player)
	_crosshair.add_theme_color_override("font_color", player.shot_colour)
	reticle.visible = player.alive
	_counts.add_theme_color_override("font_color", colour)
	_counts.text = "Kills %d    Drones %d" % [seat.kills, seat.drones]
	var lines: Array[String] = []
	if not player.alive:
		lines.append("Destroyed. Back in %d" % ceili(player.respawn_in()))
	lines.append(where)
	if seat.with_keyboard:
		lines.append("Esc or Start: menu and controls")
		if seat.device < 0:
			lines.append("Press any button on a controller to fly with it")
		lines.append("More players: press A on another controller")
	else:
		lines.append("Start: menu and controls")
	_status.text = "\n".join(lines)
	_red_flash.color.a = player.hit_glow * 0.25


## This player hit body: its health shows under it for a moment.
func note_hit(body: Body) -> void:
	_hits[body] = HIT_BAR_TIME


## Moves the hit bars under the bodies that this player hit, on their screen.
## The bodies are drawn bent around the player's ship, so their place on screen comes from Space.bend().
func show_hit_bars(delta: float, camera: Camera3D, centre: Vector3, curve: float) -> void:
	var shown := 0
	for body: Body in _hits.keys():
		_hits[body] -= delta
		if _hits[body] <= 0.0 or not is_instance_valid(body) or not body.alive:
			_hits.erase(body)
			continue
		var at := Space.bend(body.position, centre, curve)
		if camera.is_position_behind(at):
			continue
		var bar := _hit_bar(shown)
		shown += 1
		var fill: ColorRect = bar.get_child(0)
		# Under the bottom edge of the body as it shows on screen, so that a big, near body does not cover its bar.
		var bottom := camera.unproject_position(at - camera.global_basis.y * body.radius)
		bar.position = Vector2(camera.unproject_position(at).x - HIT_BAR_SIZE.x / 2.0, bottom.y + HIT_BAR_DROP)
		bar.modulate.a = clampf(_hits[body] / 0.5, 0.0, 1.0)
		fill.size = Vector2(HIT_BAR_SIZE.x * clampf(body.health, 0.0, 1.0), HIT_BAR_SIZE.y)
		fill.color = body.colour
		bar.visible = true
	for i in range(shown, _hit_bars.size()):
		_hit_bars[i].visible = false


## Puts the power ring and the crosshair on the line that shots fly, Reticle.AIM_DISTANCES[0] metres out, and the
## further rings on the same line further out. The line is bent like everything else, so in the curved view the
## rings show how shots curve. In the cockpit view, the power ring is in the middle of the screen.
## shown is false in the outside view, where the rings stay in the middle.
func show_aim(camera: Camera3D, ship: Ship, curve: float, shown: bool, tracking := false) -> void:
	reticle.ring_scale = Reticle.TRACKING_RING_SCALE if tracking else 1.0
	if not shown or camera == null:
		_place_reticle(_screen_middle())
		reticle.aim_offsets = []
		return
	var points: Array = []
	for distance in Reticle.AIM_DISTANCES:
		var at := Space.bend(ship.position + ship.forward() * distance, ship.position, curve)
		points.append(null if camera.is_position_behind(at) else camera.unproject_position(at))
	var near: Variant = points[0]
	_place_reticle(near if near != null else _screen_middle())
	var offsets: Array = []
	for i in range(1, points.size()):
		offsets.append(null if points[i] == null else points[i] - reticle.position)
	reticle.aim_offsets = offsets
	reticle.queue_redraw()


func _screen_middle() -> Vector2:
	return get_viewport().get_visible_rect().size / 2.0


## Puts the power ring and the crosshair with their middles at a point on the screen.
func _place_reticle(at: Vector2) -> void:
	reticle.position = at
	_crosshair.position = at - _crosshair.size / 2.0


func _hit_bar(index: int) -> ColorRect:
	while _hit_bars.size() <= index:
		var bar := ColorRect.new()
		bar.color = BAR_BACK
		bar.size = HIT_BAR_SIZE
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_child(ColorRect.new())
		add_child(bar)
		_hit_bars.append(bar)
	return _hit_bars[index]
