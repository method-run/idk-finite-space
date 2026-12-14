class_name Hud
extends CanvasLayer
## The crosshair, the status line, and the list of controls.

const KEYBOARD_HELP := """Keyboard: W A S D move, Space up, Shift down, Q E roll
  click to turn with the mouse, click or F to fire, Esc frees the mouse
  Tab outside view, C curved or flat view, F2 next level, F1 changes the controller layout"""

var _status := Label.new()
var _red_flash := ColorRect.new()


func _ready() -> void:
	_red_flash.color = Color(1.0, 0.0, 0.0, 0.0)
	_red_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_red_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_red_flash)

	var crosshair := Label.new()
	crosshair.text = "+"
	add_child(crosshair)
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)

	_status.position = Vector2(16.0, 12.0)
	add_child(_status)


func show_status(player: Ship, drones_destroyed: int, where: String) -> void:
	var hull := "destroyed" if not player.alive else "%d%%" % roundi(player.health * 100.0)
	var kind := Controls.connected_kind()
	var controller := "No controller" if kind == "" else Controls.controller_help(kind)
	_status.text = "%s\nHull %s    Drones destroyed %d\n\n%s\n%s" % [where, hull, drones_destroyed, controller, KEYBOARD_HELP]
	_red_flash.color.a = player.hit_glow * 0.25


## Puts the map of the noodle in the bottom right corner, on a dark panel.
func add_minimap(minimap: Minimap) -> void:
	var panel := ColorRect.new()
	panel.color = Color(0.0, 0.0, 0.0, 0.45)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size = minimap.size
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 16)
	panel.add_child(minimap)
