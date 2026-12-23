class_name StripView
extends TopDownView
## The one view of a strip level, which every player shares: the strip, shown as diagonal bands with void between
## them. See Strip.
##
## A camera straight above the strip draws all of it, flat, into a picture of its own, with the copies just past each of
## its edges, as the Arena draws its copies. So what crosses the strip's side edge shows at both side edges. Then the
## view lays that picture down as bands, turned to run down and to the right, once for each copy of the screen's loop
## that shows. Each band shows only the strip, so nothing draws into the void.
##
## The players' marks, such as their numbers, show over the bands, in this view's own pixels.

## How far past the strip's edges the strip's picture reaches, in metres. The view lays down only the strip itself; the
## margin keeps the picture's edge pixels out of the bands, so that the bands meet without seams.
const MARGIN := 2.0
## The strip's picture has this many pixels for each pixel of the screen, so that it stays sharp when turned.
const OVERSAMPLE := 1.25
## The void between the bands: a dim violet with darker stripes across it, so that it looks unlike the dark floor of
## the strip, and a player sees at once where the strip ends.
const VOID_COLOUR := Color(0.09, 0.06, 0.13)
const VOID_STRIPE_COLOUR := Color(0.035, 0.02, 0.055)
## How far apart the void's stripes are, and how wide each is, in pixels.
const VOID_STRIPE_SPACING := 14.0
const VOID_STRIPE_WIDTH := 6.0
## The lines along the bands' edges.
const BAND_EDGE_COLOUR := Color(0.6, 0.72, 0.95, 0.8)
const BAND_EDGE_WIDTH := 2.0

## The strip's own picture, and what lays it down as bands.
var _strip_viewport := SubViewport.new()
var _bands := Node2D.new()
## Pixels of this view for a metre of the plane, and the middle of this view, in its pixels.
var _scale := 1.0
var _middle := Vector2.ZERO


func _init(ribbon_drawing: Node3D) -> void:
	super(ribbon_drawing)
	_viewport.remove_child(camera)
	_strip_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_strip_viewport.add_child(camera)
	_viewport.add_child(_strip_viewport)
	camera.current = true
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = Strip.WIDTH + 2.0 * MARGIN
	_viewport.disable_3d = true
	_bands.draw.connect(_draw_bands)
	_viewport.add_child(_bands)
	_viewport.move_child(_bands, 0)


## Puts the view in a rect of the screen. One screen's loop fits in it, and the copies of the loop fill the rest.
func place(rect: Rect2) -> void:
	Screens.place_sharp(self, _viewport, rect)
	var shown := rect.size
	_scale = minf(shown.x / Strip.SCREEN.x, shown.y / Strip.SCREEN.y) if shown.x > 0.0 and shown.y > 0.0 else 1.0
	_middle = shown / 2.0
	var pixels := _scale * Screens.pixel_scale(self) * OVERSAMPLE
	_strip_viewport.size = Vector2i((Vector2(Strip.length(), Strip.WIDTH) + Vector2.ONE * 2.0 * MARGIN) * pixels)
	_bands.queue_redraw()


func hear_in_3d(on: bool) -> void:
	_strip_viewport.audio_listener_enable_3d = on


## Where a point on the plane shows in this view: in its copy of the screen's loop that is on the screen.
func on_view(point: Vector3) -> Vector2:
	return _middle + Strip.nearest_on_screen(Strip.to_screen(point)) * _scale


func pixels_per_metre() -> float:
	return _scale


## The way on this view from one point of the plane to another, by the nearest copy, as the players see them.
func screen_offset(from: Vector3, to: Vector3) -> Vector2:
	return Strip.nearest_on_screen(Strip.to_screen(to) - Strip.to_screen(from)) * _scale


## The point on the strip under the mouse pointer, or null when the pointer is over the void or off this view.
func point_under_mouse() -> Variant:
	var at: Variant = _mouse_on_view()
	if at == null:
		return null
	return strip_point_at(at)


## The point on the strip that shows at a point of this view, or null over the void.
func strip_point_at(on_view_at: Vector2) -> Variant:
	var on_screen := (on_view_at - _middle) / _scale
	for step in Strip.copies_in(_viewport.get_visible_rect().size / _scale):
		var on_plane := Strip.from_screen(on_screen - step)
		if absf(on_plane.z) <= Strip.WIDTH / 2.0 and absf(on_plane.x) <= Strip.length() / 2.0:
			return Space.wrap(on_plane)
	return null


## The way to the mouse pointer from a point on the plane, on the screen: to the pointer from the nearest copy of the
## point, so that the ship points at the pointer as the player sees them, over the void too.
func way_to_mouse(from: Vector3) -> Variant:
	var at: Variant = _mouse_on_view()
	if at == null:
		return null
	var pointer := ((at as Vector2) - _middle) / _scale
	return Strip.from_screen(Strip.nearest_on_screen(pointer - Strip.to_screen(from)))


## Where the mouse pointer is, in this view's pixels, or null when it is not over this view.
func _mouse_on_view() -> Variant:
	if not is_inside_tree():
		return null
	var at := get_viewport().get_mouse_position() - get_global_rect().position
	var visible := _viewport.get_visible_rect().size
	var on_view_at := at * Vector2(visible) / (size * scale)
	if not Rect2(Vector2.ZERO, visible).has_point(on_view_at):
		return null
	return on_view_at


## The void with its stripes, then a band for each copy of the strip that shows, with a line along each of its edges.
func _draw_bands() -> void:
	var shown := _viewport.get_visible_rect().size
	_bands.draw_rect(Rect2(Vector2.ZERO, shown), VOID_COLOUR)
	_draw_void_stripes(shown)
	var picture := _strip_viewport.get_texture()
	var pixels := Vector2(_strip_viewport.size) / (Vector2(Strip.length(), Strip.WIDTH) + Vector2.ONE * 2.0 * MARGIN)
	var source := Rect2(Vector2.ONE * MARGIN * pixels, Vector2(Strip.length(), Strip.WIDTH) * pixels)
	var half := Vector2(Strip.length(), Strip.WIDTH) / 2.0 * _scale
	for step in Strip.copies_in(shown / _scale):
		_bands.draw_set_transform(_middle + step * _scale, Strip.angle())
		_bands.draw_texture_rect_region(picture, Rect2(-half, half * 2.0), source)
		for side: float in [-1.0, 1.0]:
			_bands.draw_line(Vector2(-half.x, side * half.y), Vector2(half.x, side * half.y), BAND_EDGE_COLOUR, BAND_EDGE_WIDTH, true)
	_bands.draw_set_transform(Vector2.ZERO)


## Stripes across the whole view, at right angles to the bands. The bands then cover them, so they show only in the
## void.
func _draw_void_stripes(shown: Vector2) -> void:
	var reach := shown.length() / 2.0
	_bands.draw_set_transform(shown / 2.0, Strip.angle() + PI / 2.0)
	var y := -reach
	while y < reach:
		_bands.draw_line(Vector2(-reach, y), Vector2(reach, y), VOID_STRIPE_COLOUR, VOID_STRIPE_WIDTH)
		y += VOID_STRIPE_SPACING
	_bands.draw_set_transform(Vector2.ZERO)
