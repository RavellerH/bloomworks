class_name SplashIntro
extends CanvasLayer
## The title screen: the witch hovers over the town as its windows light up, in the live world, with the
## name and a menu of ribbons on the left. Starting play fades through cream to the meadow.

const HOUR := 18.9
const WITCH := Vector3(13.1, 33.1, -29.0)
const HEADING := 0.62
const EYE := Vector3(11.0, 33.0, -22.0)
const LOOK := Vector3(-6.0, 18.0, -110.0)
const PLUM := Color("5b3f78")

var main: Node  # main.gd: save slots, start_new_game(), load_game()

var _root: Control
var _logo: VBoxContainer
var _menu: VBoxContainer
var _slots: SlotList
var _settings: SettingsPanel
var _camera: Camera3D
var _time := 0.0
var _closing := false
var _staged := false
var _hidden: Array[CanvasLayer] = []
var _minutes := 0.0
var _place := Vector3.ZERO


func _ready() -> void:
	layer = 100
	get_window().title = "Bloomworks: Witch of Moonwell"   # the project's own name stays short: the saves folder goes by it
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	# Dusk gathers on the left so the lettering reads over any sky.
	var shade := TextureRect.new()
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(0.30, 0.17, 0.42, 0.62), Color(0.42, 0.24, 0.50, 0.28), Color(0.5, 0.3, 0.5, 0.0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.58])
	var fill := GradientTexture2D.new()
	fill.gradient = ramp
	shade.texture = fill
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)
	_root.add_child(_petals())

	_logo = VBoxContainer.new()
	_logo.position = Vector2(78, 44)
	_logo.add_theme_constant_override("separation", 6)
	_root.add_child(_logo)
	var name_in_lights := TextureRect.new()   # drawn by tools/make_logo.py
	name_in_lights.texture = load("res://assets/ui/logo.png")
	name_in_lights.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	name_in_lights.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	name_in_lights.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	name_in_lights.custom_minimum_size = Vector2(664, 284)
	_logo.add_child(name_in_lights)
	var subtitle := UiKit.label("A little magic makes everything grow", 22, Color("fff6e4"))
	subtitle.add_theme_color_override("font_outline_color", PLUM)
	subtitle.add_theme_constant_override("outline_size", 8)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_logo.add_child(subtitle)

	_menu = VBoxContainer.new()
	_menu.position = Vector2(96, 400)
	_menu.add_theme_constant_override("separation", 12)
	_root.add_child(_menu)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(centre)
	_slots = SlotList.new()
	_slots.main = main
	centre.add_child(_slots)
	_settings = SettingsPanel.new()
	centre.add_child(_settings)
	var replacing := [false]
	var latest: String = main.latest_slot()
	if latest != "":
		var last: Dictionary = main.slot_info(latest)
		_ribbon("Continue", " · ".join([last.name, "Day %d" % last.day, "Slot " + latest.trim_prefix("slot_")].filter(func(t: String) -> bool: return t != "")), func(): _begin(main.load_game.bind(latest)))
	_ribbon("New Game", "", func():
		if main.SLOTS.any(func(slot): return main.slot_info(slot).is_empty()):
			_begin(main.meet_witch)
		else:
			replacing[0] = true
			_slots.fill(true)
			_show(_slots))
	if latest != "":
		_ribbon("Load", "", func():
			replacing[0] = false
			_slots.fill()
			_show(_slots))
	_ribbon("Settings", "", func(): _show(_settings))
	_ribbon("Quit", "", func(): get_tree().quit())
	_slots.picked.connect(func(slot: String): _begin((main.meet_witch if replacing[0] else main.load_game).bind(slot)))
	_slots.closed.connect(func(): _show(_menu))
	_settings.closed.connect(func(): _show(_menu))
	_show(_menu)
	var version := UiKit.label(str(ProjectSettings.get_setting("application/config/version")), 15, Color("fff6e4"))
	version.add_theme_color_override("font_outline_color", PLUM)
	version.add_theme_constant_override("outline_size", 5)
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 18)
	version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_root.add_child(version)


