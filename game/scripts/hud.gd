class_name Hud
extends CanvasLayer
## The crosshair, the status line, and the list of controls.

const KEYBOARD_HELP := """Keyboard: W A S D move, Space up, Shift down, Q E roll
  click to turn with the mouse, click or F to fire
  Tab outside view, C curved or flat view, F1 changes the controller layout, Esc menu"""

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


## Shows the player's own status, and how to open their menu. The controls help is in the menu.
func show_status(player: Ship, drones_destroyed: int, where: String) -> void:
	var hull := "destroyed" if not player.alive else "%d%%" % roundi(player.health * 100.0)
	var pilot := player.pilot as PlayerPilot
	var hints: Array[String] = []
	if pilot != null and pilot.with_keyboard:
		hints.append("Esc or Start: menu and controls")
		if pilot.device < 0:
			hints.append("Press any button on a controller to fly with it")
		hints.append("More players: press A on another controller")
	else:
		hints.append("Start: menu and controls")
	_status.text = "%s\nHull %s    Drones destroyed %d\n%s" % [where, hull, drones_destroyed, "\n".join(hints)]
	_red_flash.color.a = player.hit_glow * 0.25
