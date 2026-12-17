class_name Seat
extends RefCounted
## One player in the game: their controller, keyboard, colour, and layout.
##
## The seats last when the level changes and when the game goes back to the start screen,
## so that the players stay joined. Seat.all is in player order: the first seat is player 1.

## Everyone who has joined, in player order.
static var all: Array[Seat] = []
## 2 players are side by side when this is true, and stacked when it is false.
static var side_by_side := true

## The player's controller, or -1 when they have none.
var device := -1
## Player 1 also plays with the keyboard and mouse.
var with_keyboard := false
## The index of the player's colour in Palette.COLOURS.
var colour := 0
var layout := Controls.layout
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


## Makes sure there is a player 1 on the keyboard, for a game that starts without the start screen.
static func ensure_first() -> void:
	if all.is_empty():
		join(-1, true)
