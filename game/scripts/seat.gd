class_name Seat
extends RefCounted
## One player in the game: their controller, keyboard, colour, ship, and layout.
##
## The seats last when the level changes and when the game goes back to the start screen,
## so that the players stay joined. Seat.all is in player order: the first seat is player 1.

## Everyone who has joined, in player order.
static var all: Array[Seat] = []
## 2 players are side by side when this is true, and stacked when it is false.
static var side_by_side := true

## The player's controller, or -1 when they have none. A new controller brings the layout saved for its kind. Each
## player plays on one device: a controller, or the keyboard and mouse. See use_device().
var device := -1:
	set(value):
		if value != device and value >= 0:
			pad = PadLayout.saved_for(controller_kind_of(value))
		if value != device:
			disconnected = false
		device = value
## True when this player plays on the keyboard and mouse. At most one player has them: any player, not only player 1.
var with_keyboard := false
## True when the player's controller disconnected. Their place stays: the start screen gives them the next press on a
## device that no one has. Their controller is theirs again when it connects again.
var disconnected := false
## The index of the player's colour in Palette.COLOURS.
var colour := 0
## The kind of ship the player flies. See ShipKinds.
var ship_kind := ShipKinds.PLAYER_DEFAULT
## The player's controller layout.
var pad := PadLayout.new()
## The player's keyboard and mouse layout, when they play on the keyboard.
var keys: KeyLayout = null
## Ships that this player destroyed in this match: other players and the bot. Destroying yourself takes one away.
var kills := 0
## Drones that this player destroyed in this match.
var drones := 0
## How many steps of handicap the player takes, from 0 to ShipStats.MOST_HANDICAP: more health and firepower.
var handicap := 0


func _init(for_device := -1, keyboard := false, colour_index := 0) -> void:
	device = for_device
	with_keyboard = keyboard
	colour = colour_index
	if keyboard:
		keys = KeyLayout.saved_for(1)
	Input.joy_connection_changed.connect(_on_controller_connection)


func _on_controller_connection(for_device: int, connected: bool) -> void:
	if for_device == device and device >= 0:
		disconnected = not connected


## The kind of the player's controller, for its button names and its saved layout: see Controls.BUTTON_NAMES.
func controller_kind() -> String:
	return controller_kind_of(device)


static func controller_kind_of(for_device: int) -> String:
	return Controls.controller_kind(Input.get_joy_name(for_device)) if for_device >= 0 else "xbox"


## Saves the player's layout for their kind of controller.
func save_pad() -> void:
	pad.save(controller_kind())


## Saves the player's keyboard layout for their player number.
func save_keys() -> void:
	if keys != null:
		keys.save(maxi(all.find(self), 0) + 1)


## Gives the keyboard and mouse to this player, or takes them away. A player who takes them gets the keys saved for
## their player number, so call this once the seat has its place in all.
func use_keyboard(on: bool) -> void:
	with_keyboard = on
	if on and keys == null:
		keys = KeyLayout.saved_for(maxi(all.find(self), 0) + 1)


## Gives the player one device: a controller, LobbyPlayer.KEYBOARD for the keyboard and mouse, or -1 for none yet.
## Their other device is free then.
func use_device(value: int) -> void:
	use_keyboard(value == LobbyPlayer.KEYBOARD)
	device = maxi(value, -1)


## The player's device, as use_device() takes it: a controller, LobbyPlayer.KEYBOARD, or -1 for none yet.
func device_value() -> int:
	return LobbyPlayer.KEYBOARD if with_keyboard else device


## The player's controls, to compare or to put back later: their controller layout, and their keys.
func controls() -> Dictionary:
	var out := {"preset": pad.preset, "groups": pad.groups.duplicate(true), "invert_x": pad.invert_x, "invert_y": pad.invert_y}
	if keys != null:
		out["keys"] = keys.keys.duplicate(true)
		out["axes"] = keys.axes.duplicate()
	return out


## Puts back controls that controls() gave, and saves them.
func use_controls(saved: Dictionary) -> void:
	if saved.is_empty():
		return
	pad.use_preset(saved["preset"])
	for group: String in saved["groups"]:
		pad.bind(group, saved["groups"][group].duplicate(true))
	pad.invert_x = saved["invert_x"]
	pad.invert_y = saved["invert_y"]
	save_pad()
	if keys != null and saved.has("keys"):
		keys.keys = saved["keys"].duplicate(true)
		keys.axes = saved["axes"].duplicate()
		save_keys()


func colour_value() -> Color:
	return Palette.COLOURS[colour]


## The first colour that no seat has, in the order of Palette.COLOURS.
static func free_colour() -> int:
	return next_free_colour(-1, 1)


## The next colour after from, in direction 1 or -1, that no other seat has. Returns from if every other colour is taken.
static func next_free_colour(from: int, direction: int) -> int:
	var count := Palette.COLOURS.size()
	for step in range(1, count + 1):
		var candidate := posmod(from + step * direction, count)
		if candidate == from or not is_colour_taken(candidate):
			return candidate
	return from


static func is_colour_taken(colour_index: int) -> bool:
	return all.any(func(seat: Seat) -> bool: return seat.colour == colour_index)


## Adds a seat with the first free colour, if there is room. Returns the new seat, or null.
static func join(for_device: int, keyboard := false) -> Seat:
	if all.size() >= Screens.MOST_PLAYERS:
		return null
	var seat := Seat.new(for_device, keyboard, free_colour())
	all.append(seat)
	return seat


## The seat whose controller is device, or null.
static func of_device(for_device: int) -> Seat:
	for seat in all:
		if seat.device == for_device:
			return seat
	return null


## A new match starts everyone from nothing.
static func reset_scores() -> void:
	for seat in all:
		seat.kills = 0
		seat.drones = 0


## Makes sure there is a player 1. They have no device until their first press, on the start screen or in a game that
## starts without it. That press decides: a controller, or the keyboard and mouse. See Intro and
## World._player_of_event().
static func ensure_first() -> void:
	if all.is_empty():
		join(-1)
