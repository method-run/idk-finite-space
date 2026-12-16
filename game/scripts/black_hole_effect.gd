class_name BlackHoleEffect
extends CompositorEffect
## Draws the black hole over a camera's picture, after everything else is drawn: the black sphere, the light that
## bends around it, and the accretion disk. It traces each ray of light near the hole along its bent path.
## Things nearer than the hole stay as they are. Things behind it bend. Only light that is on screen can bend
## into view, and only from things that the bent light can reach.
##
## Glows, such as shields and stars, store no distance. So BlackHoleSnapshot saves the picture before the glows are
## drawn, and the glow light is what the glows add to it. Each ship is a ball, from its position. A ship's glow that
## is in front of the hole stays sharp. Other glow light bends with everything else. See BlackHole for the sizes, and docs/prototypes/black-hole.html for the look.
##
## It runs on the render thread. Without a RenderingDevice, as in the tests, it draws nothing.

## The size of the shader's groups of pixels, which must match local_size in the shader.
const GROUP := 8

## Where the hole is, and its look. BlackHole sets these.
var hole := Vector3.ZERO
var radius := 6.0
var disk_inner := 2.6
var disk_outer := 7.0
## The ray tracing reaches this many radii from the centre. Past it, light does not bend.
var reach := 9.0
## The ships, as balls that hold their glows: x, y, z, and radius, in metres. BlackHole sets these each frame.
var balls := PackedFloat32Array()
## The picture from the place where a player who falls in comes out, drawn in the hole's shadow. PlayerView sets it
## each frame. When it is not valid, the shadow is black.
var wormhole := RID()
## How much of the wormhole's picture shows, from 0 to 1. At 0 the shadow is black.
var wormhole_shows := 0.0

var _rd: RenderingDevice
## Three passes: the first copies the picture, since the picture cannot be copied directly. The second traces light
## at half the size, which is a quarter of the work. The third bends the full-size picture by the traced light.
var _copy_shader := RID()
var _copy_pipeline := RID()
var _trace_shader := RID()
var _trace_pipeline := RID()
var _bend_shader := RID()
var _bend_pipeline := RID()
var _sampler := RID()
var _params := RID()
## A copy of the picture, to read from while the last pass writes the picture.
var _copy := RID()
## The picture before the glows are drawn.
var _before := RID()
## At half size: the disk's light and opacity, and where each traced ray looks in the picture.
var _light := RID()
var _look := RID()
var _copy_size := Vector2i.ZERO
var _start_msec := Time.get_ticks_msec()
## A black texture, for the shadow before there is a picture from the wormhole.
var _blank := RID()


func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	_rd = RenderingServer.get_rendering_device()
	if _rd != null:
		RenderingServer.call_on_render_thread(_compile)


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE or _rd == null:
		return
	for rid: RID in [_copy, _before, _light, _look, _blank, _params, _sampler, _copy_shader, _trace_shader, _bend_shader]:
		if rid.is_valid():
			_rd.free_rid(rid)


func _compile() -> void:
	_copy_shader = _shader_from(COPY_SHADER)
	_trace_shader = _shader_from(COMMON + TRACE_SHADER)
	_bend_shader = _shader_from(COMMON + BEND_SHADER)
	if not (_copy_shader.is_valid() and _trace_shader.is_valid() and _bend_shader.is_valid()):
		return
	_copy_pipeline = _rd.compute_pipeline_create(_copy_shader)
	_trace_pipeline = _rd.compute_pipeline_create(_trace_shader)
	_bend_pipeline = _rd.compute_pipeline_create(_bend_shader)
	var sampling := RDSamplerState.new()
	sampling.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	sampling.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	sampling.repeat_u = RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE
	sampling.repeat_v = RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE
	_sampler = _rd.sampler_create(sampling)
	_params = _rd.uniform_buffer_create(PARAMS_BYTES)
	_blank = _texture(Vector2i.ONE)


