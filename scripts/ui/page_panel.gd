extends CanvasLayer
## A page of Moira's journal held up to read. E or a click reads on, and at the end puts it away; Esc does at once.

signal closed

const INK := Color("4a3344")

var player: CharacterBody3D
var _shade: ColorRect
var _title: Label
var _text: Label
var _margin: Control
var _scroll: ScrollContainer
var _hint: Label


func _ready() -> void:
	layer = 4
	_shade = ColorRect.new()
	_shade.color = Color(0.08, 0.05, 0.12, 0.6)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.visible = false
	add_child(_shade)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.add_child(centre)
	var paper := PanelContainer.new()
	paper.custom_minimum_size = Vector2(620, 0)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("f7e8c6")
	style.border_color = Color("c9a56a")
	style.border_width_bottom = 5
	style.border_width_right = 3
	style.set_corner_radius_all(4)
	style.set_content_margin_all(38)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 14
	paper.add_theme_stylebox_override("panel", style)
	centre.add_child(paper)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	paper.add_child(box)
	_title = _label(40, INK)
	_title.add_theme_font_override("font", UiKit.hand_font())
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_text = _label(26, INK)
	_text.add_theme_font_override("font", UiKit.hand_font())
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_constant_override("line_spacing", -2)
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_scroll)
	var sheet := VBoxContainer.new()
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.add_theme_constant_override("separation", 16)
	_scroll.add_child(sheet)
	sheet.add_child(_text)
	_hint = _label(17, Color(INK, 0.75))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(_hint)


func _process(_delta: float) -> void:
	if not _shade.visible:
		return
	var sheet: Control = _scroll.get_child(0)
	_scroll.custom_minimum_size.y = minf(sheet.get_combined_minimum_size().y, get_viewport().get_visible_rect().size.y - 250.0)
	_hint.text = "E  read on   ·   Wheel  up and down   ·   Esc  put it away" if _left() > 4.0 else "E  put it away   ·   J  your journal"


## How much of it is still below the edge.
func _left() -> float:
	return _scroll.get_child(0).size.y - _scroll.size.y - _scroll.scroll_vertical


func open(page: Array, flag := "") -> void:
	_title.text = page[0]
	if _margin:
		_margin.free()
	_margin = GivingPlan.pencil(flag, 150.0)
	_text.add_sibling(_margin)
	_text.text = page[1]
	_scroll.scroll_vertical = 0
	_shade.visible = true
	Sound.play("page", -6.0)
	player.controls_locked = true


func _input(event: InputEvent) -> void:
	if not _shade.visible or event is InputEventMouseMotion:
		return
	if event is InputEventKey or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
	if event.is_echo():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_scroll.scroll_vertical += 60 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -60
		return
	if (event.is_action_pressed("interact") or event.is_action_pressed("place")) and _left() > 4.0:
		create_tween().tween_property(_scroll, "scroll_vertical", _scroll.scroll_vertical + int(_scroll.size.y * 0.85), 0.35).set_trans(Tween.TRANS_SINE)
		Sound.play("page", -10.0)
		return
	for action in ["interact", "place", "ui_cancel", "release_mouse"]:
		if event.is_action_pressed(action):
			_shade.visible = false
			Sound.play("page_back", -8.0)
			player.controls_locked = false
			closed.emit()
			return


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
