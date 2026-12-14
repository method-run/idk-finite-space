// A lit, solid surface in the bent picture: ships, drones, and markers.
// Copies in the neighbour noodles are see-through, and fainter the further out they are.
shader_type spatial;
// The depth prepass keeps fully visible things solid. Only the faded copies are see-through.
render_mode world_vertex_coords, depth_prepass_alpha;

#include "res://shaders/noodle_bend.gdshaderinc"

uniform vec3 albedo : source_color = vec3(1.0);
uniform vec3 emission : source_color = vec3(0.0);
uniform float emission_energy = 0.0;

varying float visibility;

void vertex() {
	visibility = noodle_visibility(VERTEX) * noodle_distance_fade(VERTEX);
	VERTEX = noodle_bend(VERTEX, NORMAL);
}

void fragment() {
	if (visibility < 0.01) {
		discard;
	}
	ALBEDO = albedo;
	EMISSION = emission * emission_energy;
	ALPHA = visibility;
}