func _shader_from(code: String) -> RID:
	var source := RDShaderSource.new()
	source.language = RenderingDevice.SHADER_LANGUAGE_GLSL
	source.source_compute = code
	var spirv := _rd.shader_compile_spirv_from_source(source)
	if spirv.compile_error_compute != "":
		push_error("A black hole shader does not compile: " + spirv.compile_error_compute)
		return RID()
	return _rd.shader_create_from_spirv(spirv)


## Saves the picture before the glows are drawn. BlackHoleSnapshot calls this.
func snapshot(render_data: RenderData) -> void:
	if not _copy_pipeline.is_valid():
		return
	var buffers := render_data.get_render_scene_buffers() as RenderSceneBuffersRD
	if buffers == null:
		return
	var size := buffers.get_internal_size()
	if size.x == 0 or size.y == 0:
		return
	_fit_copy(size)
	var list := _rd.compute_list_begin()
	_pass(list, _copy_pipeline, _copy_shader, Vector2i(ceili(size.x / float(GROUP)), ceili(size.y / float(GROUP))), [
		_uniform(RenderingDevice.UNIFORM_TYPE_IMAGE, 0, [buffers.get_color_layer(0)]),
		_uniform(RenderingDevice.UNIFORM_TYPE_IMAGE, 1, [_before]),
	])
	_rd.compute_list_end()


func _render_callback(_callback_type: int, render_data: RenderData) -> void:
	if not _bend_pipeline.is_valid():
		return
	var buffers := render_data.get_render_scene_buffers() as RenderSceneBuffersRD
	var scene := render_data.get_render_scene_data()
	if buffers == null or scene == null:
		return
	var size := buffers.get_internal_size()
	if size.x == 0 or size.y == 0 or size != _copy_size:
		return
	var colour := buffers.get_color_layer(0)
	var depth := buffers.get_depth_layer(0)
	var bytes := _pack(scene.get_cam_transform(), scene.get_cam_projection(), size)
	_rd.buffer_update(_params, 0, bytes.size(), bytes)

	var half := _half(size)
	var full_groups := Vector2i(ceili(size.x / float(GROUP)), ceili(size.y / float(GROUP)))
	var half_groups := Vector2i(ceili(half.x / float(GROUP)), ceili(half.y / float(GROUP)))
	var list := _rd.compute_list_begin()
	_pass(list, _copy_pipeline, _copy_shader, full_groups, [
		_uniform(RenderingDevice.UNIFORM_TYPE_IMAGE, 0, [colour]),
		_uniform(RenderingDevice.UNIFORM_TYPE_IMAGE, 1, [_copy]),
	])
	_pass(list, _trace_pipeline, _trace_shader, half_groups, [
		_uniform(RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, 0, [_sampler, depth]),
		_uniform(RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER, 1, [_params]),
		_uniform(RenderingDevice.UNIFORM_TYPE_IMAGE, 2, [_light]),
		_uniform(RenderingDevice.UNIFORM_TYPE_IMAGE, 3, [_look]),
	])
	_pass(list, _bend_pipeline, _bend_shader, full_groups, [
		_uniform(RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, 0, [_sampler, depth]),
		_uniform(RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER, 1, [_params]),
		_uniform(RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, 2, [_sampler, _light]),
		_uniform(RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, 3, [_sampler, _look]),
		_uniform(RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, 4, [_sampler, _copy]),
		_uniform(RenderingDevice.UNIFORM_TYPE_IMAGE, 5, [colour]),
		_uniform(RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, 6, [_sampler, _before]),
		_uniform(RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, 7, [_sampler, wormhole if wormhole.is_valid() and _rd.texture_is_valid(wormhole) else _blank]),
	])
	_rd.compute_list_end()


## Runs one pass over the picture, then waits for it to finish before the next pass reads what it wrote.
func _pass(list: int, pipeline: RID, shader: RID, groups: Vector2i, uniforms: Array[RDUniform]) -> void:
	_rd.compute_list_bind_compute_pipeline(list, pipeline)
	_rd.compute_list_bind_uniform_set(list, UniformSetCacheRD.get_cache(shader, 0, uniforms), 0)
	_rd.compute_list_dispatch(list, groups.x, groups.y, 1)
	_rd.compute_list_add_barrier(list)


