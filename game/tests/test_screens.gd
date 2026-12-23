extends SceneTree
## Checks where each player's screen and the minimap go, and that each player's copies are on their own layers.
## Run from the repository root: npm test

const WHOLE := Vector2(1280.0, 720.0)
const SMALL_MAP := Vector2(300.0, 210.0)

var _failures := 0


var _started := false


## The checks start on the first frame, once the tree runs, so that the nodes they add are inside it.
func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run()
	return false


func _run() -> void:
	_test_one_player_fills_the_screen()
	_test_two_players_side_by_side()
	_test_two_players_stacked()
	_test_three_and_four_players_get_quarters()
	_test_minimap_places()
	_test_each_player_has_their_own_layers()
	_test_copies_go_on_the_player_layers()
	_test_far_copies_are_not_drawn()
	_test_dust_draws_fewer_copies()
	_test_far_copies_of_a_multimesh_stay_in_their_noodles()
	_test_far_copies_show_the_far_model()
	_test_copies_of_a_hidden_part_are_not_drawn()
	_test_the_switch_measures_in_the_bent_picture()
	_test_the_switch_distance_follows_the_view()
	_test_shots_reach_as_far_in_every_noodle()
	_test_health_bars_go_in_the_outer_corners()
	_test_the_bend_matches_the_shader()
	_test_the_shift()
	_test_who_hears_a_sound()
	_test_the_aura_glows_toward_a_sound()
	_test_the_menus_fit()
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


func _test_one_player_fills_the_screen() -> void:
	var rects := Screens.rects(1, true, WHOLE)
	_check(rects.size() == 1 and rects[0] == Rect2(Vector2.ZERO, WHOLE), "one player gets the whole screen")


func _test_two_players_side_by_side() -> void:
	var rects := Screens.rects(2, true, WHOLE)
	var cut := Screens.BORDER / 2.0
	_check(rects[0] == Rect2(0.0, 0.0, 640.0 - cut, 720.0), "the first player gets the left half, less half the border")
	_check(rects[1] == Rect2(640.0 + cut, 0.0, 640.0 - cut, 720.0), "the second player gets the right half, less half the border")


func _test_two_players_stacked() -> void:
	var rects := Screens.rects(2, false, WHOLE)
	var cut := Screens.BORDER / 2.0
	_check(rects[0] == Rect2(0.0, 0.0, 1280.0, 360.0 - cut), "the first player gets the top half")
	_check(rects[1] == Rect2(0.0, 360.0 + cut, 1280.0, 360.0 - cut), "the second player gets the bottom half")


func _test_three_and_four_players_get_quarters() -> void:
	for count in [3, 4]:
		var rects := Screens.rects(count, true, WHOLE)
		_check(rects.size() == count, "%d players get %d screens" % [count, count])
		var corners := [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(1.0, 1.0)]
		for i in count:
			var quarter := Rect2(corners[i] * WHOLE / 2.0, WHOLE / 2.0)
			_check(quarter.encloses(rects[i]) and rects[i].size.x > 630.0,
				"with %d players, player %d gets quarter %d" % [count, i + 1, i + 1])
	_check(Screens.rects(3, false, WHOLE) == Screens.rects(3, true, WHOLE), "the split choice does not change quarters")


func _test_minimap_places() -> void:
	var one := Screens.minimap_rect(1, true, WHOLE, SMALL_MAP)
	_check(one.end == WHOLE - Vector2.ONE * Screens.MARGIN, "with one player, the map is in the bottom right corner")

	var side := Screens.minimap_rect(2, true, WHOLE, SMALL_MAP)
	_check(is_equal_approx(side.get_center().x, 640.0) and side.end.y == 720.0 - Screens.MARGIN,
		"side by side, the map is at the bottom end of the border")

	var stacked := Screens.minimap_rect(2, false, WHOLE, SMALL_MAP)
	_check(is_equal_approx(stacked.get_center().y, 360.0) and stacked.end.x == 1280.0 - Screens.MARGIN,
		"stacked, the map is at the right end of the border")

	var three := Screens.minimap_rect(3, true, WHOLE, SMALL_MAP)
	_check(Rect2(WHOLE / 2.0, WHOLE / 2.0).encloses(three) and three.size.x > SMALL_MAP.x,
		"with three players, a big map fills the empty quarter")

	var four := Screens.minimap_rect(4, true, WHOLE, SMALL_MAP)
	_check(four.get_center() == WHOLE / 2.0 and four.size == SMALL_MAP, "with four players, the map is at the centre")


