extends SceneTree
## Makes the walls of the Pretzel's tunnels, rooms, and core, and saves them in Pretzel.ROCK_FILE. Run it after a change
## to the Pretzel's shape or colours:
##   sh scripts/godot.sh --headless --path game -s tools/pretzel_bake.gd
## It prints how long the walls took to make, how many faces they have, and how much memory it used.
## A test checks that the saved walls were made with the Pretzel's numbers as they are now. See Pretzel.layout_key().


func _init() -> void:
	var started := Time.get_ticks_msec()
	var mesh := Pretzel.make_rock()
	var seconds := (Time.get_ticks_msec() - started) / 1000.0
	var result := ResourceSaver.save(mesh, Pretzel.ROCK_FILE, ResourceSaver.FLAG_COMPRESS)
	print("saved %s: %s. %d points, %d triangles, made in %.1f s, %.0f MB of memory at most" % [Pretzel.ROCK_FILE,
		error_string(result), mesh.surface_get_array_len(0), mesh.surface_get_array_index_len(0) / 3, seconds,
		OS.get_static_memory_peak_usage() / 1e6])
	quit(0 if result == OK else 1)
