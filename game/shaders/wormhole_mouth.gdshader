shader_type spatial;
// A wormhole's mouth in the Mine: a black ball with a rim that glows in its pair's colour. When the player is near,
// the ball shows the picture from the other mouth, bent like a lens, and fades it in as the player comes closer.
// See PlayerView.see_mouths().
render_mode unshaded, cull_back;

uniform sampler2D destination : source_color, filter_linear, repeat_disable;
uniform vec3 rim_colour : source_color = vec3(1.0);
// How much of the picture from the other mouth shows: 0 shows black, 1 shows the whole picture.
uniform float shows = 0.0;
// How far the lens bends the picture at the rim, as a share of the screen.
uniform float bend = 0.12;

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = 1.0 - facing;
	// Toward the rim, the picture is pulled in, so the far side looks squeezed round the ball.
	vec2 uv = SCREEN_UV - NORMAL.xy * vec2(1.0, -1.0) * bend * edge * edge;
	vec3 there = texture(destination, clamp(uv, vec2(0.0), vec2(1.0))).rgb;
	// The picture is darker at the rim, so the ball still reads as a hole.
	vec3 picture = there * shows * smoothstep(0.0, 0.5, facing);
	ALBEDO = picture + rim_colour * pow(edge, 3.0) * 0.9;
}
