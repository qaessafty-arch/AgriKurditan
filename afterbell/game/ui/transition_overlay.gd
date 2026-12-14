class_name TransitionOverlay
extends CanvasLayer
## Full-screen reality-shift effect: a swirl closes in from the edges, the
## world is swapped at the peak, then it opens again.

signal midpoint

const SHADER := """
shader_type canvas_item;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(0.45, 0.75, 1.0, 1.0);
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - 0.5;
	float r = length(c);
	float a = amount * amount * (3.0 - 2.0 * amount);
	float ang = a * 3.2 * (1.0 - r);
	vec2 rc = mat2(vec2(cos(ang), -sin(ang)), vec2(sin(ang), cos(ang))) * c;
	vec2 suv = rc * (1.0 - a * 0.35) + 0.5;
	vec3 col = texture(screen_tex, suv).rgb;
	float ring = smoothstep(0.75 - a * 0.75, 0.75 - a * 0.75 + 0.25, r);
	col = mix(col, tint.rgb * 0.15, ring * a);
	col += tint.rgb * a * a * 0.9 * (1.0 - r);
	COLOR = vec4(col, 1.0);
}
"""

var rect: ColorRect
var busy := false
var _mat: ShaderMaterial


func _ready() -> void:
	layer = 20
	rect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	_mat = m
	rect.material = m
	rect.visible = false
	add_child(rect)


func play(tint: Color, duration := 0.9) -> void:
	busy = true
	rect.visible = true
	if Settings.reduced_motion():
		_play_reduced(tint, duration)
		return
	rect.material = _mat
	rect.color = Color.WHITE
	var m := rect.material as ShaderMaterial
	m.set_shader_parameter("tint", tint)
	var tw := create_tween()
	tw.tween_method(_set_amount, 0.0, 1.0, duration * 0.45)
	tw.tween_callback(func() -> void: midpoint.emit())
	tw.tween_interval(duration * 0.1)
	tw.tween_method(_set_amount, 1.0, 0.0, duration * 0.45)
	tw.tween_callback(func() -> void:
		rect.visible = false
		busy = false)


func _set_amount(v: float) -> void:
	(rect.material as ShaderMaterial).set_shader_parameter("amount", v)


## Reduced motion: a plain colour fade with no swirl, so the world swap
## still has a clear cue but nothing spins.
func _play_reduced(tint: Color, duration: float) -> void:
	rect.material = null
	rect.color = Color(tint.r, tint.g, tint.b, 0.0)
	var tw := create_tween()
	tw.tween_property(rect, "color:a", 0.35, duration * 0.45)
	tw.tween_callback(func() -> void: midpoint.emit())
	tw.tween_interval(duration * 0.1)
	tw.tween_property(rect, "color:a", 0.0, duration * 0.45)
	tw.tween_callback(func() -> void:
		rect.visible = false
		rect.material = _mat
		busy = false)
