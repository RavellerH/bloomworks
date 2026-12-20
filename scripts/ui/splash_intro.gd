class_name SplashIntro
extends CanvasLayer
## Short, skippable title card in the design-study palette. The world loads behind it so the
## transition into play is instant rather than another loading screen.

var _root: Control
var _background: ColorRect
var _seal: Panel
var _title: Label
var _subtitle: Label
var _hint: Label
var _tween: Tween
var _closing := false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS

	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	_background = ColorRect.new()
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background.material = _background_material()
	_background.modulate.a = 0.0
	_root.add_child(_background)

	_seal = Panel.new()
	_seal.set_anchors_preset(Control.PRESET_CENTER)
	_seal.position = Vector2(-65, -170)
	_seal.size = Vector2(130, 130)
	_seal.pivot_offset = _seal.size * 0.5
	_seal.scale = Vector2(0.2, 0.2)
	_seal.modulate.a = 0.0
	var seal_style := StyleBoxFlat.new()
	seal_style.bg_color = Color("b9e4d0")
	seal_style.border_color = Color("fff4e0")
	seal_style.set_border_width_all(5)
	seal_style.set_corner_radius_all(65)
	seal_style.shadow_color = Color(0.2, 0.1, 0.35, 0.28)
	seal_style.shadow_size = 14
	_seal.add_theme_stylebox_override("panel", seal_style)
	_root.add_child(_seal)

	var star := Label.new()
	star.text = "✦"
	star.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	star.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	star.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	star.add_theme_font_size_override("font_size", 68)
	star.add_theme_color_override("font_color", Color("ffd56b"))
	star.add_theme_color_override("font_outline_color", Color("6c4d87"))
	star.add_theme_constant_override("outline_size", 8)
	_seal.add_child(star)

	_title = _label("BLOOMWORKS", 78, -25, 95)
	_title.add_theme_color_override("font_color", Color("fff4e0"))
	_title.add_theme_color_override("font_outline_color", Color("6c4d87"))
	_title.add_theme_constant_override("outline_size", 14)
	_title.modulate.a = 0.0

	_subtitle = _label("A little magic makes everything grow", 27, 72, 48)
	_subtitle.add_theme_color_override("font_color", Color("5a3d5c"))
	_subtitle.add_theme_color_override("font_outline_color", Color("fff4e0"))
	_subtitle.add_theme_constant_override("outline_size", 7)
	_subtitle.modulate.a = 0.0

	_hint = _label("press any key to begin", 18, 260, 32)
	_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.78))
	_hint.modulate.a = 0.0

	_tween = create_tween()
	_tween.tween_property(_background, "modulate:a", 1.0, 0.35)
	_tween.tween_property(_seal, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_seal, "modulate:a", 1.0, 0.3)
	_tween.parallel().tween_property(_title, "modulate:a", 1.0, 0.4)
	_tween.tween_property(_subtitle, "modulate:a", 1.0, 0.35)
	_tween.parallel().tween_property(_hint, "modulate:a", 1.0, 0.5)
	_tween.tween_interval(1.5)
	_tween.tween_callback(_dismiss)


func _label(text: String, size: int, y: float, height: float) -> Label:
	var label := Label.new()
	label.text = text
	label.set_anchors_preset(Control.PRESET_CENTER)
	label.position = Vector2(-500, y)
	label.size = Vector2(1000, height)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	_root.add_child(label)
	return label


func _background_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
void fragment() {
	vec2 uv = UV;
	vec3 lavender = vec3(0.66, 0.54, 0.82);
	vec3 pink = vec3(0.98, 0.72, 0.82);
	vec3 mint = vec3(0.72, 0.91, 0.82);
	vec3 color = mix(lavender, pink, smoothstep(0.0, 1.0, uv.y));
	float bloom = 1.0 - smoothstep(0.0, 0.6, distance(uv, vec2(0.5, 0.48)));
	color = mix(color, mint, bloom * 0.32);
	vec2 cell = floor(uv * vec2(64.0, 36.0));
	float random = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	float star = step(0.982, random) * (0.55 + 0.45 * sin(TIME * 2.0 + random * 20.0));
	color += vec3(1.0, 0.95, 0.72) * star * 0.38;
	COLOR = vec4(color, 1.0);
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


func _unhandled_input(event: InputEvent) -> void:
	if event.is_pressed() and not event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
		_dismiss()


func _dismiss() -> void:
	if _closing:
		return
	_closing = true
	if _tween:
		_tween.kill()
	var fade := create_tween()
	fade.tween_property(_root, "modulate:a", 0.0, 0.38).set_trans(Tween.TRANS_SINE)
	fade.tween_callback(queue_free)
