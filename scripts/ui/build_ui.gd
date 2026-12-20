extends CanvasLayer
## Build menu (Tab) and hotbar strip. Click an entry to pick it; hover an entry and press 1-9
## to put it on that hotbar slot.

const INK := Color("5a3d5c")
const OK_COLOR := Color("3f7a4a")
const SHORT_COLOR := Color("b0475e")

var build: Node  # the BuildSystem

var _menu: PanelContainer
var _entries: VBoxContainer
var _hotbar: HBoxContainer
var _hovered := ""


func _ready() -> void:
	_hotbar = HBoxContainer.new()
	_hotbar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hotbar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hotbar.position.y -= 70
	_hotbar.add_theme_constant_override("separation", 6)
	add_child(_hotbar)

	_menu = PanelContainer.new()
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1.0, 0.96, 0.98, 0.97)
	bg.set_content_margin_all(48)
	_menu.add_theme_stylebox_override("panel", bg)
	var scroll := ScrollContainer.new()
	_menu.add_child(scroll)
	_entries = VBoxContainer.new()
	_entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_entries.add_theme_constant_override("separation", 10)
	scroll.add_child(_entries)
	_menu.visible = false
	add_child(_menu)

	build.tool_changed.connect(func(_t): _refresh_hotbar())
	Factory.storage_changed.connect(func(_t): _refresh_hotbar())
	_refresh_hotbar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("build_menu"):
		_set_open(not _menu.visible)
		get_viewport().set_input_as_handled()
	elif _menu.visible:
		if event.is_action_pressed("release_mouse"):
			_set_open(false)
			get_viewport().set_input_as_handled()
		for i in build.HOTBAR_SIZE:
			if event.is_action_pressed("hotbar_%d" % (i + 1)) and _hovered != "":
				build.hotbar[i] = _hovered
				build.say("%s → slot %d" % [build.name_of(_hovered), i + 1])
				_refresh_hotbar()


func _set_open(open: bool) -> void:
	_menu.visible = open
	build.menu_open = open
	_hovered = ""
	if open:
		_fill_menu()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _fill_menu() -> void:
	for c in _entries.get_children():
		c.queue_free()
	_entries.add_child(_label("Build   ·   click to pick, hover + 1-9 to set a hotbar slot, Tab to close", 26))
	for category in Factory.CATEGORIES:
		_entries.add_child(_label(category.capitalize(), 22))
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 10)
		row.add_theme_constant_override("v_separation", 10)
		_entries.add_child(row)
		for id in Factory.MACHINES:
			if Factory.MACHINES[id].category == category:
				row.add_child(_entry_button(id))
	_entries.add_child(_label("House   ·   %s (T to switch)   ·   hold and drag to build rows" % Structures.MATERIALS[build.material].name, 22))
	var house := HFlowContainer.new()
	house.add_theme_constant_override("h_separation", 10)
	house.add_theme_constant_override("v_separation", 10)
	_entries.add_child(house)
	for id in Structures.PIECES:
		house.add_child(_entry_button(id))


func _entry_button(id: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(260, 84)
	for state in [["normal", Color("ffffff")], ["hover", Color("f3ecff")], ["pressed", Color("e2d6ff")], ["focus", Color("f3ecff")]]:
		var style := StyleBoxFlat.new()
		style.bg_color = state[1]
		style.set_corner_radius_all(12)
		style.set_border_width_all(2)
		style.border_color = Color("c9b6ff")
		style.set_content_margin_all(8)
		b.add_theme_stylebox_override(state[0], style)
	b.add_theme_font_size_override("font_size", 17)
	b.text = "%s\n%s" % [build.name_of(id), _cost_text(id)]
	var afford: bool = Factory.can_pay(build.cost_of(id))
	b.add_theme_color_override("font_color", OK_COLOR if afford else SHORT_COLOR)
	b.add_theme_color_override("font_hover_color", OK_COLOR if afford else SHORT_COLOR)
	b.pressed.connect(func():
		build.set_tool(id)
		_set_open(false))
	b.mouse_entered.connect(func(): _hovered = id)
	b.mouse_exited.connect(func(): if _hovered == id: _hovered = "")
	return b


func _cost_text(id: String) -> String:
	var parts := []
	var cost: Dictionary = build.cost_of(id)
	if cost.is_empty():
		return "Free (build/custom)"
	for item in cost:
		parts.append("%d/%d %s" % [Factory.totals.get(item, 0), cost[item], Factory.ITEMS[item].name])
	return ", ".join(parts)


func _refresh_hotbar() -> void:
	for c in _hotbar.get_children():
		c.queue_free()
	for i in build.HOTBAR_SIZE:
		var id: String = build.hotbar[i]
		var slot := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color("fff0f6") if id != build.tool or id == "" else Color("c9b6ff")
		style.set_corner_radius_all(8)
		style.set_content_margin_all(6)
		slot.add_theme_stylebox_override("panel", style)
		slot.custom_minimum_size = Vector2(150, 44)
		var text := "%d" % (i + 1)
		if id != "":
			text += "  " + build.name_of(id)
		var l := _label(text, 14)
		if id != "" and not Factory.can_pay(build.cost_of(id)):
			l.add_theme_color_override("font_color", SHORT_COLOR)
		slot.add_child(l)
		_hotbar.add_child(slot)


func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", INK)
	return l
