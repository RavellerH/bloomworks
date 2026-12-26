class_name MayorPanel
extends CanvasLayer
## Isolde's desk: the letter on top on the right, and on the left her day book, with what came of the others.

const SIZE := Vector2(1180, 720)
const PAPER := Color("fbf1da")

var player: CharacterBody3D
var _shade: ColorRect
var _book: VBoxContainer
var _letter: VBoxContainer


func _ready() -> void:
	layer = 3
	_shade = ColorRect.new()
	_shade.color = Color(0.16, 0.08, 0.20, 0.5)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.visible = false
	add_child(_shade)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.add_child(centre)
	var desk := PanelContainer.new()
	desk.custom_minimum_size = SIZE
	desk.add_theme_stylebox_override("panel", UiKit.box(Color("5a7a5a"), Color("6b4a3a"), 18, 8, 22.0))
	centre.add_child(desk)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	desk.add_child(row)
	_book = _page(row, 0.8)
	_letter = _page(row, 1.0)


func _page(row: Control, wide: float) -> VBoxContainer:
	var page := PanelContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_stretch_ratio = wide
	page.add_theme_stylebox_override("panel", UiKit.box(PAPER, Color("d8bd8a"), 8, 2, 26.0))
	row.add_child(page)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	page.add_child(box)
	return box


func on() -> bool:
	return _shade.visible


func open() -> void:
	_shade.visible = true
	player.controls_locked = true
	player.velocity = Vector3.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sound.play("page", -9.0)
	_fill()


func close() -> void:
	_shade.visible = false
	player.controls_locked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if _shade.visible and event is InputEventKey:
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			close()
		get_viewport().set_input_as_handled()


func _hand(text: String, size: int, color := Color("5a4048")) -> Label:
	var l := UiKit.label(text, size, color)
	l.add_theme_font_override("font", UiKit.hand_font())
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _fill() -> void:
	for box: Control in [_book, _letter]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	_book.add_child(UiKit.heading("The mayor's day book", 24, Color("6b4a86")))
	var any := false
	for one: Dictionary in MayorDesk.MATTERS:
		var k := MayorDesk.chosen(one.id)
		if k >= 0:
			any = true
			_book.add_child(UiKit.label(one.choices[k][0], 15, UiKit.GOLD_DEEP))
			_book.add_child(_hand(one.choices[k][1], 19))
	if not any:
		_book.add_child(_hand("Nothing in it yet. She's left the pen out.", 21))
	var top := MayorDesk.next()
	if top.is_empty():
		_letter.add_child(UiKit.heading("That's all of them", 24, Color("6b4a86")))
		_letter.add_child(_hand("For now, dear. There's a peppermint in the top drawer. You've earned it, and so had I.  I.Q.", 26))
	else:
		_letter.add_child(UiKit.label(top.from, 16, UiKit.INK_SOFT))
		_letter.add_child(_hand(top.says, 26))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_letter.add_child(gap)
	if not top.is_empty():
		for k in 3:
			var b := Button.new()
			b.text = top.choices[k][0]
			b.custom_minimum_size.y = 50
			b.pressed.connect(func():
				MayorDesk.choose(top.id, k)
				Sound.play("done", -8.0)
				_fill())
			_letter.add_child(b)
		var note := UiKit.label("None of these is the wrong one. They can wait, too.", 15, UiKit.INK_SOFT)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_letter.add_child(note)
	var shut := Button.new()
	shut.text = "Leave the desk  (E)"
	shut.custom_minimum_size.y = 42
	shut.pressed.connect(close)
	_letter.add_child(shut)