static func _half(size: Vector2i) -> Vector2i:
	return Vector2i(maxi(1, (size.x + 1) / 2), maxi(1, (size.y + 1) / 2))


func _fit_copy(size: Vector2i) -> void:
	if size == _copy_size and _copy.is_valid():
		return
	for rid: RID in [_copy, _before, _light, _look]:
		if rid.is_valid():
			_rd.free_rid(rid)
	_copy = _texture(size)
	_before = _texture(size)
	_light = _texture(_half(size))
	_look = _texture(_half(size))
	_copy_size = size


func _texture(size: Vector2i) -> RID:
	var format := RDTextureFormat.new()
	format.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	format.width = size.x
	format.height = size.y
	format.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT
	return _rd.texture_create(format, RDTextureView.new())


static func _uniform(type: int, binding: int, ids: Array) -> RDUniform:
	var uniform := RDUniform.new()
	uniform.uniform_type = type
	uniform.binding = binding
	for id: RID in ids:
		uniform.add_id(id)
	return uniform


## The most ships the effect knows about.
const MAX_BALLS := 16
## Four matrices, six vectors and the balls, as the shader's Params block lays them out.
const PARAMS_BYTES := 4 * 64 + 6 * 16 + MAX_BALLS * 16


func _pack(camera: Transform3D, projection: Projection, size: Vector2i) -> PackedByteArray:
	var floats := PackedFloat32Array()
	# The projection comes as the renderer uses it, already flipped and fitted to its depth buffer. Using it and its
	# inverse as they are keeps the rays, the depth, and the look-up of the bent picture in the same terms.
	for m: Projection in [Projection(camera), Projection(camera.affine_inverse()), projection, projection.inverse()]:
		for column: Vector4 in [m.x, m.y, m.z, m.w]:
			floats.append_array([column.x, column.y, column.z, column.w])
	var seconds := (Time.get_ticks_msec() - _start_msec) / 1000.0
	floats.append_array([hole.x, hole.y, hole.z, radius])
	floats.append_array([disk_inner, disk_outer, reach, seconds])
	floats.append_array([size.x, size.y, 0.0, 0.0])
	# The look, from the prototype's chosen settings: brightness, smear, messiness, glow.
	floats.append_array([1.4, 5.0, 0.6, 0.7])
	# Thickness, how much brighter the side that turns toward you is, and the disk's speed.
	floats.append_array([0.15, 0.7, 1.0, 0.0])
	var count := mini(balls.size() / 4, MAX_BALLS)
	floats.append_array([count, wormhole_shows, 0.0, 0.0])
	floats.append_array(balls.slice(0, count * 4))
	floats.resize(PARAMS_BYTES / 4)
	return floats.to_byte_array()


const COPY_SHADER := """
#version 450
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform readonly image2D picture;
layout(rgba16f, set = 0, binding = 1) uniform writeonly image2D picture_copy;
void main() {
	ivec2 pixel = ivec2(gl_GlobalInvocationID.xy);
	if (any(greaterThanEqual(pixel, imageSize(picture)))) return;
	imageStore(picture_copy, pixel, imageLoad(picture, pixel));
}
"""


