class_name SplashIntro
extends CanvasLayer
## Title card in the design-study palette with the main menu: Continue, New Game, Load, Quit.
## The world loads behind it so the transition into play is instant rather than another
## loading screen.

const INK := Color("5a3d5c")

var main: Node  # main.gd: save slots, start_new_game(), load_game()

var _root: Control
var _background: ColorRect
var _seal: Panel
var _title: Label
var _subtitle: Label
var _menu: VBoxContainer
var _slots: VBoxContainer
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
	_seal.position = Vector2(-65, -270)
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

	_title = _label("BLOOMWORKS", 78, -125, 95)
	_title.add_theme_color_override("font_color", Color("fff4e0"))
	_title.add_theme_color_override("font_outline_color", Color("6c4d87"))
	_title.add_theme_constant_override("outline_size", 14)
	_title.modulate.a = 0.0

	_subtitle = _label("A little magic makes everything grow", 27, -28, 48)
	_subtitle.add_theme_color_override("font_color", Color("5a3d5c"))
	_subtitle.add_theme_color_override("font_outline_color", Color("fff4e0"))
	_subtitle.add_theme_constant_override("outline_size", 7)
	_subtitle.modulate.a = 0.0

	_menu = VBoxContainer.new()
	_menu.set_anchors_preset(Control.PRESET_CENTER)
	_menu.position = Vector2(-170, 40)
	_menu.size = Vector2(340, 0)
	_menu.add_theme_constant_override("separation", 10)
	_menu.modulate.a = 0.0
	_root.add_child(_menu)
	var latest: String = main.latest_slot() if main else ""
	if latest != "":
		var info: Dictionary = main.slot_info(latest)
		_button(_menu, "Continue  ·  Day %d" % info.day, func(): _play(latest))
	_button(_menu, "New Game", func():
		main.start_new_game()
		_dismiss())
	_button(_menu, "Load", func(): _slots.visible = not _slots.visible).disabled = latest == ""
	_slots = VBoxContainer.new()
	_slots.visible = false
	_slots.add_theme_constant_override("separation", 6)
	_menu.add_child(_slots)
	if main:
		for slot in main.SLOTS:
			var info: Dictionary = main.slot_info(slot)
			var text := "Slot %s  ·  empty" % slot.right(1)
			if not info.is_empty():
				text = "Slot %s  ·  Day %d  ·  %s" % [slot.right(1), info.day, info.saved_at]
			var b := _button(_slots, text, func(): _play(slot))
			b.disabled = info.is_empty()
			b.add_theme_font_size_override("font_size", 16)
	_button(_menu, "Quit", func(): get_tree().quit())

	_tween = create_tween()
	_tween.tween_property(_background, "modulate:a", 1.0, 0.35)
	_tween.tween_property(_seal, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_seal, "modulate:a", 1.0, 0.3)
	_tween.parallel().tween_property(_title, "modulate:a", 1.0, 0.4)
	_tween.tween_property(_subtitle, "modulate:a", 1.0, 0.35)
	_tween.tween_property(_menu, "modulate:a", 1.0, 0.4)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _button(parent: Control, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(340, 46)
	b.add_theme_font_size_override("font_size", 20)
	for state in [["normal", Color("fff4e0")], ["hover", Color("f3ecff")], ["pressed", Color("e2d6ff")], ["focus", Color("f3ecff")], ["disabled", Color(1, 0.96, 0.88, 0.5)]]:
		var style := StyleBoxFlat.new()
		style.bg_color = state[1]
		style.set_corner_radius_all(14)
		style.set_border_width_all(2)
		style.border_color = Color("c9a85c")
		b.add_theme_stylebox_override(state[0], style)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, INK)
	b.add_theme_color_override("font_disabled_color", Color(INK, 0.45))
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


func _play(slot: String) -> void:
	main.load_game(slot)
	_dismiss()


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
	# The world behind the menu doesn't get keys until play starts.
	if not _closing:
		get_viewport().set_input_as_handled()


func _dismiss() -> void:
	if _closing:
		return
	_closing = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if _tween:
		_tween.kill()
	var fade := create_tween()
	fade.tween_property(_root, "modulate:a", 0.0, 0.38).set_trans(Tween.TRANS_SINE)
	fade.tween_callback(queue_free)