func _test_each_player_has_their_own_layers() -> void:
	var seen := 0
	for viewer in Screens.MOST_PLAYERS:
		var layers := Images.layer_of(viewer) | Images.outside_layer_of(viewer)
		_check(seen & layers == 0, "player %d's layers are not shared with another player" % (viewer + 1))
		seen |= layers
	_check(Images.layer_of(0) == Images.SHARED_LAYER and Images.outside_layer_of(0) == Images.OUTSIDE_ONLY_LAYER,
		"the first player keeps the layers of a one-player game")


func _test_copies_go_on_the_player_layers() -> void:
	Space.size = Vector3(80.0, 1500.0, 80.0)
	var source := Node3D.new()
	var hull := MeshInstance3D.new()
	hull.mesh = BoxMesh.new()
	source.add_child(hull)
	var beacon := MeshInstance3D.new()
	beacon.mesh = SphereMesh.new()
	beacon.layers = Images.OUTSIDE_ONLY_LAYER
	source.add_child(beacon)
	root.add_child(source)

	var first := Images.new(0)
	var third := Images.new(2)
	root.add_child(first)
	root.add_child(third)
	first.add(source)
	third.add(source)  # after the first Images has taken the source's own layers away

	_check(hull.layers == 0 and beacon.layers == 0, "the source does not draw itself")
	var entry: Images.Entry = third._entries[0]
	for copies: Node3D in [entry.nearest, entry.far]:
		var copied_hull: GeometryInstance3D = copies.get_child(0)
		var copied_beacon: GeometryInstance3D = copies.get_child(1)
		_check(copied_hull.layers == Images.layer_of(2), "the third player's copy of the hull is on their layer")
		_check(copied_beacon.layers == Images.outside_layer_of(2), "the third player's copy of the beacon is on their outside layer")
		_check(copied_hull.get_instance_shader_parameter("noodle_viewer") == 2, "the copy tells the shader that it is for the third player")
	var far_hulls: MultiMeshInstance3D = entry.far.get_child(0)
	_check(far_hulls.multimesh.instance_count == 24, "each player has 25 copies in a noodle: the nearest, and 24 far ones")
	source.free()
	first.free()
	third.free()
	Space.size = Vector3.ZERO


func _test_far_copies_are_not_drawn() -> void:
	Space.size = Vector3(40.0, 1000.0, 40.0)  # thin: the furthest copies are 2 steps of 40 m away on each axis
	var source := Node3D.new()
	var hull := MeshInstance3D.new()
	hull.mesh = BoxMesh.new()
	source.add_child(hull)
	root.add_child(source)
	var images := Images.new(0)
	root.add_child(images)
	var entry := images.add(source, false, 60.0)
	_check(is_equal_approx(entry.far_reach, Vector2(80.0, 80.0).length()), "the far copies reach 2 steps on each axis")
	images.update(Vector3.ZERO)
	_check(entry.nearest.visible and entry.far.visible, "near the player, every copy is drawn")
	source.position = Vector3(0.0, 60.0 + entry.far_reach + 1.0, 0.0)
	images.update(Vector3.ZERO)
	_check(entry.nearest.visible and not entry.far.visible, "when every far copy is past the draw distance, they are not drawn")
	source.position = Vector3.ZERO
	images.only_nearest = true
	images.update(Vector3.ZERO)
	_check(entry.nearest.visible and not entry.far.visible, "the outside view draws only the nearest copy")
	source.free()
	images.free()
	Space.size = Vector3.ZERO


