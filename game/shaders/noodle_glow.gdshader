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
// It is a faint rainbow once around the hoop, always in motion. The blue and red shift lies over the rainbow.
uniform bool is_grid = false;
// In a ball level, the grid is the ball's wall, and this is its radius. The rainbow and the wave run around the ball,
// and lines fade from a bright near side to a dim far side. 0 in other levels.
uniform float ball_radius = 0.0;
// How fast the thing moves, for the blue and red shift. Dust and the grid stand still. Bolts move at bolt_speed,
// along their own length.
uniform vec3 velocity = vec3(0.0);
uniform float bolt_speed = 0.0;
// A ship's shield: a shell of radius shield_reach around the ship, from the angle shield_front to the angle
// shield_back from the nose. Its mesh is a fixed grid: UV is the way around the ship's long axis, and UV2.x is how
// far a point is from the front edge to the back edge, from 0 to 1. The ship sets these values each frame, and the
// mesh never changes. A reach of 0 hides the shield. See Ship._show_shield().
uniform bool is_shield = false;
uniform float shield_front = 0.0;
uniform float shield_back = 1.0;
uniform float shield_reach = 0.0;
// Bands of light flow across the shield: their phase in radians, and how strongly they show.
uniform float shield_flow = 0.0;
uniform float shield_bands = 0.0;
// How many bands there are to a radian. The same as Ship.SHIELD_BANDS.
const float SHIELD_BANDS = 2.2;
// Seen from straight above, as in a top-down level, the shield is a flat band on the plane of the wings, in place of
// the shell: see Ship.shield_from_above. Its points have 1 in UV2.y. UV.x is a point's side, -1 or 1, and UV.y how far
// out it is, as a share of shield_reach. Its colour is how bright it is. The band is this many times as bright, as it
// is all of the shield that shows.
const float SHIELD_BAND_STRENGTH = 3.0;
// How much of each thing's colour the full shift covers. Some of the colour shows through.
// A bolt's hue only turns, by up to this share of a full turn, so that it keeps the colour of its ship's energy:
// shields block bolts by colour, so players must be able to read it.
const float BOLT_HUE_TURN = 0.05;
const float GRID_SHIFT_TINT = 0.75;
// How fast the rainbow's colours slide around the hoop, in full colour cycles a second. It never stops.
const float RAINBOW_DRIFT = 0.1;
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
varying float keep_hue;

vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}
varying vec3 tint;
varying float fade_near_camera;

void vertex() {
	if (is_shield && UV2.y > 0.5) {
		// The band from above: around the same angles from the nose as the shell, on the plane of the wings. The bands
		// of light make it brighter and dimmer as they flow.
		float theta = mix(shield_front, shield_back, UV2.x);
		VERTEX = (MODEL_MATRIX * vec4(vec3(UV.x * sin(theta), 0.0, -cos(theta)) * shield_reach * UV.y, 1.0)).xyz;
		float band = 0.5 + 0.5 * sin(theta * SHIELD_BANDS * TAU - shield_flow);
		COLOR.rgb *= SHIELD_BAND_STRENGTH * (1.0 + shield_bands * (2.0 * band - 1.0));
	} else if (is_shield) {
		float along = UV2.x;
		float theta = mix(shield_front, shield_back, along);
		VERTEX = (MODEL_MATRIX * vec4(vec3(UV * sin(theta), -cos(theta)) * shield_reach, 1.0)).xyz;
		// The rim of the field is bright, and its middle faint. An edge at the nose or the tail is no edge: the field
		// closes there.
		float near_front = 1.0 - along;
		float front_rim = shield_front < 0.02 ? 0.0 : near_front * near_front * near_front * near_front;
		float back_rim = shield_back > PI - 0.02 ? 0.0 : along * along * along * along;
		float band = 0.5 + 0.5 * sin(theta * SHIELD_BANDS * TAU - shield_flow);
		COLOR.rgb = vec3(clamp(0.02 + 0.98 * max(front_rim, back_rim) + shield_bands * band, 0.0, 1.0));
	}
	VERTEX = noodle_copy_step(VERTEX, INSTANCE_CUSTOM);
	VERTEX = noodle_fall_stretch(VERTEX);
	tint = COLOR.rgb;
	vec3 moving = velocity;
	if (is_bolt) {
		// A bolt is drawn along its second axis, in the direction that it flies.
		moving = normalize(MODEL_MATRIX[1].xyz) * bolt_speed;
	}
	float shift = noodle_shift(VERTEX, moving);
	if (is_grid && ball_radius > 0.0) {
		vec3 d = normalize(VERTEX);
		float hue = fract(atan(d.z, d.x) / TAU + d.y * 0.25 - TIME * RAINBOW_DRIFT);
		tint = noodle_shift_over(mix(noodle_rainbow(hue), vec3(1.0), RAINBOW_PALE), shift, GRID_SHIFT_TINT);
		tint *= 1.0 - WAVE_STRENGTH + WAVE_STRENGTH * sin(TIME * WAVE_SPEED - (d.x + d.y) * 9.0);
		tint *= clamp(1.6 - length(VERTEX - CAMERA_POSITION_WORLD) / ball_radius, 0.25, 1.0);
	} else if (is_grid) {
		vec3 rainbow = mix(noodle_rainbow(fract(VERTEX.y / max(noodle_size.y, 1.0) - TIME * RAINBOW_DRIFT)), vec3(1.0), RAINBOW_PALE);
		tint = noodle_shift_over(rainbow, shift, GRID_SHIFT_TINT);
		tint *= 1.0 - WAVE_STRENGTH + WAVE_STRENGTH * sin(TIME * WAVE_SPEED - VERTEX.y * TAU / WAVE_LENGTH);
	} else if (is_bolt) {
		// A bolt's colour comes from its drawing as it shows on screen (sRGB). Light adds up in linear values, so
		// it is turned to linear first. Otherwise the colour shows paler than the ship's energy colour.
		tint = srgb_to_linear(tint);
		tint = noodle_hue_turn(tint, -shift * BOLT_HUE_TURN);
	} else {
		tint = noodle_shift_over(tint, shift, 1.0);
	}
	tint *= noodle_beaming(shift);
	brightness = noodle_visibility(VERTEX);
	if (!is_grid) {
		brightness *= noodle_distance_fade(VERTEX);
	}
	fade_near_camera = 0.0;
	keep_hue = is_bolt ? 1.0 : 0.0;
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
	vec3 light = colour * tint * strength * brightness * near;
	if (keep_hue > 0.5) {
		// A bright bolt is brighter than the screen can show. Each colour channel would stop at full, which turns
		// the bolt toward white. Scaled down as a whole, it keeps its hue.
		light /= max(1.0, max(light.r, max(light.g, light.b)));
	}
	ALBEDO = light;
}
