class_name BlackHoleSnapshot
extends CompositorEffect
## Saves each camera's picture just before the glows are drawn, for BlackHoleEffect. The glow light is then what
## the glows add to this picture.

var into: BlackHoleEffect


func _init(effect: BlackHoleEffect = null) -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_PRE_TRANSPARENT
	into = effect


func _render_callback(_callback_type: int, render_data: RenderData) -> void:
	if into != null:
		into.snapshot(render_data)
