// Light that adds to what is behind it, in the bent picture: beams, dust, and the grid.
// The light fades with sideways distance from the player, so far copies of the noodle are faint.
shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://shaders/noodle_bend.gdshaderinc"

uniform vec3 colour : source_color = vec3(1.0);
uniform float strength = 1.0;
// Sideways distance where the fade starts. 0 means no fade.
uniform float fade_start = 0.0;
uniform float fade_length = 1.0;

varying float fade;

void vertex() {
	fade = 1.0;
	if (fade_start > 0.0) {
		float sideways = length((VERTEX - noodle_player).xz);
		fade = clamp(1.0 - (sideways - fade_start) / fade_length, 0.0, 1.0);
	}
	VERTEX = noodle_bend(VERTEX, NORMAL);
}

void fragment() {
	ALBEDO = colour * strength * fade;
}