## What the trace and the bend share: the settings, and the ray through a point of the picture.
const COMMON := """
#version 450
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

layout(set = 0, binding = 0) uniform sampler2D depth_buffer;
layout(set = 0, binding = 1, std140) uniform Params {
	mat4 cam;
	mat4 world_to_cam;
	mat4 projection;
	mat4 inverse_projection;
	vec4 hole;
	vec4 disk;
	vec4 size;
	vec4 look;
	vec4 look2;
	vec4 spare;      // x: how many balls, y: how much of the wormhole's picture shows
	vec4 balls[16];  // the ships: centre and radius, in metres
} p;

// How far along a ray from the camera, in metres, it enters a ship's ball. Below 0, it misses every ball.
// Only balls nearer than 'before' count. A ball around the camera does not count, as in the tracking view.
float ball_along(vec3 from, vec3 dir, float before) {
	float nearest = -1.0;
	for (int i = 0; i < int(p.spare.x); i++) {
		vec3 c = p.balls[i].xyz - from;
		if (length(c) < p.balls[i].w) continue;
		float t = dot(c, dir);
		if (t > 0.0 && t < before && length(c - dir * t) < p.balls[i].w && (nearest < 0.0 || t < nearest)) {
			nearest = t;
		}
	}
	return nearest;
}

// A ray through the picture at uv, in the hole's own units, where the black sphere has a radius of 1.
struct Ray {
	vec3 x;          // where the camera is, from the hole
	vec3 v;          // the way the ray points
	float along;     // how far along the ray it comes closest to the hole
	float miss;      // how close it comes, if it did not bend
	float scene;     // how far along the ray the picture's nearest thing is
	bool inside;     // true if the camera is within the reach
	bool near_hole;  // false if the ray passes too far from the hole to bend
	vec3 dir;        // the way the ray points, in the world
};

Ray ray_at(vec2 uv) {
	Ray r;
	float d = texture(depth_buffer, uv).r;
	vec4 far_point = p.inverse_projection * vec4(uv * 2.0 - 1.0, d, 1.0);
	vec3 scene_view = far_point.xyz / far_point.w;
	float radius = p.hole.w, reach = p.disk.z;
	r.x = (p.cam[3].xyz - p.hole.xyz) / radius;
	r.dir = normalize(mat3(p.cam) * normalize(scene_view));
	r.v = r.dir;
	r.along = -dot(r.x, r.v);
	r.miss = length(r.x + r.v * r.along);
	r.scene = length(scene_view) / radius;
	r.inside = length(r.x) < reach;
	r.near_hole = r.inside || (r.along > 0.0 && r.miss < reach);
	return r;
}
"""


