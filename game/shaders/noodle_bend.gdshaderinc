// Bends the picture of looping space into a hoop, and fades the far copies of the noodle.
//
// The game moves everything in flat space. The long axis (y) loops, so this code
// bends that axis into a circle around the player: a straight line along y looks
// like a curve that comes back to where it started.
//
// The outside of the hoop is +x. A point that is further out along +x is on a
// bigger circle, so the next copy of the noodle along x is a bigger hoop around this one.
//
// Each player has their own view, so the picture bends around a different ship on each screen.
// Each player has their own copies of everything, and each copy says which player it is for:
// noodle_viewer, from 0 to 3. The world sets each player's values every frame.
instance uniform int noodle_viewer = 0;
// Where each player's ship is.
global uniform vec3 noodle_player_0;
global uniform vec3 noodle_player_1;
global uniform vec3 noodle_player_2;
global uniform vec3 noodle_player_3;
// 1 draws the long axis as a closed hoop. 0 draws it straight: the flat view.
// Values between are for the change from one view to the other. Each player chooses their own.
global uniform float noodle_curve_0;
global uniform float noodle_curve_1;
global uniform float noodle_curve_2;
global uniform float noodle_curve_3;
// 1 while the player looks from outside, 0 in the cockpit.
global uniform float noodle_outside_0;
global uniform float noodle_outside_1;
global uniform float noodle_outside_2;
global uniform float noodle_outside_3;
// How fast each player's ship moves, for the blue and red shift.
global uniform vec3 noodle_velocity_0;
global uniform vec3 noodle_velocity_1;
global uniform vec3 noodle_velocity_2;
global uniform vec3 noodle_velocity_3;
// The game's own "speed of light", in metres a second: a speed toward or away from the viewer
// of this much gives the full blue or red shift. From Space.LIGHT_SPEED.
global uniform float noodle_light_speed;
// The size of each looping axis. 0 means the axis is open and does not loop.
global uniform vec3 noodle_size;
// Ships, drones, bolts, and dust are full up to noodle_draw_from metres away, and gone at noodle_draw_to.
// The world sets these from Space.DRAW_FROM and Space.DRAW_TO.
global uniform float noodle_draw_from;
global uniform float noodle_draw_to;
// The grid fades between these distances, measured in the bent picture. From Space.GRID_DRAW_FROM and GRID_DRAW_TO.
global uniform float noodle_grid_draw_from;
global uniform float noodle_grid_draw_to;

// The far copies of a mesh are one MultiMesh, with the step to each copy's own noodle in its custom data, and 1 in
// its alpha. This moves a point of the copy by its step. Call it first in vertex(), with INSTANCE_CUSTOM.
// Other MultiMeshes, such as bolts, keep 0 in the alpha. See game/scripts/images.gd.
vec3 noodle_copy_step(vec3 world, vec4 custom) {
	return custom.a > 0.5 ? world + custom.xyz : world;
}

// The ship of the player that this copy is drawn for.
vec3 noodle_player() {
	if (noodle_viewer == 1) {
		return noodle_player_1;
	}
	if (noodle_viewer == 2) {
		return noodle_player_2;
	}
	if (noodle_viewer == 3) {
		return noodle_player_3;
	}
	return noodle_player_0;
}

// How fast the ship of the player that this copy is drawn for moves.
vec3 noodle_viewer_velocity() {
	if (noodle_viewer == 1) {
		return noodle_velocity_1;
	}
	if (noodle_viewer == 2) {
		return noodle_velocity_2;
	}
	if (noodle_viewer == 3) {
		return noodle_velocity_3;
	}
	return noodle_velocity_0;
}

// 1 while the player that this copy is drawn for looks from outside.
float noodle_outside() {
	if (noodle_viewer == 1) {
		return noodle_outside_1;
	}
	if (noodle_viewer == 2) {
		return noodle_outside_2;
	}
	if (noodle_viewer == 3) {
		return noodle_outside_3;
	}
	return noodle_outside_0;
}

// The curve of the view of the player that this copy is drawn for.
float noodle_curve() {
	if (noodle_viewer == 1) {
		return noodle_curve_1;
	}
	if (noodle_viewer == 2) {
		return noodle_curve_2;
	}
	if (noodle_viewer == 3) {
		return noodle_curve_3;
	}
	return noodle_curve_0;
}

