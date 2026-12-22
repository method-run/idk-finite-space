class_name Hud
extends CanvasLayer
## One player's HUD: the power ring and the aim marks, a red flash when they are hit, and in the outer corner of their screen,
## their health bar, their kills, and a short status. The controls help is in the player's menu.
##
## When the player hits a ship or a drone, a tiny health bar shows under it on this player's screen for a moment.

const MARGIN := 16.0
const HEALTH_SIZE := Vector2(180.0, 10.0)
## How long a hit bar shows under a ship that this player hit, in seconds. It fades in the last half second.
const HIT_BAR_TIME := 2.0
const HIT_BAR_SIZE := Vector2(40.0, 4.0)
## How far under the bottom edge of the ship the hit bar is, in pixels.
const HIT_BAR_DROP := 6.0
const BAR_BACK := Color(0.0, 0.0, 0.0, 0.55)

## True while this player sees the world in a mirror. See Ship.mirrored.
var mirrored := false
## The glow on the edges of the screen that shows where sounds come from.
var aura := Aura.new()
var _red_flash := ColorRect.new()
var _corner := VBoxContainer.new()
## The power ring, the further rings, and the dot where a shot ends.
var reticle := Reticle.new()
## The mark around the target that the player locks on. See show_lock().
var lock_marker := LockMarker.new()
var _health_back := ColorRect.new()
var _health_fill := ColorRect.new()
var _counts := Label.new()
## The status, and how to open the menu. It names a controller's buttons with their icons: see IconText.
var _status := IconText.new()
## Online: a mark in the corner while this player's connection is slow. See show_slow().
var _slow := Label.new()
## The bodies that this player hit lately, and the seconds left to show each one's bar.
var _hits := {}
var _hit_bars: Array[ColorRect] = []
var _corner_preset := Control.PRESET_TOP_LEFT
## True on a screen that every player shares. See share_screen().
var _shared := false


func _ready() -> void:
	add_child(aura)
	_red_flash.color = Color(1.0, 0.0, 0.0, 0.0)
	_red_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_red_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_red_flash)

	add_child(reticle)
	add_child(lock_marker)
	# show_aim() moves the power ring onto the line that shots fly, every frame.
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
	_status.add_theme_font_size_override("normal_font_size", 13)
	_status.add_theme_color_override("default_color", Color(0.75, 0.78, 0.85))
	_corner.add_child(_status)
	_slow.text = "▲ Slow connection"
	_slow.add_theme_font_size_override("font_size", 16)
	_slow.add_theme_color_override("font_color", Color(1.0, 0.6, 0.15))
	_slow.add_theme_color_override("font_outline_color", Color.BLACK)
	_slow.add_theme_constant_override("outline_size", 4)
	_slow.visible = false
	_corner.add_child(_slow)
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
	for label in [_counts, _status, _slow]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	_health_back.size_flags_horizontal = Control.SIZE_SHRINK_END if right else Control.SIZE_SHRINK_BEGIN
	# The health bar is nearest the corner: at the top in a top corner, at the bottom in a bottom corner.
	_corner.move_child(_health_back, _corner.get_child_count() - 1 if bottom else 0)
	_corner.move_child(_status, 0 if bottom else _corner.get_child_count() - 1)


## On a screen that every player shares, in a top-down level, the HUD shows only its corner: the health bar, the counts,
## and the status. The power ring is around the ship in the shared view: see TopDownView. A red flash or a sound's blob
## over one part of the shared screen would cover other players' ships, so they do not show.
func share_screen() -> void:
	_shared = true
	aura.visible = false
	reticle.visible = false
	_red_flash.visible = false


## Online: shows the slow connection mark while the player's connection is slow, so that they see when it gets bad and
## when it gets better.
func show_slow(slow: bool) -> void:
	_slow.visible = slow


## Shows the player's health, kills, and status, and how to open their menu.
## rule_text is the player's count toward the win, such as "Lives 2 of 3". See Match.status().
func show_status(player: Ship, seat: Seat, where: String, rule_text := "") -> void:
	var colour := player.colour
	_health_fill.color = colour
	_health_fill.size = Vector2(HEALTH_SIZE.x * clampf(player.health, 0.0, 1.0) if player.alive else 0.0, HEALTH_SIZE.y)
	reticle.show_ship(player)
	reticle.visible = player.alive and not _shared
	_counts.add_theme_color_override("font_color", colour)
	_counts.text = "Kills %d    Drones %d" % [seat.kills, seat.drones]
	if rule_text != "":
		_counts.text += "    " + rule_text
	var lines: Array[String] = []
	if not player.alive:
		lines.append("Out of lives" if player.respawn_in() == INF else "Destroyed. Back in %d" % ceili(player.respawn_in()))
	lines.append(where)
	if seat.with_keyboard:
		lines.append("Esc: menu and controls")
		lines.append("More players: press {bottom} on another controller")
	elif seat.device >= 0:
		lines.append("{start_button} menu and controls")
	else:
		lines.append("Press any button or key to fly")
	_status.show_words("\n".join(lines))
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
		var bottom := _on_screen(camera, at - camera.global_basis.y * body.radius)
		bar.position = Vector2(_on_screen(camera, at).x - HIT_BAR_SIZE.x / 2.0, bottom.y + HIT_BAR_DROP)
		bar.modulate.a = clampf(_hits[body] / 0.5, 0.0, 1.0)
		fill.size = Vector2(HIT_BAR_SIZE.x * clampf(body.health, 0.0, 1.0), HIT_BAR_SIZE.y)
		fill.color = body.colour
		bar.visible = true
	for i in range(shown, _hit_bars.size()):
		_hit_bars[i].visible = false


