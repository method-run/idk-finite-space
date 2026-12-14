// Light that adds to what is behind it, in the bent picture: beams, dust, and the grid.
// Copies in the neighbour noodles are fainter, the further out they are.
shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://shaders/noodle_bend.gdshaderinc"

uniform vec3 colour : source_color = vec3(1.0);
uniform float strength = 1.0;
// A beam is a line of height 1 along its own y axis, from y = -0.5 at the ship to y = 0.5 at the far end.
// It is as faint as the copy of the ship that fires it, and it gets weaker along its length.
uniform bool is_beam = false;

// The distance from the player within which other beams fade out.
const float NEAR_COCKPIT = 5.0;

varying float brightness;
varying float fade_near_camera;

void vertex() {
	fade_near_camera = 0.0;
	if (is_beam) {
		vec3 start = (MODEL_MATRIX * vec4(0.0, -0.5, 0.0, 1.0)).xyz;
		float short_size = noodle_short_size();
		float travelled = short_size > 0.0 ? length(VERTEX - start) / short_size : 0.0;
		brightness = noodle_visibility(start) * noodle_fade(travelled);
		// A beam that starts away from the player, such as a copy of the player's own beam, can pass
		// right by the cockpit. The fragment code fades it out there, so that it does not fill the screen.
		fade_near_camera = distance(start, noodle_player) > NEAR_COCKPIT ? 1.0 : 0.0;
	} else {
		brightness = noodle_visibility(VERTEX);
	}
	VERTEX = noodle_bend(VERTEX, NORMAL);
}

void fragment() {
	float near = 1.0;
	if (fade_near_camera > 0.5) {
		// VERTEX here is the position seen from the camera.
		near = smoothstep(1.0, NEAR_COCKPIT, length(VERTEX));
	}
	ALBEDO = colour * strength * brightness * near;
}
