class_name PlayerView
extends SubViewportContainer
## One player's part of the screen: their cameras, their HUD, and their own copies of everything.
##
## Each player's picture bends around their own ship. So each player has their own Images,
## on their own layers, and their cameras see only those layers.
## The world is shared: every view shows the same ships, drones, and bolts.

## Seconds to change between the curved view and the flat view.
const CURVE_CHANGE_TIME := 0.8

## The player that this view is for, from 0 to 3.
## The cockpit camera's field of view, in degrees, and how much wider it is while the afterburner burns.
const COCKPIT_FOV := 90.0
## How far the cockpit view shakes while the afterburner spools up, in radians.
const RUMBLE_SHAKE := 0.004
const AFTERBURNER_FOV := 12.0
## The tracking view: the camera follows close behind the ship, just above it, in metres times the ship's size.
## It looks at a point TRACKING_AIM_AHEAD metres in front of the ship, so the ship sits low in the picture.
const TRACKING_BACK := 4.5
const TRACKING_ABOVE := 3.0
const TRACKING_AIM_AHEAD := 10.0
## While the game is paused, a player whose menu is closed can turn the camera around their ship, at this distance,
## in metres times the ship's size. circle_turn is how far it has turned: pitch, then yaw, in radians.
const CIRCLE_DISTANCE := 8.0
var circling := false
var circle_turn := Vector2.ZERO
## The views that D-pad up goes through, in order: curved or flat, and cockpit or tracking.
## In open space there is no curve, so only the cockpit and tracking views take turns.
const VIEWS := [
	{"curved": true, "tracking": false},
	{"curved": true, "tracking": true},
	{"curved": false, "tracking": true},
	{"curved": false, "tracking": false},
]

var viewer := 0
var ship: Ship
var images: Images
var hud := Hud.new()
var menu := PlayerMenu.new()
## 1 is the curved view, 0 is the flat view. It moves toward curve_target.
var curve := 1.0
var curve_target := 1.0
## True in the tracking view: the camera follows above and behind the ship, which shows.
var tracking := false

var _viewport := SubViewport.new()
var _cockpit_camera := Camera3D.new()
var _outside_camera := Camera3D.new()
## The copies of this view's own ship.
var _own_ship_images: Images.Entry
## Mirrors this view's picture after its ship passes through the wormhole. See Ship.mirrored.
var _mirror := MirrorEffect.new()
var _compositor := Compositor.new()
## In the black hole level: a small camera at the place where this player comes out if they fall straight in, facing
## as they would. Its picture shows in the hole's shadow. See BlackHoleEffect.
var _hole: BlackHoleEffect
var _wormhole_viewport: SubViewport
var _wormhole_camera: Camera3D
## In a level inside rock: this view's own ball for each wormhole mouth, and a small camera at the other mouth of
## the nearest one. See see_mouths().
var _mouths: Array[Interior.Mouth] = []
var _mouth_balls: Array[MeshInstance3D] = []
var _mouth_viewport: SubViewport
var _mouth_camera: Camera3D


## Puts the view in a rect of the screen's layout. See Screens.place_sharp(). The menu learns where it is, for the
## mouse.
func place(rect: Rect2) -> void:
	Screens.place_sharp(self, _viewport, rect)
	menu.screen_position = rect.position


func _init(for_viewer: int, for_ship: Ship) -> void:
	viewer = for_viewer
	ship = for_ship
	images = Images.new(viewer)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_viewport)

	_cockpit_camera.fov = COCKPIT_FOV
	_cockpit_camera.far = 4000.0
	_cockpit_camera.cull_mask = Images.layer_of(viewer)
	_viewport.add_child(_cockpit_camera)
	_cockpit_camera.current = true

	_outside_camera.fov = 60.0
	_outside_camera.far = 40000.0
	_outside_camera.cull_mask = Images.layer_of(viewer) | Images.outside_layer_of(viewer)
	_viewport.add_child(_outside_camera)

	_viewport.add_child(hud)
	_viewport.add_child(menu)
	_compositor.compositor_effects = [_mirror]
	_cockpit_camera.compositor = _compositor
	_outside_camera.compositor = _compositor