## Traces light at half size. It writes the disk's light and opacity, and where the bent ray looks in the picture:
## the look-up point, how much of the picture shows there, and how much of the bend to use.
const TRACE_SHADER := """
layout(rgba16f, set = 0, binding = 2) uniform writeonly image2D light;
layout(rgba16f, set = 0, binding = 3) uniform writeonly image2D look;

float hash(vec3 q) { q = fract(q * 0.3183099 + 0.1); q *= 17.0; return fract(q.x * q.y * q.z * (q.x + q.y + q.z)); }
float noise(vec3 x) {
	vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float fbm(vec3 x) { float s = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { s += a * noise(x); x *= 2.03; a *= 0.5; } return s; }

// Hot near the inside, cooler outside: white, then yellow, then deep orange.
vec3 heat(float t) {
	return mix(vec3(1.0, 0.35, 0.08), mix(vec3(1.0, 0.75, 0.4), vec3(1.0, 0.97, 0.9), smoothstep(0.5, 1.0, t)), smoothstep(0.0, 0.6, t));
}

// The disk's light where a ray crosses its plane, seen along direction d. Returns colour and opacity.
vec4 disk_at(vec3 q, vec3 d) {
	float inner = p.disk.x, outer = p.disk.y;
	float r = length(q.xz);
	if (r < inner || r > outer) return vec4(0.0);
	float bright = p.look.x, smear = p.look.y, mess = p.look.z, doppler = p.look2.y, speed = p.look2.z;
	float b = atan(q.z, q.x) + p.disk.w * speed * 1.2 / pow(r, 1.5);
	float n = fbm(vec3(r * smear * 1.3, cos(b) * 2.2, sin(b) * 2.2));
	float clumps = fbm(vec3(r * 1.7, cos(b) * 5.0, sin(b) * 5.0) + 7.0);
	float m = mix(1.0, smoothstep(0.25, 0.85, n) * (0.4 + 1.2 * clumps), mess);
	float edge = smoothstep(inner, inner + 0.35, r) * (1.0 - smoothstep(outer - (outer - inner) * 0.45, outer, r));
	float t = clamp(1.0 - (r - inner) / (outer - inner), 0.0, 1.0);
	vec3 u = normalize(vec3(-q.z, 0.0, q.x));
	float beta = clamp(sqrt(0.5 / r), 0.0, 0.7);
	float D = 1.0 / (inversesqrt(1.0 - beta * beta) * (1.0 - beta * dot(u, -d)));
	float boost = mix(1.0, pow(D, 3.0), doppler);
	vec3 col = heat(clamp(t + (D - 1.0) * doppler * 0.6, 0.0, 1.0)) * (0.35 + 1.4 * t * t);
	float g = sqrt(max(0.0, 1.0 - 1.0 / r));
	return vec4(col * bright * boost * g * m * edge, clamp(edge * m * 1.4, 0.0, 0.95));
}

void main() {
	ivec2 pixel = ivec2(gl_GlobalInvocationID.xy);
	ivec2 size = imageSize(light);
	if (any(greaterThanEqual(pixel, size))) return;
	vec2 uv = (vec2(pixel) + 0.5) / vec2(size);
	Ray ray = ray_at(uv);
	if (!ray.near_hole) {
		imageStore(light, pixel, vec4(0.0));
		imageStore(look, pixel, vec4(uv, 1.0, 0.0));
		return;
	}
	float radius = p.hole.w, reach = p.disk.z;
	float enter = ray.inside ? 0.0 : ray.along - sqrt(reach * reach - ray.miss * ray.miss);
	vec3 x = ray.x + ray.v * enter, v = ray.v;
	float travelled = enter;
	vec3 h = cross(x, v);
	float h2 = dot(h, h);
	vec3 col = vec3(0.0);
	float alpha = 0.0;
	bool captured = false;
	float glow = p.look.w, thick = p.look2.x, bright = p.look.x, inner = p.disk.x, outer = p.disk.y;
	for (int i = 0; i < 320; i++) {
		float r = length(x);
		if (r < 1.0) { captured = true; break; }
		if (r > reach && dot(x, v) > 0.0) break;
		float dt = clamp(0.04 * r * r, 0.02, 0.5);
		vec3 nx = x + v * dt;
		vec3 nv = v - 1.5 * h2 * x / pow(r, 5.0) * dt;
		float rr = length(nx.xz);
		if (rr > inner * 0.8 && rr < outer * 1.3) {
			float haze = exp(-nx.y * nx.y / (thick * thick * 9.0)) * exp(-pow(max(0.0, rr - inner) / (outer - inner), 1.2) * 2.0);
			col += (1.0 - alpha) * vec3(1.0, 0.55, 0.22) * haze * glow * dt * 0.09 * bright / max(1.0, rr - 1.0);
		}
		if (x.y * nx.y <= 0.0) {
			vec3 q = mix(x, nx, x.y / (x.y - nx.y));
			vec4 dc = disk_at(q, normalize(v));
			col += (1.0 - alpha) * dc.rgb * dc.a;
			alpha += (1.0 - alpha) * dc.a;
			if (alpha > 0.99) break;
		}
		x = nx;
		v = normalize(nv);
		travelled += dt;
	}

	vec2 bent_uv = uv;
	// A ray that falls in marks its pixel with -1, for the wormhole's picture.
	float shows = captured ? -1.0 : 0.0;
	if (!captured) {
		// Where the bent ray points in the picture. Off screen, it is dark.
		float rest = max(ray.scene - travelled, 1.0);
		vec3 world = p.hole.xyz + (x + v * rest) * radius;
		vec3 seen = (p.world_to_cam * vec4(world, 1.0)).xyz;
		if (seen.z < 0.0) {
			vec4 clip = p.projection * vec4(seen, 1.0);
			bent_uv = clip.xy / clip.w * 0.5 + 0.5;
			vec2 off = max(vec2(0.0), max(-bent_uv, bent_uv - 1.0));
			shows = 1.0 - smoothstep(0.0, 0.05, max(off.x, off.y));
		}
	}
	// Near the edge of the reach, the bend fades out, so that there is no seam.
	float bend = ray.inside ? 1.0 : smoothstep(reach, reach * 0.6, ray.miss);
	imageStore(light, pixel, vec4(pow(1.0 - exp(-col * 1.6), vec3(2.2)), alpha));
	imageStore(look, pixel, vec4(bent_uv, shows, bend));
}
"""


