shader_type canvas_item;
render_mode blend_add, unshaded;
// Blobs of light that intrude from outside the edges of one player's screen, toward sounds (see Aura).
// Each blob's centre is just outside the screen, so only its inner part shows. Its outline wobbles,
// and the colours of blobs that overlap add together.

const int MOST_BLOBS = 16;

// For each blob: x and y are its centre in pixels, z its radius in pixels, and w a number of its own,
// so that each blob wobbles in its own way.
uniform vec4 blob_places[MOST_BLOBS];
// For each blob: its colour, as bright as the sound is loud.
uniform vec3 blob_colours[MOST_BLOBS];
uniform int blob_count = 0;
// The size of the screen, in pixels.
uniform vec2 size_px = vec2(640.0, 360.0);

void fragment() {
	vec2 p = UV * size_px;
	vec3 colour = vec3(0.0);
	for (int i = 0; i < blob_count; i++) {
		vec4 place = blob_places[i];
		vec2 d = p - place.xy;
		float angle = atan(d.y, d.x);
		float seed = place.w;
		float wobble = 1.0 + 0.16 * sin(3.0 * angle + TIME * 1.3 + seed) + 0.09 * sin(5.0 * angle - TIME * 0.9 + seed * 2.3);
		float r = length(d) / (place.z * wobble);
		colour += blob_colours[i] * exp(-2.5 * r * r) * (1.0 - smoothstep(0.8, 1.0, r));
	}
	COLOR = vec4(min(colour, vec3(1.0)), 1.0);
}
