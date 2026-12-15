class_name Energy
extends RefCounted
## The colour of energy. Each ship's bolts, shield, and ribbon have one colour: a hue on the colour wheel, from 0
## to 1. The pilot sweeps it around the wheel. Drones and their shards have colours too.
##
## A shield, and a ribbon, block light by how close its colour is to theirs. Within the same-colour arc, they block
## all of it. From there, the share falls in a straight line to nothing for the opposite colour, half the wheel
## away.

## The same-colour arc: an eighth of the wheel, 45 degrees, centred on the hue. So a colour up to 22.5 degrees
## away counts as the same.
const SAME_ARC := 1.0 / 8.0
## How long holding a sweep takes to go once around the wheel, in seconds.
const SWEEP_TIME := 2.0
## How saturated and how light energy colours are, in OKHSL, a colour space where every hue at one lightness
## looks as light. They are strong and fairly dark, so that each colour is clear, and overlapping light does not
## turn white too soon.
const SATURATION := 1.0
const LIGHTNESS := 0.6


## How far apart two hues are on the wheel, from 0 for the same to 0.5 for opposite colours.
static func distance(a: float, b: float) -> float:
	return absf(fposmod(a - b + 0.5, 1.0) - 0.5)


## The share of light of one hue that a shield or ribbon of another blocks, from 0 to 1.
static func block(shield_hue: float, light_hue: float) -> float:
	var apart := distance(shield_hue, light_hue)
	var same := SAME_ARC / 2.0
	if apart <= same:
		return 1.0
	return clampf((0.5 - apart) / (0.5 - same), 0.0, 1.0)


## The colour of energy of a hue.
static func colour(hue: float) -> Color:
	return Color.from_ok_hsl(fposmod(hue, 1.0), SATURATION, LIGHTNESS)


## The hue of a colour, for a ship's first energy colour: the hue of its player colour.
static func hue_of(of_colour: Color) -> float:
	return of_colour.ok_hsl_h
