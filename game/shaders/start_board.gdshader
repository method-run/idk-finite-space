shader_type canvas_item;
// The look of the start screen around the player cards. Pure magenta takes the sliding rainbow, as on the controller
// picture: see pad_rainbow.gdshader. Pure green is the cut-out colour: it shows what is on the screen behind the
// board. So words drawn in it over a fill are holes in the fill, as the word Start is in its button.

#include "res://shaders/rainbow.gdshaderinc"

// The screen as it is before the board draws.
uniform sampler2D behind : hint_screen_texture, filter_linear;

void fragment() {
	if (is_rainbow_marker(COLOR)) {
		COLOR = vec4(rainbow_at(FRAGCOORD.xy, TIME), COLOR.a);
	} else if (COLOR.g > 0.95 && COLOR.r < 0.05 && COLOR.b < 0.05) {
		COLOR = vec4(texture(behind, SCREEN_UV).rgb, COLOR.a);
	}
}
