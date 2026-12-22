shader_type canvas_item;
// The shimmer of the controller picture: whatever the picture draws in pure magenta, the marker colour, takes a
// rainbow that slides across the screen, as the grid's rainbow slides around the hoop. Other colours stay as drawn.

#include "res://shaders/rainbow.gdshaderinc"

void fragment() {
	if (is_rainbow_marker(COLOR)) {
		COLOR = vec4(rainbow_at(FRAGCOORD.xy, TIME), COLOR.a);
	}
}
