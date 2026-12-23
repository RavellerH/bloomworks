class_name BouquetPanel
extends CanvasLayer
## Ties three stems into a bouquet during a conversation, and shows what they say together.

signal chosen(stems: Array)
signal closed

var _title: Label
var _stems: HBoxContainer
var _words: Label
var _grid: GridContainer
var _give: Button
var _picked: Array = []
var _who := ""


func _ready() -> void:
	layer = 6
	visible = false
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.offset_bottom = -180
	add_child(centre)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.panel(22.0, 18))
	centre.add_child(card)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 640
	column.add_theme_constant_override("separation", 12)
	card.add_child(column)
	var head := HBoxContainer.new()
	column.add_child(head)
	_title = UiKit.heading("", 24)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	var back := Button.new()
	back.text = "Not now"
	back.pressed.connect(close)
	head.add_child(back)
	_stems = HBoxContainer.new()
	_stems.alignment = BoxContainer.ALIGNMENT_CENTER
	_stems.add_theme_constant_override("separation", 12)
	column.add_child(_stems)
	_words = UiKit.label("", 27, Color("6b4a3e"))
	_words.add_theme_font_override("font", UiKit.hand_font())
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.custom_minimum_size.y = 76
	column.add_child(_words)
	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	column.add_child(_grid)
	_give = Button.new()
	_give.text = "Tie it, and give it"
	_give.custom_minimum_size = Vector2(230, 44)
	_give.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_give.pressed.connect(func():
		var stems := _picked.duplicate()
		close()
		chosen.emit(stems))
	column.add_child(_give)


## Whether she has enough flowers on her for one.
static func enough() -> bool:
	var n := 0
	for flower: String in Flowers.LANGUAGE:
		n += int(Factory.totals.get(flower, 0))
	return n >= 3


func open(id: String) -> void:
	_who = id
	_picked = []
	_title.text = "A bouquet for %s" % Town.NPCS[id].name.get_slice(" ", 0)
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_fill()


func close() -> void:
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()


func _fill() -> void:
	for box: Container in [_stems, _grid]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	for k in 3:
		var slot := _button(_picked[k] if k < _picked.size() else "", 84.0, k < _picked.size())
		if k < _picked.size():
			slot.tooltip_text = "Put it back"
			slot.pressed.connect(func():
				_picked.remove_at(k)
				_fill())
		_stems.add_child(slot)
	_words.text = Flowers.message(_picked) if not _picked.is_empty() else "Three flowers. Each of them says something."
	for flower: String in Flowers.LANGUAGE:
		var left := int(Factory.totals.get(flower, 0)) - _picked.count(flower)
		if left <= 0 and int(Factory.totals.get(flower, 0)) == 0:
			continue
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 0)
		var b := _button(flower, 76.0, false)
		b.disabled = left <= 0 or _picked.size() == 3
		b.modulate.a = 0.5 if b.disabled else 1.0
		b.tooltip_text = "%s (%d)" % [Factory.ITEMS[flower].name, left]
		b.pressed.connect(func():
			_picked.append(flower)
			_fill())
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(b)
		var l := UiKit.label(Flowers.LANGUAGE[flower][1], 14, UiKit.INK_SOFT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size.x = 112
		box.add_child(l)
		_grid.add_child(box)
	_give.disabled = _picked.size() < 3


func _button(flower: String, size: float, on: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(size, size)
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, UiKit.box(UiKit.HONEY if on or state == "hover" else Color("fffaf0"), UiKit.GOLD if on or state == "hover" else Color("d9bf8e"), 12, 2, 4.0))
	if flower != "":
		var picture := UiKit.picture(UiKit.item_icon(flower), size - 14.0)
		picture.position = Vector2(7, 7)
		b.add_child(picture)
	return b


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey:
		return
	if event.is_action_pressed("release_mouse"):
		close()
	get_viewport().set_input_as_handled()