vec3 noodle_bend(vec3 world, inout vec3 normal) {
	float long_size = noodle_size.y;
	if (long_size <= 0.0) {
		return world;
	}
	vec3 player = noodle_player();
	float curve = noodle_curve();
	vec3 d = world - player;
	// Take the shortest way around the loop to this point.
	d.y -= long_size * round(d.y / long_size);
	if (curve < 0.001) {
		return player + d;
	}
	// A weaker curve is a bigger circle, so the ends of the noodle do not meet.
	// noodle_along_fade() hides the gap between them.
	float radius = long_size / (TAU * curve);
	float angle = d.y / radius;
	float from_centre = radius + d.x;
	float c = cos(angle);
	float s = sin(angle);
	normal = vec3(normal.x * c - normal.y * s, normal.x * s + normal.y * c, normal.z);
	return player + vec3(from_centre * c - radius, from_centre * s, d.z);
}

// How strong something is at a distance, in short lengths of the noodle.
// The same curve is Space.fade() in game/scripts/space.gd. Change both together.
float noodle_fade(float short_lengths) {
	if (short_lengths <= 0.5) {
		return 1.0;
	}
	if (short_lengths <= 1.0) {
		return mix(1.0, 0.4, (short_lengths - 0.5) / 0.5);
	}
	if (short_lengths <= 2.0) {
		return mix(0.4, 0.12, short_lengths - 1.0);
	}
	return max(mix(0.12, 0.0, (short_lengths - 2.0) / 0.5), 0.0);
}

// The shortest looping axis, or 0 in open space.
float noodle_short_size() {
	if (noodle_size.x <= 0.0 || noodle_size.z <= 0.0) {
		return 0.0;
	}
	return min(noodle_size.x, noodle_size.z);
}

// When the long axis is not a closed hoop, its two ends do not meet: the far end is a cut.
// This fades things out before the cut, so the flat view looks like a long tunnel that fades into the distance.
float noodle_along_fade(vec3 world) {
	float curve = noodle_curve();
	if (noodle_size.y <= 0.0 || curve > 0.999) {
		return 1.0;
	}
	float half_long = noodle_size.y / 2.0;
	float along = world.y - noodle_player().y;
	along -= noodle_size.y * round(along / noodle_size.y);
	float fade_from = half_long * mix(0.5, 1.0, curve);
	return 1.0 - smoothstep(fade_from, half_long, abs(along));
}

// How visible a point is: full in the player's own copy of the noodle, fainter in each copy further out sideways.
// Call it before noodle_bend, with the flat position.
float noodle_visibility(vec3 world) {
	if (noodle_short_size() <= 0.0) {
		return 1.0;
	}
	vec3 d = abs(world - noodle_player());
	return noodle_fade(max(d.x / noodle_size.x, d.z / noodle_size.z)) * noodle_along_fade(world);
}

// Fades ships, drones, bolts, and dust past the shot range, so that what you can not hit is not drawn.
// The outside view shows the whole hoop, so it does not fade them. Call it before noodle_bend.
float noodle_distance_fade(vec3 world) {
	if (noodle_size.y <= 0.0 || noodle_outside() > 0.5) {
		return 1.0;
	}
	vec3 d = world - noodle_player();
	d.y -= noodle_size.y * round(d.y / noodle_size.y);
	return 1.0 - smoothstep(noodle_draw_from, noodle_draw_to, length(d));
}

// Fades the grid far away, measured in the bent picture. Call it after noodle_bend, with the bent position.
float noodle_grid_distance_fade(vec3 bent) {
	if (noodle_size.y <= 0.0 || noodle_outside() > 0.5) {
		return 1.0;
	}
	return 1.0 - smoothstep(noodle_grid_draw_from, noodle_grid_draw_to, length(bent - noodle_player()));
}

// The blue and red shift of a point that moves at velocity, seen from the player's ship:
// -1 is the full blue shift (coming closer fast), 1 the full red shift (going away fast), 0 none.
// The same as Space.shift() in game/scripts/space.gd: change both together. Call it before noodle_bend.
float noodle_shift(vec3 world, vec3 velocity) {
	vec3 d = world - noodle_player();
	if (noodle_size.y > 0.0) {
		d.y -= noodle_size.y * round(d.y / noodle_size.y);
	}
	float distance = length(d);
	if (distance < 0.01 || noodle_light_speed <= 0.0) {
		return 0.0;
	}
	return clamp(dot(velocity - noodle_viewer_velocity(), d / distance) / noodle_light_speed, -1.0, 1.0);
}

