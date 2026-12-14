class_name Looks
extends RefCounted
## Materials that bend with the noodle. Every visible thing in the world uses one of these.

const SOLID := preload("res://shaders/noodle_solid.gdshader")
const GLOW := preload("res://shaders/noodle_glow.gdshader")


static func solid(colour: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SOLID
	material.set_shader_parameter("albedo", colour)
	return material


## fade_start: sideways distance from the player where the light starts to fade. 0 means no fade.
static func glow(colour: Color, strength := 1.0, fade_start := 0.0, fade_length := 1.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = GLOW
	material.set_shader_parameter("colour", colour)
	material.set_shader_parameter("strength", strength)
	material.set_shader_parameter("fade_start", fade_start)
	material.set_shader_parameter("fade_length", fade_length)
	return material
