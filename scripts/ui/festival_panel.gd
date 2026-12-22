class_name FestivalPanel
extends CanvasLayer
## Four slips of paper: the one question each festival asks (see festivals.gd).

signal chosen(which: int)

var player: Node
var build: Node
var _title: Label
var _row: HBoxContainer


func _ready() -> void:
	layer = 6
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.16, 0.08, 0.24, 0.45)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(centre)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	centre.add_child(column)
	_title = UiKit.heading("", 32, Color("fff6e4"))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_color_override("font_outline_color", Color("5b3f78"))
	_title.add_theme_constant_override("outline_size", 10)
	column.add_child(_title)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 16)
	column.add_child(_row)
	var back := Button.new()
	back.text = "Not yet"
	back.custom_minimum_size.x = 130
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(close)
	column.add_child(back)


func _slip(i: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(246, 270)
	b.add_theme_stylebox_override("normal", UiKit.box(Color("fbf0d9"), Color("cfa56b"), 6, 2, 14.0))
	b.add_theme_stylebox_override("hover", UiKit.box(Color("fff8e6"), UiKit.GOLD, 6, 3, 14.0))
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 18)
	column.add_theme_constant_override("separation", 14)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(column)
	var star := Control.new()
	star.custom_minimum_size.y = 30
	star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star.draw.connect(func(): UiKit.star(star, star.size / 2.0, 12.0, [Color("d0694c"), Color("e0668f"), Color("7f6fd8"), UiKit.GOLD][i]))
	column.add_child(star)
	for line: Array in [[UiKit.heading(Festival.about().choice.of[i][0], 20, Color("6b4a3e")), false], [UiKit.label(Festival.about().choice.of[i][1], 25, Color("6b4a3e")), true]]:
		var l: Label = line[0]
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if line[1]:
			l.add_theme_font_override("font", UiKit.hand_font())
		column.add_child(l)
	b.pressed.connect(func():
		close()
		chosen.emit(i))
	return b


func open() -> void:
	_title.text = Festival.about().choice.title
	for old in _row.get_children():
		old.free()
	for i in Festival.about().choice.of.size():
		_row.add_child(_slip(i))
	visible = true
	player.controls_locked = true
	build.menu_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	visible = false
	player.controls_locked = false
	build.menu_open = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("interact") or event.is_action_pressed("release_mouse")):
		close()
		get_viewport().set_input_as_handled()
