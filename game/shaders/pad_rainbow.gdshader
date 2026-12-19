shader_type canvas_item;
// The shimmer of the controller picture: whatever the picture draws in pure magenta, the marker colour, takes a
// rainbow that slides across the screen, as the grid's rainbow slides around the hoop. Other colours stay as drawn.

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

void fragment() {
	if (COLOR.r > 0.95 && COLOR.b > 0.95 && COLOR.g < 0.05) {
		float hue = fract((FRAGCOORD.x + 0.5 * FRAGCOORD.y) / SPAN - TIME * DRIFT);
		COLOR = vec4(mix(rainbow(hue), vec3(1.0), PALE), COLOR.a);
	}
}
