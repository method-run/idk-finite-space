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
// The grid: it fades far away by its own, larger distances, and it is brighter from outside, so that the whole hoop shows.
// At rest it is a faint rainbow once around the hoop. As the player speeds up, the rainbow changes into the blue and red shift.
uniform bool is_grid = false;
// How fast the thing moves, for the blue and red shift. Dust and the grid stand still. Bolts move at bolt_speed,
// along their own length.
uniform vec3 velocity = vec3(0.0);
uniform float bolt_speed = 0.0;
// How much of a bolt's colour the full shift changes. Bolts keep some of their player's colour.
const float BOLT_SHIFT_TINT = 0.6;
// The player's speed, in metres a second, at which the grid's rainbow has changed all the way into the shift.
const float RAINBOW_GONE_AT = 20.0;
// How fast the rainbow's colours slide around the hoop, in full colour cycles a second. It never stops.
const float RAINBOW_DRIFT = 0.05;
// How white the rainbow is: 0 is full colour, 1 is white.
const float RAINBOW_PALE = 0.35;
// The slow wave of brightness along the grid's lines: how strong it is, how fast it moves, and how long it is.
const float WAVE_STRENGTH = 0.25;
const float WAVE_SPEED = 1.5;
const float WAVE_LENGTH = 120.0;

// The distance from the player within which bolts that have travelled fade out.
// A copy of the player's own bolt can pass right by the cockpit, and must not fill the screen.
const float NEAR_COCKPIT = 5.0;

varying float brightness;
varying vec3 tint;
varying float fade_near_camera;

void vertex() {
	tint = COLOR.rgb;
	vec3 moving = velocity;
	if (is_bolt) {
		// A bolt is drawn along its second axis, in the direction that it flies.
		moving = normalize(MODEL_MATRIX[1].xyz) * bolt_speed;
	}
	float shift = noodle_shift(VERTEX, moving);
	if (is_grid) {
		vec3 rainbow = mix(noodle_rainbow(fract(VERTEX.y / max(noodle_size.y, 1.0) - TIME * RAINBOW_DRIFT)), vec3(1.0), RAINBOW_PALE);
		float moving_fast = clamp(length(noodle_viewer_velocity()) / RAINBOW_GONE_AT, 0.0, 1.0);
		tint = mix(rainbow, noodle_shift_tint(shift), moving_fast);
		tint *= 1.0 - WAVE_STRENGTH + WAVE_STRENGTH * sin(TIME * WAVE_SPEED - VERTEX.y * TAU / WAVE_LENGTH);
	} else if (is_bolt) {
		tint = mix(tint, tint * noodle_shift_tint(shift), BOLT_SHIFT_TINT * abs(shift));
	} else {
		tint *= noodle_shift_tint(shift);
	}
	tint *= noodle_beaming(shift);
	brightness = noodle_visibility(VERTEX);
	if (!is_grid) {
		brightness *= noodle_distance_fade(VERTEX);
	}
	fade_near_camera = 0.0;
	if (is_bolt) {
		brightness *= INSTANCE_CUSTOM.r;
		fade_near_camera = INSTANCE_CUSTOM.g > NEAR_COCKPIT ? 1.0 : 0.0;
	}
	VERTEX = noodle_bend(VERTEX, NORMAL);
	if (is_grid) {
		brightness *= noodle_grid_distance_fade(VERTEX) * mix(1.0, 3.0, noodle_outside());
	}
}

void fragment() {
	float near = 1.0;
	if (fade_near_camera > 0.5) {
		// VERTEX here is the position seen from the camera.
		near = smoothstep(1.0, NEAR_COCKPIT, length(VERTEX));
	}
	ALBEDO = colour * tint * strength * brightness * near;
}
