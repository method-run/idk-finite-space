class_name Looks
extends RefCounted
## Materials that bend with the noodle and fade in its far copies. Every visible thing in the world uses one of these.

const SOLID := preload("res://shaders/noodle_solid.gdshader")
const GLOW := preload("res://shaders/noodle_glow.gdshader")
const WALL := preload("res://shaders/noodle_wall.gdshader")


## A hue wall's paint: it hides most of what is behind it. See HueWalls.
static func wall() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = WALL
	return material


static func solid(colour: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SOLID
	material.set_shader_parameter("albedo", colour)
	return material


static func glow(colour: Color, strength := 1.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = GLOW
	material.set_shader_parameter("colour", colour)
	material.set_shader_parameter("strength", strength)
	return material


## Bolts take their colour from the drawing, and their strength from its custom data. See Bolts.
static func bolts(strength := 1.0, speed := 0.0) -> ShaderMaterial:
	var material := glow(Color.WHITE, strength)
	material.set_shader_parameter("is_bolt", true)
	material.set_shader_parameter("bolt_speed", speed)
	return material
