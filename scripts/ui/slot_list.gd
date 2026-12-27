class_name SlotList
extends PanelContainer
## The save slots as cards, in two columns. `replacing` offers them for a new game instead of for loading.

signal picked(slot: String)
signal closed

var main: Node
var _title: Label
var _cards: GridContainer


func _ready() -> void:
	add_theme_stylebox_override("panel", UiKit.panel(22.0, 20))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	_title = UiKit.heading("", 28)
	column.add_child(_title)
	_cards = GridContainer.new()
	_cards.columns = 2
	_cards.add_theme_constant_override("h_separation", 12)
	_cards.add_theme_constant_override("v_separation", 10)
	column.add_child(_cards)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size.x = 110
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	back.pressed.connect(func(): closed.emit())
	column.add_child(back)


func fill(replacing := false) -> void:
	_title.text = "Replace which save?" if replacing else "Load a game"
	for c in _cards.get_children():
		_cards.remove_child(c)
		c.queue_free()
	for slot: String in main.SLOTS:
		var info: Dictionary = main.slot_info(slot)
		var b := Button.new()
		b.custom_minimum_size = Vector2(410, 84)
		b.disabled = info.is_empty() or (info.has("trouble") and not replacing)
		b.pressed.connect(func(): picked.emit(slot))
		_cards.add_child(b)
		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
		row.add_theme_constant_override("separation", 16)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(row)
		row.add_child(UiKit.picture(UiKit.tool_icon("chest" if info.is_empty() else "cauldron"), 58))
		var text := VBoxContainer.new()
		text.alignment = BoxContainer.ALIGNMENT_CENTER
		text.add_theme_constant_override("separation", 0)
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(text)
		text.add_child(UiKit.heading("Slot %s" % slot.trim_prefix("slot_") + ("" if info.is_empty() or info.has("trouble") else "  ·  %sDay %d" % [info.name + "  ·  " if info.name != "" else "", info.day]), 21))
		text.add_child(UiKit.label("Empty" if info.is_empty() else info.get("trouble", info.saved_at.left(16)), 14, UiKit.INK_SOFT))
		row.modulate.a = 0.5 if b.disabled else 1.0
