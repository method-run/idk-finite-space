class_name Match
extends RefCounted
## How a game is won: the rule that Setup.win_rule gives, for every ship in it, players and bots.
## - none: the game goes on until player 1 ends it.
## - kills: the first ship to destroy win_count ships wins. Destroying yourself takes a kill away.
## - lives: each ship has win_count lives. A ship that loses its last life does not come back. The last ship that
##   still flies wins. With one ship, the game ends when it loses its last life, and nobody wins.
## Game tells the match when a ship is destroyed, and the match says when the game is over, and who won.

## The rule and the count, from Setup when the game starts.
var rule := &"none"
var count := 0
## True when the game is over. Then the match counts nothing more.
var over := false
## The ship that won, or null when nobody won.
var winner: Ship = null

## Kills and lost lives, by ship.
var _kills := {}
var _deaths := {}


func _init(win_rule := Setup.win_rule, win_count := Setup.win_count) -> void:
	rule = win_rule
	count = win_count


## A body was destroyed. ships is every ship in the game. Returns true when this ends the game.
func note_destroyed(shooter: Ship, body: Body, ships: Array[Ship]) -> bool:
	if over or rule == &"none" or not body is Ship:
		return false
	var ship := body as Ship
	_deaths[ship] = _deaths.get(ship, 0) + 1
	if shooter != null and shooter in ships:
		_kills[shooter] = _kills.get(shooter, 0) + (-1 if shooter == ship else 1)
	match rule:
		&"kills":
			if shooter != null and shooter != ship and kills(shooter) >= count:
				_end(shooter)
		&"lives":
			if lives_left(ship) <= 0:
				ship.stay_destroyed()
			_end_when_one_flies(ships)
	return over


## Online: a player left the game. Under the lives rule, they no longer fly, so the last ship that flies may win.
## Returns true when this ends the game.
func note_left(ships: Array[Ship]) -> bool:
	if over or rule != &"lives":
		return false
	_end_when_one_flies(ships)
	return over


## Under the lives rule: ends the game when one ship flies, or none. A ship whose player left does not fly.
func _end_when_one_flies(ships: Array[Ship]) -> void:
	var flying := ships.filter(func(each: Ship) -> bool: return lives_left(each) > 0 and not each.gone)
	if flying.size() <= 1:
		_end(flying[0] if flying.size() == 1 and ships.size() > 1 else null)


## How many kills a ship has in this match.
func kills(ship: Ship) -> int:
	return _kills.get(ship, 0)


## How many lives a ship has left. Under the lives rule only.
func lives_left(ship: Ship) -> int:
	return count - _deaths.get(ship, 0)


## A ship leaves the game: it no longer counts as flying.
func forget(ship: Ship) -> void:
	_kills.erase(ship)
	_deaths.erase(ship)


## The short text for a ship's corner: its count toward the win.
func status(ship: Ship) -> String:
	match rule:
		&"kills":
			return "First to %d: %d" % [count, kills(ship)]
		&"lives":
			var left := lives_left(ship)
			return "Out" if left <= 0 else "Lives %d of %d" % [left, count]
	return ""


## Online, on a joiner: takes a ship's kills and lost lives from the host's match.
func set_counts(ship: Ship, ship_kills: int, lost: int) -> void:
	_kills[ship] = ship_kills
	_deaths[ship] = lost


## Online, on a joiner: the host's match is over, and won_by won it, or nobody when null.
func end_with(won_by: Ship) -> void:
	_end(won_by)


func _end(won_by: Ship) -> void:
	over = true
	winner = won_by