// Lays the shift's colour over a thing's own colour: blue for coming closer, red for going away.
// The blue or red keeps the brightness of the colour under it. strength is how much of the colour the full shift
// covers: 1 covers it all, and less lets the colour under it show through.
vec3 noodle_shift_over(vec3 colour, float shift, float strength) {
	vec3 luma = vec3(0.2126, 0.7152, 0.0722);
	vec3 hue = shift < 0.0 ? vec3(0.2, 0.45, 1.0) : vec3(1.0, 0.25, 0.15);
	vec3 shifted = hue * dot(colour, luma) / dot(hue, luma);
	return mix(colour, shifted, strength * abs(shift));
}

// Turns a colour's hue round the colour wheel by this share of a full turn, in OKLab, where equal turns look equal.
// Its lightness and its strength stay the same. colour is in linear values. A positive turn goes from red toward
// yellow, green, and blue: the way light shifts as its source comes closer.
vec3 noodle_hue_turn(vec3 colour, float turn) {
	vec3 lms = pow(max(mat3(vec3(0.4122214708, 0.2119034982, 0.0883024619), vec3(0.5363325363, 0.6806995451, 0.2817188376),
			vec3(0.0514459929, 0.1073969566, 0.6299787005)) * colour, vec3(0.0)), vec3(1.0 / 3.0));
	vec3 lab = mat3(vec3(0.2104542553, 1.9779984951, 0.0259040371), vec3(0.7936177850, -2.4285922050, 0.7827717662),
			vec3(-0.0040720468, 0.4505937099, -0.8086757660)) * lms;
	float angle = turn * 6.28318530718;
	lab.yz = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * lab.yz;
	lms = mat3(vec3(1.0, 1.0, 1.0), vec3(0.3963377774, -0.1055613458, -0.0894841775),
			vec3(0.2158037573, -0.0638541728, -1.2914855480)) * lab;
	lms = lms * lms * lms;
	vec3 turned = mat3(vec3(4.0767416621, -1.2684380046, -0.0041960863), vec3(-3.3077115913, 2.6097574011, -0.7034186147),
			vec3(0.2309699292, -0.3413193965, 1.7076147010)) * lms;
	return max(turned, vec3(0.0));
}

// Things coming closer look brighter, and things going away dimmer, as real light does.
float noodle_beaming(float shift) {
	return clamp(1.0 - 0.45 * shift, 0.5, 1.5);
}

// A rainbow colour, with hue from 0 to 1 once around.
vec3 noodle_rainbow(float hue) {
	vec3 k = vec3(0.0, 2.0 / 3.0, 1.0 / 3.0);
	return clamp(abs(fract(hue + k) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}

// A ship that falls into the black hole, at the centre, stretches into a cone that points at the hole, and shrinks.
// The ship sets these. fall goes from 0, where it can still fly out, to 1 at the black sphere.
uniform float fall = 0.0;
uniform vec3 fall_centre = vec3(0.0);
// How far the cone's tip reaches toward the hole, in metres, and the ship's radius.
uniform float fall_length = 0.0;
uniform float fall_reach = 1.0;
// How big the ship is at the black sphere.
const float FALL_SMALLEST = 0.25;
// For the image that lingers at the black sphere after a ship goes through: from 0 to 1, it shrinks to nothing,
// reddens, and fades.
uniform float fall_fade = 0.0;

vec3 noodle_fall_stretch(vec3 point) {
	float to_hole = length(fall_centre);
	if (fall <= 0.0 || to_hole < 0.001) {
		return point;
	}
	vec3 way = -fall_centre / to_hole;
	vec3 offset = (point - fall_centre) * mix(1.0, FALL_SMALLEST, fall) * (1.0 - fall_fade);
	float along = dot(offset, way);
	vec3 across = offset - way * along;
	// 0 at the back of the ship, seen from the hole, and 1 at the front. The front reaches out and narrows to a tip.
	float front = clamp(along / fall_reach * 0.5 + 0.5, 0.0, 1.0);
	along += front * front * fall_length * (1.0 - fall_fade);
	across *= 1.0 - front * fall;
	return fall_centre + way * along + across;
}
