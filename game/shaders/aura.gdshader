shader_type canvas_item;
render_mode blend_add, unshaded;
// The glow on the edges of one player's screen that shows where sounds come from, in split screen.
// Each edge has a colour: the colours of its sounds added together, as bright as they are loud.
// The glow wobbles, and never reaches further into the screen than WIDTH.

uniform vec3 left_colour = vec3(0.0);
uniform vec3 right_colour = vec3(0.0);
uniform vec3 top_colour = vec3(0.0);
uniform vec3 bottom_colour = vec3(0.0);
// The size of the screen, in pixels.
uniform vec2 size_px = vec2(640.0, 360.0);

// The furthest that a glow reaches into the screen, in pixels, at full strength.
const float WIDTH = 36.0;

float strength_of(vec3 colour) {
	return clamp(max(colour.r, max(colour.g, colour.b)), 0.0, 1.0);
}

// How bright one edge's glow is, at distance pixels from the edge and at along pixels along it.
float glow(float distance, float along, float strength, float seed) {
	float wobble = 0.7 + 0.3 * sin(along * 0.043 + TIME * 2.3 + seed) * sin(along * 0.017 - TIME * 1.6 + seed * 2.0);
	float reach = WIDTH * wobble * (0.35 + 0.65 * strength);
	return exp(-distance / (reach * 0.35)) * (1.0 - smoothstep(reach * 0.6, reach, distance));
}

void fragment() {
	vec2 p = UV * size_px;
	vec3 colour = left_colour * glow(p.x, p.y, strength_of(left_colour), 0.0);
	colour += right_colour * glow(size_px.x - p.x, p.y, strength_of(right_colour), 1.7);
	colour += top_colour * glow(p.y, p.x, strength_of(top_colour), 3.1);
	colour += bottom_colour * glow(size_px.y - p.y, p.x, strength_of(bottom_colour), 4.6);
	COLOR = vec4(min(colour, vec3(1.0)), 1.0);
}
