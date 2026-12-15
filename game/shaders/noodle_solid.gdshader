// A lit, solid surface in the bent picture: ships, drones, and markers.
// Copies in the neighbour noodles are see-through, and fainter the further out they are.
shader_type spatial;
// The depth prepass keeps fully visible things solid. Only the faded copies are see-through.
render_mode world_vertex_coords, depth_prepass_alpha;

#include "res://shaders/noodle_bend.gdshaderinc"

uniform vec3 albedo : source_color = vec3(1.0);
uniform vec3 emission : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
// How fast the body moves, for the blue and red shift. The world sets it every frame.
uniform vec3 velocity = vec3(0.0);
// How far the shift changes a body's colour, at the full shift. It is small, so that each player keeps their colour.
const float SHIFT_TINT = 0.3;

varying float visibility;
varying vec3 shift_colour;

void vertex() {
	visibility = noodle_visibility(VERTEX) * noodle_distance_fade(VERTEX);
	float shift = noodle_shift(VERTEX, velocity);
	shift_colour = mix(vec3(1.0), noodle_shift_tint(shift), SHIFT_TINT * abs(shift)) * noodle_beaming(shift);
	VERTEX = noodle_bend(VERTEX, NORMAL);
}

void fragment() {
	if (visibility < 0.01) {
		discard;
	}
	ALBEDO = albedo * shift_colour;
	EMISSION = emission * emission_energy;
	ALPHA = visibility;
}