## Called once the world is built. `live` false (developer runs) keeps the plain player view behind.
func stage(live: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not live:
		return
	_staged = true
	_enter()
	_hidden = TalkCamera.hide_layers(main, self)
	_minutes = Town.minutes
	Town.minutes = HOUR * 60.0
	var player: CharacterBody3D = main.player
	_place = player.position
	player.controls_locked = true
	player.position = WITCH
	player._yaw.rotation.y = HEADING
	player.set_flying(true)
	player.velocity = Vector3.ZERO
	_camera = Camera3D.new()
	_camera.far = 3000.0
	_camera.fov = 50.0
	main.add_child(_camera)
	_camera.make_current()
	_process(0.0)
	Graphics.fit()


## The name comes up out of the haze, then the ribbons one after another.
func _enter() -> void:
	_logo.modulate.a = 0.0
	_logo.create_tween().tween_property(_logo, "modulate:a", 1.0, 0.9).set_delay(0.5)
	for i in _menu.get_child_count():
		var ribbon: Control = _menu.get_child(i)
		ribbon.modulate.a = 0.0
		var come := ribbon.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		come.tween_property(ribbon, "modulate:a", 1.0, 0.35).set_delay(1.0 + i * 0.09)
		come.tween_method(func(x: float): ribbon.position.x = x, -70.0, 0.0, 0.5).set_delay(1.0 + i * 0.09)


func _process(delta: float) -> void:
	if not _staged:
		return
	_time += delta
	Town.minutes = HOUR * 60.0
	main.player.position = WITCH + Vector3(sin(_time * 0.31) * 0.35, sin(_time * 0.9) * 0.16, 0)
	var sway := Vector3(sin(_time * 0.11) * 1.3, sin(_time * 0.17) * 0.5, cos(_time * 0.11) * 0.6)
	_camera.look_at_from_position(EYE + sway, LOOK)


func _unstage() -> void:
	if not _staged:
		return
	_staged = false
	Town.minutes = _minutes
	var player: CharacterBody3D = main.player
	player.set_flying(false)
	player.position = _place
	player.velocity = Vector3.ZERO
	player._yaw.rotation.y = 0.0
	player._model.rotation = Vector3.ZERO
	player.controls_locked = false
	player.camera.make_current()
	TalkCamera.show_layers(_hidden)
	_camera.queue_free()


func _exit_tree() -> void:
	if is_instance_valid(main) and main.is_inside_tree() and is_instance_valid(main.player) and main.player.is_inside_tree():
		_unstage()


func _begin(start: Callable) -> void:
	_dismiss(start)


func _dismiss(start := Callable()) -> void:
	if _closing:
		return
	_closing = true
	var veil := ColorRect.new()
	veil.color = Color(UiKit.CREAM, 0.0)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veil)
	var fade := create_tween()
	fade.tween_property(veil, "color:a", 1.0, 0.45)
	fade.tween_callback(func():
		_root.visible = false
		_unstage()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if start.is_valid():
			start.call()
		visible = true)
	fade.tween_interval(0.25)
	fade.tween_property(veil, "color:a", 0.0, 0.7)
	fade.tween_callback(queue_free)


func _show(panel: Control) -> void:
	for p: Control in [_menu, _slots, _settings]:
		p.visible = p == panel
	_logo.visible = panel == _menu


## The world behind doesn't get keys until play starts; this runs before every _unhandled_input.
func _shortcut_input(event: InputEvent) -> void:
	if event.is_action_pressed("release_mouse") and not _closing:
		_show(_menu)
	get_viewport().set_input_as_handled()


## A menu entry on a strip of ribbon with a notched tail, sliding out a little under the pointer.
func _ribbon(text: String, note: String, on_press: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(330, 56) if note == "" else Vector2(390, 80)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.add_theme_font_override("font", UiKit.heading_font())
	b.add_theme_font_size_override("font_size", 25 if note == "" else 30)
	var pad := StyleBoxEmpty.new()
	pad.content_margin_left = 34
	pad.content_margin_bottom = 0.0 if note == "" else 24.0
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, pad)
	var strip := Control.new()
	strip.show_behind_parent = true
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(strip)
	b.set_meta("out", 0.0)
	strip.draw.connect(func():
		var out: float = b.get_meta("out")
		var w := b.size.x + out * 26.0
		var h := b.size.y
		var shape := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w - 20.0, h / 2.0), Vector2(w, h), Vector2(0, h)])
		var under := PackedVector2Array()
		for p in shape:
			under.append(p + Vector2(3, 6))
		strip.draw_colored_polygon(under, Color(0.25, 0.12, 0.35, 0.28))
		strip.draw_colored_polygon(shape, UiKit.CREAM.lerp(UiKit.HONEY, out))
		shape.append(shape[0])
		strip.draw_polyline(shape, UiKit.GOLD, 2.0, true)
		strip.draw_line(Vector2(8, 6), Vector2(w - 14.0, 6), Color(UiKit.LILAC, 0.9), 1.5, true)
		strip.draw_line(Vector2(8, h - 6), Vector2(w - 14.0, h - 6), Color(UiKit.LILAC, 0.9), 1.5, true)
		UiKit.star(strip, Vector2(18, h / 2.0), 6.0 + out * 2.0, UiKit.GOLD))
	var slide := func(to: float) -> void:
		b.create_tween().tween_method(func(v: float):
			b.set_meta("out", v)
			strip.queue_redraw(), b.get_meta("out"), to, 0.14)
	b.mouse_entered.connect(slide.bind(1.0))
	b.mouse_exited.connect(slide.bind(0.0))
	b.focus_entered.connect(slide.bind(1.0))
	b.focus_exited.connect(slide.bind(0.0))
	if note != "":
		var l := UiKit.label(note, 15, UiKit.GOLD_DEEP)
		l.position = Vector2(35, 46)
		b.add_child(l)
	b.pressed.connect(on_press)
	_menu.add_child(b)


func _petals() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	var dot := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var q := Vector2(x - 7.5, y - 7.5) / 7.5
			dot.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - Vector2(q.x + q.y * 0.5, q.y * 1.7).length()) * 5.0, 0.0, 1.0)))
	p.texture = ImageTexture.create_from_image(dot)
	p.position = Vector2(900, -30)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(1100, 10)
	p.amount = 34
	p.lifetime = 13.0
	p.preprocess = 13.0
	p.direction = Vector2(-0.5, 1)
	p.spread = 18.0
	p.gravity = Vector2(-4, 3)
	p.initial_velocity_min = 50.0
	p.initial_velocity_max = 90.0
	p.angle_max = 360.0
	p.angular_velocity_min = -70.0
	p.angular_velocity_max = 70.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.15
	var tints := Gradient.new()
	tints.colors = PackedColorArray([Color("ffc4dc"), Color("fff0d0")])
	p.color_initial_ramp = tints
	return p
