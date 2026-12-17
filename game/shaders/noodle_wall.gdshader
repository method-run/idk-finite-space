// A hue wall, in the bent picture: a sheet of colour that hides most of what is behind it, as paint does, and not
// light that adds to it. Its vertex colour holds the colour, and its alpha how opaque it is there.
// See game/scripts/hue_walls.gd.
shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_mix, cull_disabled, depth_draw_always, shadows_disabled;

#include "res://shaders/noodle_bend.gdshaderinc"

varying float brightness;
varying vec4 tint;

void vertex() {
	VERTEX = noodle_copy_step(VERTEX, INSTANCE_CUSTOM);
	tint = COLOR;
	brightness = noodle_visibility(VERTEX) * noodle_distance_fade(VERTEX);
	VERTEX = noodle_bend(VERTEX, NORMAL);
}

void fragment() {
	ALBEDO = tint.rgb;
	ALPHA = tint.a * brightness;
}
