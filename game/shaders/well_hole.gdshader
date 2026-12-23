shader_type spatial;
// The black hole of the Gravity well, as it looks from straight above: the black shadow, a thin bright ring of light at
// its edge, and the accretion disk around it, face on. The 3D picture traces bent light from a camera with perspective,
// so it does not work from above. This one has the same sizes, colours, and turn. See WellView and BlackHole.
// The disk is as bright as it burns, as BlackHole.disk_heat() says: the brightest part burns most.
// It adds its light, and darkens what is under it by its alpha: the shadow hides the floor under it.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

// The black sphere's radius, in metres. The other sizes are in these radii.
uniform float radius = 6.0;
// The edge of the shadow, where light circles the hole.
uniform float shadow = 2.6;
// The accretion disk's inside and outside edges.
uniform float inner = 2.6;
uniform float outer = 7.0;

varying vec2 local;

void vertex() {
	local = VERTEX.xz / radius;
}

float hash(vec3 q) { q = fract(q * 0.3183099 + 0.1); q *= 17.0; return fract(q.x * q.y * q.z * (q.x + q.y + q.z)); }
float noise(vec3 x) {
	vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float fbm(vec3 x) { float s = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { s += a * noise(x); x *= 2.03; a *= 0.5; } return s; }

// Hot near the inside, cooler outside: white, then yellow, then deep orange. The 3D picture's colours.
vec3 heat(float t) {
	return mix(vec3(1.0, 0.35, 0.08), mix(vec3(1.0, 0.75, 0.4), vec3(1.0, 0.97, 0.9), smoothstep(0.5, 1.0, t)), smoothstep(0.0, 0.6, t));
}

void fragment() {
	float r = length(local);
	float soft = max(fwidth(r), 0.001);
	float dark = 1.0 - smoothstep(shadow - soft, shadow + soft, r);
	// The disk, as the 3D picture draws it: streaks and clumps that turn, faster near the inside.
	float edge = smoothstep(inner, inner + 0.35, r) * (1.0 - smoothstep(outer - (outer - inner) * 0.45, outer, r));
	float t = clamp(1.0 - (r - inner) / (outer - inner), 0.0, 1.0);
	float turn = atan(local.y, local.x) + TIME * 1.2 / pow(max(r, 1.0), 1.5);
	float streaks = fbm(vec3(r * 6.5, cos(turn) * 2.2, sin(turn) * 2.2));
	float clumps = fbm(vec3(r * 1.7, cos(turn) * 5.0, sin(turn) * 5.0) + 7.0);
	float mess = mix(1.0, smoothstep(0.25, 0.85, streaks) * (0.4 + 1.2 * clumps), 0.6);
	// Light that climbs out from near the hole loses some of its energy.
	float climb = sqrt(max(0.0, 1.0 - 1.0 / max(r, 1.0)));
	vec3 disk = heat(t) * edge * (0.35 + 1.4 * t * t) * 1.4 * climb * mess;
	float ring = exp(-pow((r - shadow) / 0.08, 2.0));
	ALBEDO = (disk + vec3(1.0, 0.9, 0.75) * ring * 1.5) * (1.0 - dark);
	ALPHA = max(dark, clamp(edge * mess, 0.0, 0.85) * 0.6);
}