## Bends the full-size picture by the traced light. Things nearer than the hole stay as they are.
const BEND_SHADER := """
layout(set = 0, binding = 2) uniform sampler2D light;
layout(set = 0, binding = 3) uniform sampler2D look;
layout(set = 0, binding = 4) uniform sampler2D picture_copy;
layout(rgba16f, set = 0, binding = 5) uniform writeonly image2D picture;
layout(set = 0, binding = 6) uniform sampler2D before_glows;
layout(set = 0, binding = 7) uniform sampler2D wormhole;

// Where light that falls in at this pixel looks in the wormhole's picture. The whole picture fits in the shadow, a
// circle about 2.6 radii across, around the hole's middle on the screen. It is mirrored, as the level is after a pass.
vec3 through_wormhole(vec2 uv, Ray ray, ivec2 size) {
	vec4 centre = p.projection * p.world_to_cam * vec4(p.hole.xyz, 1.0);
	if (centre.w <= 0.0) return vec3(0.0);
	vec2 away = (uv - (centre.xy / centre.w * 0.5 + 0.5)) * vec2(size);
	vec2 way = length(away) > 0.001 ? normalize(away) : vec2(0.0);
	float out_by = clamp(ray.miss / 2.598, 0.0, 1.0);
	vec2 look_up = 0.5 + way * out_by * 0.5;
	look_up.x = 1.0 - look_up.x;
	// The small picture is ready for the screen, and this picture is in linear light, so it is converted back.
	return pow(texture(wormhole, look_up).rgb, vec3(2.2));
}

// The light that glows add to the picture at uv.
vec3 glow_at(vec2 uv) {
	return max(texture(picture_copy, uv).rgb - texture(before_glows, uv).rgb, vec3(0.0));
}

void main() {
	ivec2 pixel = ivec2(gl_GlobalInvocationID.xy);
	ivec2 size = imageSize(picture);
	if (any(greaterThanEqual(pixel, size))) return;
	vec2 uv = (vec2(pixel) + 0.5) / vec2(size);
	vec4 seen = texture(look, uv);
	if (seen.w < 0.001) return;
	Ray ray = ray_at(uv);
	if (ray.scene < ray.along) return;
	vec4 lit = texture(light, uv);
	float radius = p.hole.w;
	vec2 bent_uv = clamp(mix(uv, seen.xy, seen.w), 0.0, 1.0);
	// The look-up can land on something nearer than the hole, even where the bend fades out at the edge of the
	// reach. Light cannot bend around the hole and come back to it. The picture holds only the nearest thing in each
	// direction, so what is behind it is not known. This pixel keeps its own sky, unbent, which is mostly the same.
	// A ship's glow in front of the hole is added again below, so it is taken out here.
	bool in_front = ball_along(p.cam[3].xyz, ray.dir, ray.along * radius) > 0.0;
	float d = texture(depth_buffer, bent_uv).r;
	vec4 found = p.inverse_projection * vec4(bent_uv * 2.0 - 1.0, d, 1.0);
	vec3 found_view = found.xyz / found.w;
	vec3 behind;
	if (length(found_view) / radius < ray.along) {
		behind = texture(picture_copy, uv).rgb - (in_front ? glow_at(uv) : vec3(0.0));
	} else {
		behind = texture(picture_copy, bent_uv).rgb;
		// The same for a ship's glow there: if the ship is nearer than the hole, its glow is taken out.
		vec3 found_dir = normalize(mat3(p.cam) * normalize(found_view));
		if (ball_along(p.cam[3].xyz, found_dir, ray.along * radius) > 0.0) {
			behind -= glow_at(bent_uv);
		}
		// Where light falls in, the wormhole's picture shows. The edge between them blends, as the look-up blends.
		float through = clamp(-seen.z, 0.0, 1.0) * seen.w * p.spare.y;
		behind = behind * mix(1.0, max(seen.z, 0.0), seen.w) + through_wormhole(uv, ray, size) * through;
	}
	// A ship's glow in front of the hole stays where it is, on top.
	vec3 front = in_front ? glow_at(uv) : vec3(0.0);
	imageStore(picture, pixel, vec4(behind * (1.0 - lit.a) + lit.rgb + front, 1.0));
}
"""
