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
// The size of each looping axis. 0 means the axis is open and does not loop.
global uniform vec3 noodle_size;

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