func _test_dust_draws_fewer_copies() -> void:
	Space.size = Vector3(80.0, 1500.0, 80.0)
	var dust := MeshInstance3D.new()
	dust.mesh = BoxMesh.new()
	root.add_child(dust)
	var images := Images.new(0)
	root.add_child(images)
	var entry := images.add(dust, false, 0.0, 1)
	var far_dust: MultiMeshInstance3D = entry.far.get_child(0)
	_check(far_dust.multimesh.instance_count == 8, "with a reach of 1, there are 9 copies, not 25")
	dust.free()
	images.free()
	Space.size = Vector3.ZERO


## A MultiMesh, such as the bolts, can not go in another MultiMesh. So each of its far copies is a node, and the
## copies must stay one step of the noodle apart while the source turns.
func _test_far_copies_of_a_multimesh_stay_in_their_noodles() -> void:
	Space.size = Vector3(80.0, 1500.0, 80.0)
	var source := MultiMeshInstance3D.new()
	source.multimesh = MultiMesh.new()
	root.add_child(source)
	var images := Images.new(0)
	root.add_child(images)
	var entry := images.add(source, false, 0.0, 1)
	_check(entry.step_copies.size() == 8, "a MultiMesh has 8 far copies, each a node of its own")
	source.position = Vector3(5.0, 10.0, -3.0)
	source.basis = Basis(Vector3.UP, 0.7).scaled(Vector3.ONE * 2.0)
	images.update(Vector3.ZERO)
	for i in entry.step_copies.size():
		var copy := entry.step_copies[i]
		_check(copy.global_position.is_equal_approx(source.position + entry.steps[i]), "a far copy stays one step away")
		_check(copy.global_basis.is_equal_approx(source.basis), "a far copy turns with the source")
	source.free()
	images.free()
	Space.size = Vector3.ZERO


## A source with a full model and a far model, each a box, for the tests of the switch between them.
func _two_model_source() -> Node3D:
	var source := Node3D.new()
	for model in [Images.FULL, Images.FAR]:
		var part := MeshInstance3D.new()
		part.mesh = BoxMesh.new()
		part.set_meta(Images.MODEL_META, model)
		source.add_child(part)
	root.add_child(source)
	return source


func _test_far_copies_show_the_far_model() -> void:
	Space.size = Vector3(80.0, 1500.0, 80.0)
	var source := _two_model_source()
	var images := Images.new(0)
	root.add_child(images)
	images.eyes = [Vector3.ZERO]
	images.far_from = 30.0
	var entry := images.add(source)
	_check(entry.has_far_model() and entry.full_model.nearest.size() == 1 and entry.far_model.far.size() == 1,
		"each copy of a source with two models has both models")
	var full: GeometryInstance3D = entry.full_model.nearest[0]
	var far: GeometryInstance3D = entry.far_model.nearest[0]
	source.position = Vector3(0.0, 20.0, 0.0)
	images.update(Vector3.ZERO)
	_check(full.visible and not far.visible, "before the switch distance, the nearest copy shows the full model")
	source.position = Vector3(0.0, 40.0, 0.0)
	images.update(Vector3.ZERO)
	_check(far.visible and not full.visible, "past the switch distance, the nearest copy shows the far model")
	source.position = Vector3(0.0, 29.0, 0.0)
	images.update(Vector3.ZERO)
	_check(far.visible, "a copy a little nearer than the switch distance keeps the far model, so that it does not flicker")
	source.position = Vector3(0.0, 26.0, 0.0)
	images.update(Vector3.ZERO)
	_check(full.visible and not far.visible, "a copy well before the switch distance shows the full model again")
	var full_copies: MultiMeshInstance3D = entry.full_model.far[0]
	var far_copies: MultiMeshInstance3D = entry.far_model.far[0]
	_check(far_copies.multimesh.visible_instance_count == 24 and not full_copies.visible,
		"in a quarter of the screen, every far copy is past the switch distance, so it shows the far model")
	# A bigger view: the copy one step back across x is 42 m away, and the others are more than 80 m away.
	images.far_from = 50.0
	source.position = Vector3(38.0, 5.0, 0.0)
	images.update(Vector3.ZERO)
	_check(full_copies.visible and full_copies.multimesh.visible_instance_count == 1 and far_copies.multimesh.visible_instance_count == 23,
		"in a bigger view, one far copy is near enough to show the full model, and the others show the far model")
	_check(entry.far_copies_far[entry.steps.find(Vector3(-80.0, 0.0, 0.0))] == 0, "the far copy that shows the full model is the one a step back across x")
	source.free()
	images.free()
	Space.size = Vector3.ZERO


