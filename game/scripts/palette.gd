class_name Palette
extends RefCounted
## The six player colours, and the bot's colour.
##
## Pure blue and red look much darker than yellow, cyan, and green on a dark background.
## So these colours have the same lightness in OKLCH, a colour system that measures lightness the way eyes see it:
## lightness 0.76, chroma up to 0.17. Yellow is lighter, 0.86, because a yellow as dark as the others looks olive.

const NAMES: Array[String] = ["Blue", "Red", "Green", "Yellow", "Cyan", "Magenta"]
const COLOURS: Array[Color] = [
	Color(0.485, 0.706, 0.988),  # blue, hue 255
	Color(0.994, 0.548, 0.502),  # red, hue 27
	Color(0.420, 0.797, 0.383),  # green, hue 142
	Color(0.887, 0.840, 0.196),  # yellow, hue 105
	Color(0.120, 0.786, 0.817),  # cyan, hue 200
	Color(0.925, 0.524, 0.893),  # magenta, hue 330
]
const BOT := Color(0.8, 0.82, 0.86)
## The hue of the bot's energy: orange, apart from the players' first colours.
const BOT_HUE := 0.12


## A player's shots are a lighter tint of their colour.
static func shots(colour: Color) -> Color:
	return colour.lerp(Color.WHITE, 0.35)