## In a top-down level, every player shares one view: see TopDownView. Each player's own view then draws no 3D picture,
## only the player's HUD and menu, in their part of the screen, over the shared view.
func share_screen() -> void:
	_viewport.disable_3d = true
	_viewport.transparent_bg = true
	hud.share_screen()


## Starts to draw copies of source in this view. The view does not draw the nearest copy of its own ship
## in the cockpit, because the camera is inside it. See World._draw() for draw_distance and copy_reach.
func draw(source: Node3D, draw_distance := 0.0, copy_reach := -1) -> void:
	var entry := images.add(source, source == ship, draw_distance, copy_reach)
	if source == ship:
		_own_ship_images = entry
		entry.hide_nearest = not tracking


## Draws the black hole over this view: both cameras use its compositor.
## The size of the wormhole's picture, in pixels. Near the hole, the shadow fills most of the screen.
const WORMHOLE_PICTURE := 512

## Draws the black hole with these effects, before the mirror, and starts the wormhole's camera.
func see_black_hole(effects: Array[CompositorEffect]) -> void:
	var all := effects.duplicate()
	all.append(_mirror)
	_compositor.compositor_effects = all
	for effect in effects:
		if effect is BlackHoleEffect:
			_hole = effect
	_wormhole_viewport = SubViewport.new()
	_wormhole_viewport.size = Vector2i.ONE * WORMHOLE_PICTURE
	_wormhole_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_wormhole_camera = Camera3D.new()
	_wormhole_camera.fov = COCKPIT_FOV
	_wormhole_camera.far = 4000.0
	_wormhole_camera.cull_mask = Images.layer_of(viewer)
	_wormhole_viewport.add_child(_wormhole_camera)
	_wormhole_camera.current = true
	_viewport.add_child(_wormhole_viewport)


## A mouth's picture of the other end starts to show from this far from the mouth, in metres, and shows fully
## at MOUTH_SHOWS_FULLY. A ship passes through at Interior.MOUTH_RADIUS.
const MOUTH_STARTS_TO_SHOW := 60.0
const MOUTH_SHOWS_FULLY := 14.0
const MOUTH_LOOK := preload("res://shaders/wormhole_mouth.gdshader")


## Draws a ball for each wormhole mouth, for this view only. A ball is black, with a rim in its pair's colour. When
## this player comes near a mouth, a camera at the other mouth looks the way the player would come out, and the ball
## shows that picture. Only the nearest mouth's camera draws, and only when the player is near, to save its cost.
func see_mouths(mouths: Array[Interior.Mouth]) -> void:
	_mouths = mouths
	# The balls are on their own layer, so that the camera at the other mouth does not draw them: a ball would
	# then show the picture that it is part of.
	_cockpit_camera.cull_mask |= Images.mouth_layer_of(viewer)
	_outside_camera.cull_mask |= Images.mouth_layer_of(viewer)
	_mouth_viewport = SubViewport.new()
	_mouth_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_mouth_camera = Camera3D.new()
	_mouth_camera.far = 4000.0
	# The camera is at the centre of the other mouth, so it starts past that mouth's own ball.
	_mouth_camera.near = Interior.MOUTH_RADIUS
	_mouth_camera.cull_mask = Images.layer_of(viewer)
	_mouth_viewport.add_child(_mouth_camera)
	_mouth_camera.current = true
	_viewport.add_child(_mouth_viewport)
	for mouth in mouths:
		var ball := SphereMesh.new()
		ball.radius = Interior.MOUTH_RADIUS
		ball.height = Interior.MOUTH_RADIUS * 2.0
		ball.radial_segments = 48
		ball.rings = 24
		var look := ShaderMaterial.new()
		look.shader = MOUTH_LOOK
		look.set_shader_parameter("rim_colour", Interior.PAIR_COLOURS.get(mouth.pair, Color.WHITE))
		look.set_shader_parameter("destination", _mouth_viewport.get_texture())
		var picture := MeshInstance3D.new()
		picture.mesh = ball
		picture.material_override = look
		picture.layers = Images.mouth_layer_of(viewer)
		picture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		picture.transform = mouth.place
		_viewport.add_child(picture)
		_mouth_balls.append(picture)