## A part that can hide, such as a ship's flame, has copies that show only while the part shows. They follow it at
## once, before the views update their copies, so they are right in the same frame. They still switch between the full
## and the far model, so that they show the right one when the part shows again.
func _test_copies_of_a_hidden_part_are_not_drawn() -> void:
	Space.size = Vector3(80.0, 1500.0, 80.0)
	var source := _two_model_source()
	for part in source.get_children():
		part.set_meta(Images.HIDES_META, true)
	var body := MeshInstance3D.new()
	body.mesh = BoxMesh.new()
	source.add_child(body)
	var images := Images.new(0)
	root.add_child(images)
	images.eyes = [Vector3.ZERO]
	images.far_from = 30.0
	var entry := images.add(source)
	var full: GeometryInstance3D = entry.full_model.nearest[0]
	var far: GeometryInstance3D = entry.far_model.nearest[0]
	var far_copies: MultiMeshInstance3D = entry.far_model.far[0]
	var body_copy: GeometryInstance3D = entry.nearest.get_child(entry.nearest.get_child_count() - 1)
	source.position = Vector3(0.0, 20.0, 0.0)
	images.update(Vector3.ZERO)
	_check(full.is_visible_in_tree() and far_copies.is_visible_in_tree(), "while the parts show, their copies show")
	for part: Node3D in [source.get_child(0), source.get_child(1)]:
		part.visible = false
	_check(not full.is_visible_in_tree() and not far.is_visible_in_tree() and not far_copies.is_visible_in_tree(),
		"as soon as the parts hide, none of their copies is drawn")
	images.update(Vector3.ZERO)
	_check(body_copy.is_visible_in_tree(), "the copies of a part that does not hide still show")
	source.position = Vector3(0.0, 40.0, 0.0)
	images.update(Vector3.ZERO)
	_check(not far.is_visible_in_tree(), "the copies of hidden parts stay hidden when the views update them")
	for part: Node3D in [source.get_child(0), source.get_child(1)]:
		part.visible = true
	_check(far.is_visible_in_tree() and not full.is_visible_in_tree(),
		"a part that shows again past the switch distance shows the far model at once")
	source.free()
	images.free()
	Space.size = Vector3.ZERO


## The bend brings a copy far along the noodle nearer to the player. The switch measures where the player sees it.
func _test_the_switch_measures_in_the_bent_picture() -> void:
	Space.size = Vector3(80.0, 1500.0, 80.0)
	var source := _two_model_source()
	source.position = Vector3(0.0, 300.0, 0.0)
	var flat := Images.new(0)
	var curved := Images.new(1)
	for images: Images in [flat, curved]:
		root.add_child(images)
		images.eyes = [Vector3.ZERO]
		images.far_from = 260.0
	curved.curve = 1.0
	var flat_entry := flat.add(source)
	var curved_entry := curved.add(source)
	flat.update(Vector3.ZERO)
	curved.update(Vector3.ZERO)
	_check(flat_entry.far_model.nearest[0].visible, "in the flat view, a copy 300 m ahead is past a switch distance of 260 m")
	_check(is_equal_approx(snappedf(Space.bend(source.position, Vector3.ZERO, 1.0).length(), 1.0), 281.0) and curved_entry.full_model.nearest[0].visible,
		"in the curved view, the bend brings the same copy to 281 m, which is near enough to show the full model")
	source.free()
	flat.free()
	curved.free()
	Space.size = Vector3.ZERO


func _test_the_switch_distance_follows_the_view() -> void:
	_check(is_equal_approx(Images.far_from_for(360.0, 90.0), 30.0), "in a quarter of a 1280 by 720 screen, the switch is at 30 m")
	_check(is_equal_approx(Images.far_from_for(720.0, 90.0), 60.0), "in a view twice as tall, the switch is twice as far")
	_check(Images.far_from_for(360.0, 114.0) < 30.0, "while the afterburner widens the view, the switch comes nearer")


