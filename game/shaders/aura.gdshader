shader_type canvas_item;
render_mode blend_add, unshaded;
// Blobs of light that intrude from outside the edges of one player's screen, toward sounds (see Aura).
// Each blob's centre is just outside the screen, so only its inner part shows. Its outline wobbles,
// and the colours of blobs that overlap add together. A sound straight behind glows evenly all around
// the screen instead: its ring share says how much of it does.

const int MOST_BLOBS = 16;

// For each blob: x and y are its centre in pixels, z how deep it reaches into the screen, and w how wide it is
// along the edge, both as radii in pixels. A blob is an oval along the edge that it is on.
uniform vec4 blob_places[MOST_BLOBS];
// For each blob: its colour, as bright as the sound is loud.
uniform vec3 blob_colours[MOST_BLOBS];
// For each blob: how much of it glows all around the screen, from 0 to 1, as for a sound straight behind.
uniform float blob_rings[MOST_BLOBS];
// How bright the glow all around is, next to a blob of the same sound: it spreads over every edge.
const float RING_BRIGHTNESS = 0.85;
uniform int blob_count = 0;
// The size of the screen, in pixels.
uniform vec2 size_px = vec2(640.0, 360.0);

void fragment() {
	vec2 p = UV * size_px;
	float to_edge = min(min(p.x, size_px.x - p.x), min(p.y, size_px.y - p.y));
	vec2 from_centre = p - size_px / 2.0;
	float around = atan(from_centre.y, from_centre.x);
	vec3 colour = vec3(0.0);
	for (int i = 0; i < blob_count; i++) {
		vec4 place = blob_places[i];
		vec2 d = p - place.xy;
		// A blob outside the left or right edge lies along it, up and down. Others lie along the top or bottom.
		bool on_side = place.x < 0.0 || place.x > size_px.x;
		vec2 oval = on_side ? vec2(d.x / place.z, d.y / place.w) : vec2(d.x / place.w, d.y / place.z);
		float angle = atan(oval.y, oval.x);
		float seed = float(i) * 1.7;
		float wobble = 1.0 + 0.16 * sin(3.0 * angle + TIME * 1.3 + seed) + 0.09 * sin(5.0 * angle - TIME * 0.9 + seed * 2.3);
		float r = length(oval) / wobble;
		float blob = exp(-2.5 * r * r) * (1.0 - smoothstep(0.8, 1.0, r));
		// The ring reaches in as far as the blob does, and wobbles along the edges.
		float reach = place.z * 0.7 * (1.0 + 0.2 * sin(4.0 * around + TIME * 1.1 + seed) + 0.1 * sin(9.0 * around - TIME * 0.7));
		float e = to_edge / reach;
		float ring = exp(-2.5 * e * e) * (1.0 - smoothstep(0.8, 1.0, e)) * RING_BRIGHTNESS;
		colour += blob_colours[i] * mix(blob, ring, blob_rings[i]);
	}
	COLOR = vec4(min(colour, vec3(1.0)), 1.0);
}
