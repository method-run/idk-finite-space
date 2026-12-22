class_name LobbyPlayer
extends RefCounted
## One player on the start screen, on this machine or on another: who they are, and what they chose. See Lobby.
##
## Change a player only through the functions of Lobby, so that the start screen and the seats see each change.

## The player uses the keyboard alone: a controller that they press joins as a new player. See device.
const KEYBOARD_ONLY := -2

## Lobby gives each player a number of their own. It stays the same while the player is in the lobby.
var id := 0
## The player's place in Seat.all on their own machine. On the host, a player from another machine keeps the place
## that their machine gave. On a machine that joins, a player on another machine has -1.
var seat := -1
var on_this_machine := true
## The name of the player's machine. It shows on the card of a player on another machine.
var machine := ""
## The number of the player's machine, as the connection gives it: the host is 0, and so is a game offline. A lobby
## that the host sends says which players are on this machine by it. See Lobby.apply_dict().
var machine_number := 0
## The kind of ship. See ShipKinds.
var ship_kind := ShipKinds.PLAYER_DEFAULT
## The player's colour, as its place in Palette.COLOURS. Each colour has a hue of its own.
var hue := 0
## How many steps of handicap the player takes. See ShipStats.
var handicap := 0
## The player's controller: its device number, or -1 when they have none yet. For a keyboard player, KEYBOARD_ONLY
## means that they want no controller.
var device := -1
## True when the player plays on the keyboard and mouse.
var keyboard := false
## The name of the player's starter controller layout. See PadLayout.PRESET_ORDER.
var layout := "Default"
## The level that the player votes for, as its place in Levels.ALL.
var level_vote := 0
var ready := false


func to_dict() -> Dictionary:
	return {
		"id": id, "seat": seat, "on_this_machine": on_this_machine, "machine": machine, "machine_number": machine_number,
		"ship_kind": ship_kind,
		"hue": hue, "handicap": handicap, "device": device, "keyboard": keyboard, "layout": layout,
		"level_vote": level_vote, "ready": ready,
	}


## A player from what to_dict() gave. A value that is missing, or of the wrong type, keeps its default.
static func from_dict(data: Dictionary) -> LobbyPlayer:
	var player := LobbyPlayer.new()
	for key: String in player.to_dict():
		if data.has(key) and typeof(data[key]) == typeof(player.get(key)):
			player.set(key, data[key])
		elif data.has(key) and typeof(player.get(key)) == TYPE_INT and data[key] is float:
			# JSON gives every number as a float.
			player.set(key, int(data[key]))
	return player