func _test_shots_reach_as_far_in_every_noodle() -> void:
	for noodle in [Vector3(40.0, 1000.0, 40.0), Vector3(80.0, 1500.0, 80.0), Vector3(160.0, 2400.0, 160.0)]:
		Space.size = noodle
		_check(Space.shot_strength(Space.SHOT_FADE_LENGTH) == 0.4, "a shot is 40%% strong at 80 m in a noodle %d m wide" % noodle.x)
		_check(Space.shot_strength(Space.SHOT_RANGE) == 0.0, "a shot has no strength at 200 m in a noodle %d m wide" % noodle.x)
	Space.size = Vector3.ZERO


func _test_health_bars_go_in_the_outer_corners() -> void:
	_check(Screens.health_corner(1, true, 0) == Control.PRESET_TOP_LEFT, "one player: top left")
	_check(Screens.health_corner(2, true, 0) == Control.PRESET_TOP_LEFT and Screens.health_corner(2, true, 1) == Control.PRESET_TOP_RIGHT,
		"side by side: the outer top corners")
	_check(Screens.health_corner(2, false, 0) == Control.PRESET_TOP_LEFT and Screens.health_corner(2, false, 1) == Control.PRESET_BOTTOM_LEFT,
		"stacked: the left corners")
	var quarters := [Control.PRESET_TOP_LEFT, Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT]
	for i in 4:
		_check(Screens.health_corner(4, true, i) == quarters[i], "quarters: player %d's outer corner" % (i + 1))


func _test_the_bend_matches_the_shader() -> void:
	Space.size = Vector3(80.0, 1500.0, 80.0)
	var centre := Vector3(5.0, 100.0, -3.0)
	_check(Space.bend(centre, centre, 1.0).is_equal_approx(centre), "the player's own place does not move")
	var flat := Space.bend(centre + Vector3(10.0, 50.0, 2.0), centre, 0.0)
	_check(flat.is_equal_approx(centre + Vector3(10.0, 50.0, 2.0)), "the flat view does not bend")
	var halfway := Space.bend(centre + Vector3(0.0, 750.0, 0.0), centre, 1.0)
	var radius := 1500.0 / TAU
	_check(halfway.is_equal_approx(centre + Vector3(-2.0 * radius, 0.0, 0.0)), "halfway round the hoop is across it, toward -x")
	var past_half := Vector3(0.0, 0.0, -60.0)
	_check(Space.bend(centre + past_half, centre, 0.0).z > centre.z, "the nearest copy of a point past half a loop is behind")
	_check(Space.bend_way(past_half, centre, 0.0).is_equal_approx(centre + past_half), "a shot's aim mark past half a loop stays ahead, in the next copy")
	Space.size = Vector3.ZERO


func _test_the_shift() -> void:
	Space.size = Vector3(80.0, 1500.0, 80.0)
	var ahead := Vector3(0.0, 50.0, 0.0)
	var flying := Vector3(0.0, 30.0, 0.0)
	_check(Space.shift(ahead, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO) == 0.0, "nothing moves: no shift")
	_check(Space.shift(ahead, Vector3.ZERO, Vector3.ZERO, flying) < 0.0, "flying toward a still wall shifts it blue")
	_check(Space.shift(-ahead, Vector3.ZERO, Vector3.ZERO, flying) > 0.0, "a still wall behind you shifts red")
	_check(Space.shift(ahead, Vector3(0.0, 160.0, 0.0), Vector3.ZERO, Vector3.ZERO) == 1.0, "a bolt flying away from you has the full red shift")
	_check(Space.shift(ahead, Vector3(0.0, -160.0, 0.0), Vector3.ZERO, Vector3.ZERO) == -1.0, "a bolt coming at you has the full blue shift")
	_check(Space.shift(Vector3(50.0, 0.0, 0.0), Vector3.ZERO, Vector3.ZERO, flying) == 0.0, "a wall to the side does not shift")
	var across := Space.shift(Vector3(0.0, 1450.0, 0.0), Vector3.ZERO, Vector3.ZERO, flying)
	_check(across > 0.0, "a wall just behind you, across the end of the loop, is behind you")
	Space.size = Vector3.ZERO


