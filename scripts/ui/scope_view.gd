class_name ScopeView
extends Node3D
## What's to be seen through the telescope on the plaza: the peak, the lighthouse, the town and her own workshop, as if
## one stood close by. The mouse looks about a little.

const LOOKS := 5.5              # degrees to each side
const VIEWS := ["The peak", "The lighthouse", "Moonwell", "Your workshop"]
const BY_DAY := ["There's snow blowing off the top. It looks as if it's waving.", "Somebody has hung the washing out on the gallery.", "You can count the chimneys from here. Most of them are smoking.", "It looks smaller from here. You can see which way the ribbons run."]
const BY_NIGHT := ["It's almost dark up there. Almost.", "The light goes round. If you count to nine, it's back.", "Every window that's lit is somebody you know, or could.", "That's your roof. It'll be there when you've finished looking."]

var main: Node
var which := 0
var _layer: CanvasLayer
var _ring: ColorRect
var _title: Label
var _line: Label
var _cam: Camera3D
var _hidden: Array[CanvasLayer] = []
var _off := Vector2.ZERO
var _base := Basis()
var _time := 0.0


func _ready() -> void:
	_cam = Camera3D.new()
	_cam.far = 2400.0
	_cam.top_level = true
	add_child(_cam)
	_layer = CanvasLayer.new()
	_layer.layer = 6
	_layer.visible = false
	add_child(_layer)
	_ring = ColorRect.new()
	_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://scripts/ui/scope_view.gdshader")
	_ring.material = paint
	_layer.add_child(_ring)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	box.offset_top = -112
	box.offset_bottom = -14
	_layer.add_child(box)
	_title = UiKit.heading("", 26, Color("ffe9b8"))
	_line = UiKit.label("", 18, Color("fff8ea"))
	var keys := UiKit.label("A  D  Look at something else   ·   Mouse  Look about   ·   E  Step back", 15, Color("c9c2e8"))
	for one: Label in [_title, _line, keys]:
		one.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		one.add_theme_color_override("font_outline_color", Color(0.06, 0.05, 0.13))
		one.add_theme_constant_override("outline_size", 6)
		box.add_child(one)
	set_process(false)


func is_open() -> bool:
	return _layer.visible


## Where the eye is, and what it's on.
static func eye(n: int) -> Array:
	match n:
		0:
			return [Vector3(-70, 104, -262), Vector3(-6, 142, -372), 34.0]
		1:
			var p: Vector2 = Island.PEAK_SITES.beacon[0] + Vector2(-6, 0)
			var y := Island.height(p.x, p.y)
			return [Vector3(p.x + 46, y + 15, p.y - 26), Vector3(p.x, y + 13, p.y), 40.0]
		2:
			return [Vector3(23, 21, -57), Vector3(-2, 7, -128), 38.0]
	var sum := Welcome.plot()
	var many := 1
	for cell: Vector2i in Factory.machines:
		var p: Vector3 = Factory.cell_to_world(cell)
		if Vector2(p.x, p.z).length() < 45.0:
			sum += p
			many += 1
	var mid := sum / many
	return [mid + Vector3(20, 13, 24), mid + Vector3(0, 1.0, 0), 36.0]


func open() -> void:
	_layer.visible = true
	main.player.controls_locked = true
	main.player.velocity = Vector3.ZERO
	_hidden = TalkCamera.hide_layers(main, null)
	Sound.play("tap", -8.0)
	show_view(which)
	set_process(true)


func close() -> void:
	_layer.visible = false
	set_process(false)
	TalkCamera.show_layers(_hidden)
	main.player.controls_locked = false
	main.player.camera.make_current()
	Sound.play("tap", -10.0)


func show_view(n: int) -> void:
	which = posmod(n, VIEWS.size())
	var at := eye(which)
	_cam.look_at_from_position(at[0], at[1])
	_cam.fov = at[2]
	_base = _cam.global_basis
	_off = Vector2.ZERO
	_time = 0.0
	_cam.make_current()
	_title.text = VIEWS[which]
	_line.text = (BY_NIGHT if Town.hour() >= 19.0 or Town.hour() < 5.5 else BY_DAY)[which]


func _process(delta: float) -> void:
	_time += delta
	_cam.global_basis = Basis(Vector3.UP, deg_to_rad(-_off.x + sin(_time * 0.5) * 0.12)) * _base * Basis(Vector3.RIGHT, deg_to_rad(-_off.y + sin(_time * 0.37) * 0.10))
	(_ring.material as ShaderMaterial).set_shader_parameter("open", smoothstep(0.0, 0.7, _time))
	(_ring.material as ShaderMaterial).set_shader_parameter("size", _ring.size)


func _input(event: InputEvent) -> void:
	if not _layer.visible:
		return
	if event is InputEventMouseMotion:
		_off = (_off + event.relative * 0.02).clamp(Vector2(-LOOKS, -LOOKS * 0.6), Vector2(LOOKS, LOOKS * 0.6))
	elif event is InputEventKey and event.pressed and not event.is_echo():
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			close()
		elif event.physical_keycode in [KEY_A, KEY_LEFT]:
			show_view(which - 1)
			Sound.play("tap", -12.0)
		elif event.physical_keycode in [KEY_D, KEY_RIGHT]:
			show_view(which + 1)
			Sound.play("tap", -12.0)
	get_viewport().set_input_as_handled()