## How much of the picture of the other end a mouth shows to a camera this far from it: 0 to 1.
static func mouth_shows(distance: float) -> float:
	return smoothstep(MOUTH_STARTS_TO_SHOW, MOUTH_SHOWS_FULLY, distance)


## Puts the camera at the other mouth of the nearest mouth, turned as a ship that goes through is turned, and sets
## how much each ball shows.
func _place_mouth_camera() -> void:
	if _mouths.is_empty():
		return
	var eye := camera().global_transform
	var nearest := -1
	var nearest_distance := INF
	for i in _mouths.size():
		var distance := eye.origin.distance_to(_mouths[i].place.origin)
		if _mouths[i].other >= 0 and distance < nearest_distance:
			nearest = i
			nearest_distance = distance
	var shows := mouth_shows(nearest_distance) if nearest >= 0 else 0.0
	for i in _mouth_balls.size():
		(_mouth_balls[i].material_override as ShaderMaterial).set_shader_parameter("shows", shows if i == nearest else 0.0)
	_mouth_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if shows > 0.0 else SubViewport.UPDATE_DISABLED
	if shows <= 0.0:
		return
	# The picture is drawn at half the view's size, which is enough for a ball that the lens bends.
	_mouth_viewport.size = Vector2i(maxi(_viewport.size.x / 2, 1), maxi(_viewport.size.y / 2, 1))
	var into: Interior.Mouth = _mouths[nearest]
	var out: Interior.Mouth = _mouths[into.other]
	var turn := out.place.basis * into.place.basis.inverse()
	_mouth_camera.global_transform = Transform3D((turn * eye.basis).orthonormalized(), out.place.origin)
	_mouth_camera.fov = camera().fov


## The camera that draws this view now.
## Lets this view's camera hear 3D sound, with one player. In split screen, sounds are not panned.
func hear_in_3d(on: bool) -> void:
	_viewport.audio_listener_enable_3d = on


func camera() -> Camera3D:
	return _outside_camera if _outside_camera.current else _cockpit_camera


func is_outside() -> bool:
	return _outside_camera.current


func use_outside_view(outside: bool) -> void:
	_own_ship_images.hide_nearest = not outside and not tracking
	images.only_nearest = outside
	if outside:
		_place_outside_camera()
		_outside_camera.current = true
	else:
		_cockpit_camera.current = true


func switch_curve() -> void:
	curve_target = 0.0 if curve_target > 0.5 else 1.0


## Goes to the next view in VIEWS. From the outside view, goes back to the cockpit first.
func next_view() -> void:
	if is_outside():
		use_outside_view(false)
	if not Levels.is_noodle():
		use_tracking(not tracking)
		return
	var now := 0
	for i in VIEWS.size():
		if VIEWS[i]["curved"] == (curve_target > 0.5) and VIEWS[i]["tracking"] == tracking:
			now = i
	var next: Dictionary = VIEWS[(now + 1) % VIEWS.size()]
	curve_target = 1.0 if next["curved"] else 0.0
	use_tracking(next["tracking"])


## Puts the cockpit camera above and behind the ship, or back inside it.
func use_tracking(on: bool) -> void:
	tracking = on
	if _own_ship_images != null and not is_outside():
		_own_ship_images.hide_nearest = not on


