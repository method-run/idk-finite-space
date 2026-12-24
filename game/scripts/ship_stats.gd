class_name ShipStats
extends RefCounted
## What a ship can do: one set of numbers, so that a handicap, a bot's difficulty, and later new kinds of ship are
## each just another set. apply() gives them to a ship.
##
## To make another number part of the stats, add it here, read it in for_player(), and set it in apply().

## How big the ship is. A bigger ship is an easier target. It shapes the ship, so it is given when the ship is made:
## see Game._add_ship().
var size := 1.0
var max_speed := 45.0
var max_turn_rate := 2.5
## Damage that the ship's bolts do in a second of fire. 1.0 destroys a ship with no handicap in a second.
var damage_per_second := 1.0
## Damage to the ship is divided by this. 2.0 means the ship lasts twice as long.
var toughness := 1.0

## Each step of handicap gives this much more toughness and damage. Steps go from 0 to MOST_HANDICAP.
const HANDICAP_STEP := 0.25
const MOST_HANDICAP := 4


## A player's ship, with no handicap: what Ship has by itself.
static func for_player() -> ShipStats:
	var ship := Ship.new()
	var stats := ShipStats.new()
	stats.size = ship.size
	stats.max_speed = ship.max_speed
	stats.max_turn_rate = ship.max_turn_rate
	stats.damage_per_second = ship.damage_per_second
	stats.toughness = ship.toughness
	ship.free()
	return stats


## The easiest bot: big, slow, slow to turn, and weak.
static func easiest_bot() -> ShipStats:
	var stats := ShipStats.new()
	stats.size = 2.5
	stats.max_speed = 18.0
	stats.max_turn_rate = 1.2
	stats.damage_per_second = 0.05
	return stats


## A bot with this skill, from 0 to 1: from the easiest bot to a player's ship. Damage grows by the same factor at
## each step. See Setup.skill().
static func for_bot(skill: float) -> ShipStats:
	var easiest := easiest_bot()
	var player := for_player()
	var stats := ShipStats.new()
	stats.size = lerpf(easiest.size, player.size, skill)
	stats.max_speed = lerpf(easiest.max_speed, player.max_speed, skill)
	stats.max_turn_rate = lerpf(easiest.max_turn_rate, player.max_turn_rate, skill)
	stats.damage_per_second = easiest.damage_per_second * pow(player.damage_per_second / easiest.damage_per_second, skill)
	stats.toughness = lerpf(easiest.toughness, player.toughness, skill)
	return stats


## How much a handicap of this many steps multiplies toughness and damage: 1.0 for none, 2.0 for the most.
static func handicap_factor(steps: int) -> float:
	return 1.0 + clampi(steps, 0, MOST_HANDICAP) * HANDICAP_STEP


## These stats with a handicap of this many steps: tougher, and more damage.
func with_handicap(steps: int) -> ShipStats:
	var factor := handicap_factor(steps)
	var stats := ShipStats.new()
	stats.size = size
	stats.max_speed = max_speed
	stats.max_turn_rate = max_turn_rate
	stats.damage_per_second = damage_per_second * factor
	stats.toughness = toughness * factor
	return stats


## Gives these stats to a ship, all but its size. In Snake, every ship then takes Snake's own speed and turns.
func apply(ship: Ship) -> void:
	ship.max_speed = max_speed
	ship.max_turn_rate = max_turn_rate
	ship.damage_per_second = damage_per_second
	ship.toughness = toughness
	if Levels.is_top_down():
		TopDown.fit_turns(ship)
	if Snake.active():
		Snake.fit(ship)