func _test_who_hears_a_sound() -> void:
	Space.size = Vector3(80.0, 1500.0, 80.0)
	var near := Ship.new()
	var far := Ship.new()
	far.position = Vector3(0.0, 700.0, 0.0)
	var listeners := [far, near]
	var quiet := Sounds.hearing(Vector3(0.0, 5.0, 0.0), Vector3.ZERO, listeners)
	_check(quiet["screen"] == 1, "the nearest player hears a sound")
	_check(is_equal_approx(quiet["volume_db"], 0.0) and is_equal_approx(quiet["pitch"], 1.0), "a near, still sound plays as it is")
	var faint := Sounds.hearing(Vector3(0.0, 200.0, 0.0), Vector3.ZERO, [near])
	_check(faint["volume_db"] < -6.0, "a far sound is quieter")
	_check(Sounds.hearing(Vector3(0.0, 400.0, 0.0), Vector3.ZERO, [near]).is_empty(), "a sound past the draw distance is not heard")
	var coming := Sounds.hearing(Vector3(0.0, 50.0, 0.0), Vector3(0.0, -30.0, 0.0), [near])
	var going := Sounds.hearing(Vector3(0.0, 50.0, 0.0), Vector3(0.0, 30.0, 0.0), [near])
	_check(coming["pitch"] > 1.0 and going["pitch"] < 1.0, "a sound coming closer is higher, and going away lower")
	near.free()
	far.free()
	Space.size = Vector3.ZERO


func _test_the_aura_glows_toward_a_sound() -> void:
	var screen := Vector2(640.0, 360.0)
	_check(Aura.edge_point(Vector3(10.0, 0.0, 0.0), screen) == Vector2(640.0, 180.0), "a sound to the right glows on the right edge")
	_check(Aura.edge_point(Vector3(0.0, 10.0, -5.0), screen) == Vector2(320.0, 0.0), "a sound above glows on the top edge")
	_check(Aura.edge_point(Vector3(0.0, 0.0, 10.0), screen) == Vector2(320.0, 360.0), "a sound straight behind glows at the bottom middle")
	_check(Aura.edge_point(Vector3(10.0, 0.0, 0.0), screen, 12.0).x == 652.0, "a blob's centre is outside the screen")
	_check(Aura.off_screen_share(Vector3(0.0, 0.0, -10.0), 90.0, 16.0 / 9.0) == 0.0, "a sound straight ahead, on screen, does not glow")
	_check(Aura.off_screen_share(Vector3(10.0, 0.0, -1.0), 90.0, 16.0 / 9.0) == 1.0, "a sound past the edge of the screen glows")
	_check(Aura.off_screen_share(Vector3(0.0, 0.0, 10.0), 90.0, 16.0 / 9.0) == 1.0, "a sound behind glows")
	var near_quiet := Aura.blob_size(5.0, 0.1)
	var far_loud := Aura.blob_size(300.0, 1.0)
	_check(near_quiet.x > near_quiet.y * 3.0, "a near source makes a wide, shallow blob")
	_check(is_equal_approx(far_loud.x, far_loud.y) and far_loud.y > near_quiet.y, "a far, loud source makes a round, deep blob")
	_check(Aura.blob_size(5.0, 1.0).x > near_quiet.x, "a louder sound makes a wider blob too")
	_check(Aura.brightness(Sounds.AURA_STRENGTHS["engine"]) >= Aura.DIMMEST, "a shallow engine blob is still bright enough to see")
	_check(Aura.brightness(0.0) == 0.0 and Aura.brightness(0.05) < 0.5, "a blob that fades out gets dim")
	_check(Aura.ring_share(Vector3(0.0, 0.0, 10.0)) == 1.0, "a sound straight behind glows all around")
	_check(Aura.ring_share(Vector3(10.0, 0.0, 1.0)) == 0.0, "a sound to the side glows only on its side")
	var aura := Aura.new()
	aura.flash("laser 1", Sounds.COLOURS["laser"], Vector3(10.0, 0.0, 0.0), 0.3)
	aura.flash("laser 1", Sounds.COLOURS["laser"], Vector3(10.0, 0.0, 0.0), 0.3)
	aura.flash("engine 2", Sounds.COLOURS["engine"], Vector3(-10.0, 0.0, 0.0), 0.5)
	_check(is_equal_approx(aura.strength_of("laser 1"), 0.6), "the sounds of one source share one blob")
	_check(aura.strength_of("engine 2") == 0.5, "each source has its own blob")
	aura._process(1.0)
	_check(aura.strength_of("laser 1") == 0.0, "a blob fades away when its sound stops")
	aura.free()