## Puts the lock mark around target, where it shows on screen, bent like everything else around the player's ship
## at centre. Returns false when the target is behind the camera or off the screen, so that the lock ends. With no
## target, it hides the mark and returns true.
func show_lock(camera: Camera3D, centre: Vector3, curve: float, target: Body, colour: Color) -> bool:
	if target == null or camera == null:
		lock_marker.visible = false
		return true
	var at := Space.bend(target.position, centre, curve)
	if camera.is_position_behind(at):
		lock_marker.visible = false
		return false
	var middle := _on_screen(camera, at)
	if not get_viewport().get_visible_rect().has_point(middle):
		lock_marker.visible = false
		return false
	var edge := _on_screen(camera, at + camera.global_basis.x * target.radius)
	lock_marker.radius = clampf(middle.distance_to(edge) * LockMarker.AROUND, LockMarker.LEAST_RADIUS, LockMarker.MOST_RADIUS)
	lock_marker.position = middle
	lock_marker.colour = colour
	lock_marker.visible = true
	lock_marker.queue_redraw()
	return true


## Shows the dot where a shot at full range ends. In the curved view, it puts the power ring on the line that shots
## fly, Reticle.AIM_DISTANCES[0] metres out, and a thinner ring further out. The line is bent like everything else,
## so the rings and the dot show how shots curve. In the flat view, the power ring goes around the dot, and the
## thinner ring fades out.
## shown is false in the outside view, where the power ring stays in the middle.
## The power ring, and the marks along the line that shots fly. reach is how far a shot flies before it stops on
## something: the dot goes there, on what it would hit, and the rings past it are hidden.
func show_aim(camera: Camera3D, ship: Ship, curve: float, shown: bool, tracking := false, reach := INF) -> void:
	reticle.ring_scale = Reticle.TRACKING_RING_SCALE if tracking else 1.0
	if not shown or camera == null:
		_place_reticle(_screen_middle())
		reticle.aim_offsets = []
		reticle.dot_offset = null
		return
	var points: Array = []
	var distances: Array[float] = Reticle.AIM_DISTANCES.duplicate()
	distances.append(minf(ship.shot_range, reach))
	for i in distances.size():
		var distance := distances[i]
		# The power ring always shows. A further ring past what the shot hits is hidden.
		if i > 0 and i < distances.size() - 1 and distance > reach:
			points.append(null)
			continue
		# Along the shot's own line, not in the nearest copy: a shot that goes past half a loop ends in the copy ahead.
		var at := Space.bend_way(ship.forward() * distance, ship.position, curve)
		points.append(null if camera.is_position_behind(at) else _on_screen(camera, at))
	var end: Variant = points.pop_back()
	var near: Variant = points[0]
	var ring_at: Vector2 = near if near != null else _screen_middle()
	# In the flat view, shots fly straight, so the power ring goes around the dot.
	if end != null:
		ring_at = (end as Vector2).lerp(ring_at, curve)
	_place_reticle(ring_at)
	var offsets: Array = []
	for i in range(1, points.size()):
		offsets.append(null if points[i] == null else points[i] - reticle.position)
	reticle.aim_offsets = offsets
	reticle.aim_shown = curve
	reticle.dot_offset = null if end == null else end - reticle.position
	reticle.queue_redraw()


## Where a point shows on the screen. In a mirrored view, the picture is flipped left to right, and the HUD is not,
## so the point moves to the other side.
func _on_screen(camera: Camera3D, at: Vector3) -> Vector2:
	var on_screen := camera.unproject_position(at)
	if mirrored:
		on_screen.x = get_viewport().get_visible_rect().size.x - on_screen.x
	return on_screen


func _screen_middle() -> Vector2:
	return get_viewport().get_visible_rect().size / 2.0


## Puts the power ring with its middle at a point on the screen.
func _place_reticle(at: Vector2) -> void:
	reticle.position = at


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
