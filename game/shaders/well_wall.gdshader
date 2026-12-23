shader_type spatial;
// The wall at the edge of the Gravity well's disc, from straight above: a bright line in the shimmer of the 3D ball's
// wall, a pale rainbow that slides around it, with a slow wave of brightness. A soft glow spreads out from the line,
// further inside the disc than outside it. See WellView.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://shaders/rainbow.gdshaderinc"

// The wall's radius, in metres.
uniform float wall_radius = 100.0;
// How far the glow reaches inside the wall and outside it, in metres.
uniform float glow_in = 2.5;
uniform float glow_out = 1.0;
// Half the line's width, in metres.
uniform float half_width = 0.35;

varying vec2 local;

void vertex() {
	local = VERTEX.xz;
}

void fragment() {
	float r = length(local);
	float off = r - wall_radius;
	float soft = max(fwidth(r), 0.001);
	float line = 1.0 - smoothstep(half_width, half_width + soft * 1.5, abs(off));
	float glow = exp(-abs(off) / (off > 0.0 ? glow_out : glow_in)) * 0.35;
	float around = atan(local.y, local.x);
	vec3 tint = mix(rainbow(fract(around / TAU - TIME * DRIFT)), vec3(1.0), PALE);
	float wave = 0.8 + 0.2 * sin(TIME * 1.5 - around * 3.0);
	ALBEDO = tint * (line * 0.9 + glow) * wave;
}
