// The cubes of a cube tail, in the bent picture: small boxes of light in the colour of the energy that laid them.
// Light adds to what is behind it, as for ribbons. Each cube's edges are brighter than its faces, and both sides
// show, so it reads as a box.
// Each cube carries its tail's number, where its band of light is, and when it was laid. The shader keeps when each
// tail fades, so the game does not touch the cubes when a tail stops. See game/scripts/cube_tail.gd.
shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://shaders/noodle_bend.gdshaderinc"

// How many tails can have cubes at once. See CubeTail.MOST_TAILS.
const int MOST_TAILS = 128;

// How bright the cubes are. A ribbon's strength is 0.45.
uniform float strength = 0.45;
// The game's time now, in seconds, and how long a cube takes to fade out. See Ribbons.FADE_TIME.
uniform float now = 0.0;
uniform float fade_time = 0.4;
// For each tail: when its cubes have faded out, less when each was laid. Very large while the tail burns.
uniform float tail_fades[MOST_TAILS];
// How far the bands of light have flowed along the tail, as a share of a band, as on a ribbon. See Ribbons._band().
uniform float band_flow = 0.0;
// How bright a cube's faces are, next to its edges.
const float FACE = 0.2;
// How wide a cube's bright edges are, as a share of its half edge. Far away, they are at least a pixel and a half.
const float EDGE_WIDTH = 0.16;

varying vec3 tint;
varying float brightness;
// Where the point is on its cube: from -0.5 to 0.5 along each axis.
varying vec3 corner;

void vertex() {
	// Each cube's custom data: its tail's number, or -1 for a free slot (r); where its band of light is (g); and when
	// it was laid (b). Its alpha is 0, so no copy step moves it. Images moves the copies of the whole drawing.
	float shine = 0.0;
	if (INSTANCE_CUSTOM.r >= 0.0) {
		int tail = clamp(int(INSTANCE_CUSTOM.r + 0.5), 0, MOST_TAILS - 1);
		shine = clamp((tail_fades[tail] + INSTANCE_CUSTOM.b - now) / fade_time, 0.0, 1.0);
	}
	// Each copy of the noodle draws every cube, and most are too far away to see. The cube's middle says if it shows.
	vec3 middle = MODEL_MATRIX[3].xyz;
	float seen = shine > 0.0 ? noodle_visibility(middle) * noodle_distance_fade(middle) : 0.0;
	corner = vec3(UV, UV2.x);
	tint = vec3(0.0);
	brightness = 0.0;
	if (seen <= 0.0) {
		// A cube that does not show shrinks to a point, which draws nothing: one that has faded out, is too far
		// away, or is a free slot.
		VERTEX = middle;
	} else {
		float band = 0.75 + 0.25 * sin(TAU * (INSTANCE_CUSTOM.g + band_flow));
		// The cubes stand still, as ribbons do: only the player's own speed shifts their colour.
		float shift = noodle_shift(VERTEX, vec3(0.0));
		tint = noodle_shift_over(COLOR.rgb * shine * band, shift, 1.0) * noodle_beaming(shift);
		brightness = noodle_visibility(VERTEX) * noodle_distance_fade(VERTEX);
		VERTEX = noodle_bend(VERTEX, NORMAL);
	}
}

void fragment() {
	// On a face, the largest distance from the middle along an axis is 1. The second largest is 1 on an edge.
	vec3 from_middle = abs(corner) * 2.0;
	float largest = max(from_middle.x, max(from_middle.y, from_middle.z));
	float smallest = min(from_middle.x, min(from_middle.y, from_middle.z));
	float toward_edge = from_middle.x + from_middle.y + from_middle.z - largest - smallest;
	float width = max(EDGE_WIDTH, fwidth(toward_edge) * 1.5);
	float edge = smoothstep(1.0 - width, 1.0, toward_edge);
	ALBEDO = tint * strength * brightness * mix(FACE, 1.0, edge);
}
