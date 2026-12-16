class_name MirrorEffect
extends CompositorEffect
## Mirrors one player's picture, left to right, after a pass through the wormhole. It runs after the 3D picture is
## drawn, and before the HUD, so the HUD does not flip. Each player's view has its own, and turns it on and off with
## enabled.

const GROUP := 8

const SHADER := """
#version 450
layout(local_size_x = 8, local_size_y = 8) in;
layout(rgba16f, set = 0, binding = 0) uniform image2D picture;

void main() {
	ivec2 here = ivec2(gl_GlobalInvocationID.xy);
	ivec2 size = imageSize(picture);
	if (here.x >= size.x / 2 || here.y >= size.y) return;
	ivec2 there = ivec2(size.x - 1 - here.x, here.y);
	vec4 a = imageLoad(picture, here);
	vec4 b = imageLoad(picture, there);
	imageStore(picture, here, b);
	imageStore(picture, there, a);
}
"""

var _rd: RenderingDevice
var _shader := RID()
var _pipeline := RID()


func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	enabled = false
	_rd = RenderingServer.get_rendering_device()
	if _rd != null:
		RenderingServer.call_on_render_thread(_compile)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rd != null and _shader.is_valid():
		_rd.free_rid(_shader)


func _compile() -> void:
	var source := RDShaderSource.new()
	source.language = RenderingDevice.SHADER_LANGUAGE_GLSL
	source.source_compute = SHADER
	var spirv := _rd.shader_compile_spirv_from_source(source)
	if spirv.compile_error_compute != "":
		push_error("The mirror shader does not compile: " + spirv.compile_error_compute)
		return
	_shader = _rd.shader_create_from_spirv(spirv)
	_pipeline = _rd.compute_pipeline_create(_shader)


func _render_callback(_callback_type: int, render_data: RenderData) -> void:
	if not _pipeline.is_valid():
		return
	var buffers := render_data.get_render_scene_buffers() as RenderSceneBuffersRD
	if buffers == null:
		return
	var size := buffers.get_internal_size()
	if size.x == 0 or size.y == 0:
		return
	var uniform := RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	uniform.binding = 0
	uniform.add_id(buffers.get_color_layer(0))
	var list := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(list, _pipeline)
	_rd.compute_list_bind_uniform_set(list, UniformSetCacheRD.get_cache(_shader, 0, [uniform]), 0)
	_rd.compute_list_dispatch(list, ceili(size.x / 2.0 / GROUP), ceili(size.y / float(GROUP)), 1)
	_rd.compute_list_end()
