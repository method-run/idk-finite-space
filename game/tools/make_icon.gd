extends SceneTree
## Draws the app icon: the noodle as a green hoop, seen from outside, on dark space.
## Run from the repository root: sh scripts/godot.sh --headless --path game -s tools/make_icon.gd

const SIZE := 1024
const BACKGROUND := Color(0.02, 0.03, 0.07)
const HOOP := Color(0.25, 1.0, 0.45)
const SHIP := Color(0.35, 0.75, 1.0)


func _init() -> void:
	var icon := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var centre := Vector2(SIZE, SIZE) / 2.0
	for y in SIZE:
		for x in SIZE:
			var point := Vector2(x, y) + Vector2(0.5, 0.5)
			# The hoop is tilted, as in the outside view, so it is an ellipse.
			var tilted := (point - centre) * Vector2(1.0, 1.55)
			var from_ring := absf(tilted.length() - SIZE * 0.33)
			var glow := clampf(1.0 - from_ring / (SIZE * 0.075), 0.0, 1.0)
			var line := clampf(1.0 - from_ring / (SIZE * 0.022), 0.0, 1.0)
			var colour := BACKGROUND.lerp(HOOP * 0.35, glow * glow).lerp(HOOP, line)
			var to_ship := point.distance_to(centre + Vector2(0.0, -SIZE * 0.33 / 1.55))
			colour = colour.lerp(SHIP, clampf(1.0 - (to_ship - SIZE * 0.035) / 6.0, 0.0, 1.0))
			icon.set_pixel(x, y, colour)
	icon.save_png("res://icon.png")
	print("saved res://icon.png")
	quit()