## Moves the copies and cameras to this view's ship, and tells the shader where it is.
func update(delta: float) -> void:
	if not Levels.is_noodle():
		curve_target = 1.0
	curve = move_toward(curve, curve_target, delta / CURVE_CHANGE_TIME)
	RenderingServer.global_shader_parameter_set("noodle_player_%d" % viewer, ship.position)
	RenderingServer.global_shader_parameter_set("noodle_curve_%d" % viewer, curve)
	RenderingServer.global_shader_parameter_set("noodle_outside_%d" % viewer, 1.0 if is_outside() else 0.0)
	RenderingServer.global_shader_parameter_set("noodle_velocity_%d" % viewer, ship.velocity)
	# The view shakes a little while the afterburner spools up.
	var shake := Basis.from_euler(Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * RUMBLE_SHAKE * ship.rumble)
	if delta <= 0.0:
		shake = Basis.IDENTITY  # paused
	var facing := ship.basis.orthonormalized()
	_cockpit_camera.transform = Transform3D(facing * shake, ship.position)
	if _own_ship_images != null:
		_own_ship_images.hide_nearest = not (tracking or circling or is_outside())
	if circling:
		# While the game is paused, this player's sticks turn the camera around their ship.
		var around := facing * Basis.from_euler(Vector3(circle_turn.x, circle_turn.y, 0.0))
		var eye := ship.position + around.z * CIRCLE_DISTANCE * ship.size
		_cockpit_camera.transform = Transform3D(around, eye).looking_at(ship.position, around.y)
	elif tracking:
		var eye := ship.position + (facing.z * TRACKING_BACK + facing.y * TRACKING_ABOVE) * ship.size
		_cockpit_camera.transform = Transform3D(facing, eye).looking_at(ship.position - facing.z * TRACKING_AIM_AHEAD * ship.size, facing.y)
		_cockpit_camera.basis *= shake
	# The view widens while the afterburner burns, for a feel of speed.
	_cockpit_camera.fov = COCKPIT_FOV + AFTERBURNER_FOV * ship.flame
	hud.aura.fov = camera().fov
	_mirror.enabled = ship.mirrored
	hud.mirrored = ship.mirrored
	_place_wormhole_camera()
	_place_mouth_camera()
	if _outside_camera.current:
		_place_outside_camera()
	_show_copies()


## Puts the copies around this view's ship. Each copy shows the full model near the cameras, and the far model past
## the switch distance for this view's size and field of view. The cameras are in place first, so that each copy
## measures from where they are now.
func _show_copies() -> void:
	images.eyes = [camera().global_position]
	if _mouth_viewport != null and _mouth_viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
		images.eyes.append(_mouth_camera.global_position)
	if _wormhole_viewport != null and _wormhole_viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
		images.eyes.append(_wormhole_camera.global_position)
	images.curve = curve
	images.far_from = Images.far_from_for(_viewport.size.y, camera().fov)
	images.update(ship.position)


## Puts the wormhole's camera where this player would come out if they flew straight from the camera into the hole,
## facing as they would then: the camera, mirrored across the plane through the centre that its way in crosses.
## See Wormhole.
func _place_wormhole_camera() -> void:
	if _hole == null:
		return
	# It shows from the point of no return, and fully at the black sphere. Further out, the camera does not draw at
	# all, which saves its cost.
	var shows := BlackHole.past_no_return(ship.position.distance_to(_hole.hole), ship.acceleration)
	_hole.wormhole_shows = shows
	_wormhole_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if shows > 0.0 else SubViewport.UPDATE_DISABLED
	if shows <= 0.0:
		return
	var eye := camera().global_transform
	var to_hole := _hole.hole - eye.origin
	var way := to_hole.normalized() if to_hole.length() > 0.01 else -eye.basis.z
	var turned := eye.basis
	_wormhole_camera.global_transform = Transform3D(
		Basis(-Wormhole.reflect(turned.x, way), Wormhole.reflect(turned.y, way), Wormhole.reflect(turned.z, way)).orthonormalized(),
		_hole.hole + way * maxf(Space.ball_radius - Wormhole.EXIT_INSIDE, 0.0))
	_wormhole_camera.fov = camera().fov
	_hole.wormhole = RenderingServer.texture_get_rd_texture(_wormhole_viewport.get_texture().get_rid())


## In a noodle, the outside view looks at the whole hoop from above and to one side.
## In open space, it follows behind the ship.
func _place_outside_camera() -> void:
	if Levels.is_noodle() and curve > 0.5:
		var hoop_radius := Space.size.y / TAU
		var hoop_centre := ship.position + Vector3(-hoop_radius, 0.0, 0.0)
		_outside_camera.position = hoop_centre + Vector3(hoop_radius * 0.6, -hoop_radius * 1.6, hoop_radius * 1.9)
		_outside_camera.look_at(hoop_centre, Vector3.RIGHT)
	else:
		var back := 160.0 if Levels.is_noodle() else 60.0
		_outside_camera.position = ship.position - ship.forward() * back + ship.basis.y * back / 4.0
		_outside_camera.look_at(ship.position, ship.basis.y)
