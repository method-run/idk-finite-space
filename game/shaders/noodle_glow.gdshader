// Light that adds to what is behind it, in the bent picture: bolts, dust, and the grid.
// Copies in the neighbour noodles are fainter, the further out they are.
shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://shaders/noodle_bend.gdshaderinc"

uniform vec3 colour : source_color = vec3(1.0);
uniform float strength = 1.0;
// Bolts are drawn many at once. Each one has its own colour, and its custom data holds
// its strength (r) and how far it has travelled (g). See game/scripts/bolts.gd.
uniform bool is_bolt = false;

// The distance from the player within which bolts that have travelled fade out.
// A copy of the player's own bolt can pass right by the cockpit, and must not fill the screen.
const float NEAR_COCKPIT = 5.0;

varying float brightness;
varying vec3 tint;
varying float fade_near_camera;

void vertex() {
	tint = COLOR.rgb;
	brightness = noodle_visibility(VERTEX);
	fade_near_camera = 0.0;
	if (is_bolt) {
		brightness *= INSTANCE_CUSTOM.r;
		fade_near_camera = INSTANCE_CUSTOM.g > NEAR_COCKPIT ? 1.0 : 0.0;
	}
	VERTEX = noodle_bend(VERTEX, NORMAL);
}

void fragment() {
	float near = 1.0;
	if (fade_near_camera > 0.5) {
		// VERTEX here is the position seen from the camera.
		near = smoothstep(1.0, NEAR_COCKPIT, length(VERTEX));
	}
	ALBEDO = colour * tint * strength * brightness * near;
}
