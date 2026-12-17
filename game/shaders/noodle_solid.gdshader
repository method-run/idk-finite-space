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
// How hard the body rumbles, from 0 to 1: a ship rumbles while its afterburner spools up. It shakes as one piece.
uniform float rumble = 0.0;
// How much of a body's colour the full shift covers. Some of the colour shows through, so that each player keeps it.
const float SHIFT_TINT = 0.7;

varying float visibility;
varying float shift;
varying float beaming;

void vertex() {
	VERTEX = noodle_copy_step(VERTEX, INSTANCE_CUSTOM);
	VERTEX = noodle_fall_stretch(VERTEX);
	visibility = noodle_visibility(VERTEX) * noodle_distance_fade(VERTEX);
	shift = noodle_shift(VERTEX, velocity);
	beaming = noodle_beaming(shift);
	VERTEX += rumble * 0.12 * vec3(sin(TIME * 61.0), sin(TIME * 73.0 + 1.7), sin(TIME * 89.0 + 3.1));
	VERTEX = noodle_bend(VERTEX, NORMAL);
}

void fragment() {
	if (visibility < 0.01) {
		discard;
	}
	ALBEDO = noodle_shift_over(albedo, shift, SHIFT_TINT) * beaming;
	EMISSION = emission * emission_energy;
	ALPHA = visibility * (1.0 - fall_fade);
	// A lingering image of a ship that fell in reddens as it fades.
	ALBEDO = mix(ALBEDO, vec3(0.5, 0.03, 0.0), fall_fade);
}
