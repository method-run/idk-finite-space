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
// Faint lines on the surface, this many metres apart in the world, or none at 0. Inside rock, they show the
// player how fast they move, and which way is which. See Interior.
uniform float grid_spacing = 0.0;
uniform vec3 grid_colour : source_color = vec3(0.6, 0.7, 0.9);
// How hard the body rumbles, from 0 to 1: a ship rumbles while its afterburner spools up. It shakes as one piece.
uniform float rumble = 0.0;
// How much the surface reflects the light around it. 0 keeps a black surface black, as a portal's middle.
uniform float specular_amount = 0.5;
// How much the surface lights itself, as a share of its own colour. The Pretzel has no lamps, so its walls light
// themselves to show their colours. See Pretzel.
uniform float self_light = 0.0;
// A strip of colour along each of the Pretzel's tunnels. Each point of the walls has, in its CUSTOM0, the colour
// that the strip adds there, and how near the wall faces straight away from the core. The strip shows from the first
// edge, and fully from the second. Here, for each pixel, its edges are sharp. See Pretzel.wall_colour_parts().
uniform bool has_strip = false;
uniform vec2 strip_edges = vec2(0.83, 0.86);
// How much of a body's colour the full shift covers. Some of the colour shows through, so that each player keeps it.
const float SHIFT_TINT = 0.7;

varying float visibility;
varying float shift;
varying float beaming;
varying vec3 grid_place;
varying vec3 grid_normal;
varying vec4 strip;

void vertex() {
	strip = has_strip ? CUSTOM0 : vec4(0.0);
	VERTEX = noodle_copy_step(VERTEX, INSTANCE_CUSTOM);
	VERTEX = noodle_fall_stretch(VERTEX);
	visibility = noodle_visibility(VERTEX) * noodle_distance_fade(VERTEX);
	shift = noodle_shift(VERTEX, velocity);
	beaming = noodle_beaming(shift);
	grid_place = VERTEX;
	grid_normal = NORMAL;
	VERTEX += rumble * 0.12 * vec3(sin(TIME * 61.0), sin(TIME * 73.0 + 1.7), sin(TIME * 89.0 + 3.1));
	VERTEX = noodle_bend(VERTEX, NORMAL);
}

void fragment() {
	if (visibility < 0.01) {
		discard;
	}
	// A mesh's vertex colour shades its body colour: the cubes ship darkens its slot and engines with it. A mesh with
	// no vertex colours is white, so it keeps its body colour.
	vec3 colour = COLOR.rgb;
	if (has_strip) {
		colour += strip.rgb * smoothstep(strip_edges.x, strip_edges.y, strip.a);
	}
	ALBEDO = noodle_shift_over(albedo * colour, shift, SHIFT_TINT) * beaming;
	EMISSION = emission * emission_energy;
	SPECULAR = specular_amount;
	ALPHA = visibility * (1.0 - fall_fade);
	// A lingering image of a ship that fell in reddens as it fades.
	ALBEDO = mix(ALBEDO, vec3(0.5, 0.03, 0.0), fall_fade);
	EMISSION += ALBEDO * self_light;
	if (grid_spacing > 0.0) {
		vec3 cells = grid_place / grid_spacing;
		// How far from the nearest line along each axis, in pixels. A face does not show the lines of the axis that it
		// faces along, which would cover it in blotches.
		vec3 apart = abs(fract(cells - 0.5) - 0.5) / max(fwidth(cells), vec3(0.0001));
		apart += abs(normalize(grid_normal)) * 1000.0 * step(0.8, abs(normalize(grid_normal)));
		float line = 1.0 - clamp(min(min(apart.x, apart.y), apart.z), 0.0, 1.0);
		EMISSION += grid_colour * line * 0.35;
	}
}
