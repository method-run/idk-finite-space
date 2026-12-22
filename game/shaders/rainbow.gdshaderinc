// The rainbow that slides across the screen, as the grid's rainbow slides around the hoop. Whatever a picture draws in
// pure magenta, the marker colour, can take it. See pad_rainbow.gdshader and start_board.gdshader.

// How fast the colours slide, in full colour cycles a second. The same as the grid's.
const float DRIFT = 0.1;
// How white the rainbow is: 0 is full colour, 1 is white. The same as the grid's.
const float PALE = 0.35;
// How far across the screen one full rainbow reaches, in pixels.
const float SPAN = 900.0;

vec3 rainbow(float hue) {
	vec3 k = vec3(0.0, 2.0 / 3.0, 1.0 / 3.0);
	return clamp(abs(fract(hue + k) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}

// True for the marker colour, pure magenta.
bool is_rainbow_marker(vec4 colour) {
	return colour.r > 0.95 && colour.b > 0.95 && colour.g < 0.05;
}

// The colour of the rainbow at a point of the screen, in pixels, at a time, in seconds.
vec3 rainbow_at(vec2 point, float time) {
	float hue = fract((point.x + 0.5 * point.y) / SPAN - time * DRIFT);
	return mix(rainbow(hue), vec3(1.0), PALE);
}
