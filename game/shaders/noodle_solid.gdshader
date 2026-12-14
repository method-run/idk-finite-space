// A lit, solid surface in the bent picture: ships, drones, and markers.
shader_type spatial;
render_mode world_vertex_coords;

#include "res://shaders/noodle_bend.gdshaderinc"

uniform vec3 albedo : source_color = vec3(1.0);
uniform vec3 emission : source_color = vec3(0.0);
uniform float emission_energy = 0.0;

void vertex() {
	VERTEX = noodle_bend(VERTEX, NORMAL);
}

void fragment() {
	ALBEDO = albedo;
	EMISSION = emission * emission_energy;
}