## Each player's menu stays inside their own part of the screen, and clear of the minimap: their card, the frame of the
## settings for everyone, and a page. The card and the frame do not overlap, and their rows are inside them. This
## holds for one to four players, side by side and stacked.
func _test_the_menus_fit() -> void:
	var values := {
		"colour": "Orange", "layout": "Default, changed", "controller": "Customize controller", "keyboard": "Customize keyboard",
		"invert_y": "Off", "invert_x": "Off", "handicap": "1.25× health, firepower", "quit": "End the match",
		"resume": "Resume for everyone", "bots": "3", "difficulty": "Normal", "bots_fight": "Everyone",
		"drones": "The level's own", "win": "First to 20 kills", "split": "Side by side", "next_level": "Next level",
	}
	for setup: Array in [[1, true], [2, true], [2, false], [3, true], [4, true]]:
		var count: int = setup[0]
		var side: bool = setup[1]
		var rects := Screens.rects(count, side, WHOLE)
		var map := Screens.minimap_rect(count, side, WHOLE, SMALL_MAP)
		for i in count:
			var where := "%d players%s, player %d's menu" % [count, "" if side else " stacked", i + 1]
			var shown := values.duplicate()
			if count != 2:
				shown.erase("split")
			var card := PauseCard.new()
			card.size = rects[i].size
			var covered := map.intersection(rects[i])
			card.keep_clear = Rect2(covered.position - rects[i].position, covered.size) if covered.has_area() else Rect2()
			card.keyboard = true
			card.values = shown
			card.help = PlayerMenu.help_line(Seat.new(-1, true))
			for item in PlayerMenu.CARD_ITEMS:
				if shown.has(item):
					card.card_rows.append(item)
			for item in PlayerMenu.SHARED_ITEMS:
				if shown.has(item):
					card.shared_rows.append(item)
			card.refresh()
			var view := Rect2(Vector2.ZERO, rects[i].size)
			var parts := {"card": card.card_rect(), "frame for everyone": card.shared_rect()}
			for part: String in parts:
				var rect: Rect2 = parts[part]
				_check(rect.has_area() and view.encloses(rect), "%s: the %s is inside the player's part of the screen" % [where, part])
				_check(not card.keep_clear.intersects(rect), "%s: the %s is clear of the minimap" % [where, part])
			_check(not card.card_rect().intersects(card.shared_rect()), "%s: the card and the frame for everyone do not overlap" % where)
			for item in card.card_rows:
				_check(card.card_rect().encloses(card.row_rect(item)), "%s: the %s row is on the card" % [where, item])
			for item in card.shared_rows:
				_check(card.shared_rect().encloses(card.row_rect(item)), "%s: the %s row is in the frame for everyone" % [where, item])
			_check(card.card_rect().encloses(card.bar_rect()), "%s: the Resume bar is on the card" % where)
			var page := KeyEditor.new()
			card.add_child(page)
			card.page_control = page
			card.page = "keyboard"
			card.refresh()
			_check(view.encloses(card.card_rect()) and not card.keep_clear.intersects(card.card_rect()), "%s: a page is inside the player's part of the screen, and clear of the minimap" % where)
			_check(card.card_rect().encloses(Rect2(page.position, page.size)) and card.card_rect().encloses(card.bar_rect()), "%s: the page and its Back button are on its card" % where)
			_check(page.size.x >= 440.0 and page.size.y >= 300.0, "%s: a page has room for its picture" % where)
			card.free()
