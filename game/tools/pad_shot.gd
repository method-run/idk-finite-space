extends SceneTree
## Saves a picture of the controller layout picture alone, on black: for checking its shapes and lines.
## Run: sh scripts/godot.sh --path game -s tools/pad_shot.gd -- <file.png> [lit group] [width] [height] [layout]
## The layout is the name of a starter layout, such as "No bumpers". It is Default when it is left out.

var _diagram := PadDiagram.new()
var _file := ""
var _frames := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	_file = args[0] if args.size() > 0 else "user://pad.png"
	var size := Vector2i(int(args[2]) if args.size() > 2 else 1280, int(args[3]) if args.size() > 3 else 600)
	root.size = size
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.01, 0.03)
	shade.size = Vector2(size)
	root.add_child(shade)
	_diagram.size = Vector2(size)
	_diagram.pad = PadLayout.new(args[4] if args.size() > 4 else "Default")
	_diagram.lit = args[1] if args.size() > 1 and args[1] != "-" else ""
	root.add_child(_diagram)
	_diagram.routes_now()


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 10:
		root.get_texture().get_image().save_png(_file)
		print("saved ", _file)
		quit()
	return false
