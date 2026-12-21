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
var _search := LineEdit.new()
var _first_match := ""
var _quick := false
var _details: Label  # input → output of the hovered entry
var _paint_panel: PanelContainer
var _paint_preview: ColorRect
var _motif_pick: OptionButton
const PREVIEW_SHADER := """shader_type canvas_item;
uniform sampler2D mask : repeat_enable, filter_linear_mipmap;
uniform vec3 base_color : source_color;
uniform vec3 accent_color : source_color;
uniform bool plain = true;
void fragment() {
	vec2 m = plain ? vec2(0.0, 1.0) : texture(mask, UV * vec2(2.0, 0.35)).rg;
	COLOR = vec4(mix(base_color, accent_color, m.r) * m.g, 1.0);
}
"""
var _sliders := {}  # "h" / "s" / "v" / "var" -> HSlider
var _recent: HBoxContainer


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
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	_menu.add_child(content)
	var header := HBoxContainer.new()
	content.add_child(header)
	_search.placeholder_text = "Search machines and buildings…"
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.text_changed.connect(func(_text): _fill_menu())
	_search.text_submitted.connect(func(_text): _choose(_first_match))
	header.add_child(_search)
	var close := Button.new()
	close.text = "Close"
	close.pressed.connect(_set_open.bind(false))
	header.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)
	_entries = VBoxContainer.new()
	_entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_entries.add_theme_constant_override("separation", 10)
	scroll.add_child(_entries)
	_details = _label("Hover an entry to see what it takes in and gives out", 18)
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_details)
	_menu.visible = false
	add_child(_menu)

	_make_paint_panel()
	build.paint_panel_requested.connect(func(): _show_paint_panel(not _paint_panel.visible))
	build.tool_changed.connect(func(t):
		_refresh_hotbar()
		if t != build.PAINT and _paint_panel.visible:
			_show_paint_panel(false))
	Factory.storage_changed.connect(func(_t): _refresh_hotbar())
	_refresh_hotbar()


## Paint colours: Hue / Saturation / Brightness sliders, Variance (how much each painted piece
## drifts from the colour), the design-study swatches and the last colours used. T or Esc closes.
func _make_paint_panel() -> void:
	_paint_panel = PanelContainer.new()
	_paint_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_paint_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_paint_panel.offset_right = -24
	_paint_panel.offset_top = 56
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1.0, 0.96, 0.98, 0.97)
	bg.set_corner_radius_all(16)
	bg.set_border_width_all(2)
	bg.border_color = Color("c9a85c")
	bg.set_content_margin_all(16)
	_paint_panel.add_theme_stylebox_override("panel", bg)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_paint_panel.add_child(box)
	box.add_child(_label("Paint", 22))
	_paint_preview = ColorRect.new()
	_paint_preview.custom_minimum_size = Vector2(320, 56)
	var preview_shader := Shader.new()
	preview_shader.code = PREVIEW_SHADER
	_paint_preview.material = ShaderMaterial.new()
	_paint_preview.material.shader = preview_shader
	box.add_child(_paint_preview)
	for row in [["h", "Hue"], ["s", "Saturation"], ["v", "Brightness"], ["var", "Variance"]]:
		var line := HBoxContainer.new()
		var name := _label(row[1], 15)
		name.custom_minimum_size.x = 96
		line.add_child(name)
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.01
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.value_changed.connect(func(_v): _apply_sliders())
		line.add_child(slider)
		box.add_child(line)
		_sliders[row[0]] = slider
	var zone_line := HBoxContainer.new()
	var zone_name := _label("Walls", 15)
	zone_name.custom_minimum_size.x = 96
	zone_line.add_child(zone_name)
	var zone := OptionButton.new()
	zone.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zone.add_item("Whole face")
	zone.add_item("Wainscot (below rail)")
	zone.item_selected.connect(func(i: int):
		build.paint_low = i == 1
		build.tool_changed.emit(build.tool))
	zone_line.add_child(zone)
	box.add_child(zone_line)
	var motif_line := HBoxContainer.new()
	var motif_name := _label("Motif", 15)
	motif_name.custom_minimum_size.x = 96
	motif_line.add_child(motif_name)
	_motif_pick = OptionButton.new()
	_motif_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_motif_pick.add_item("Plain colour")
	_motif_pick.set_item_metadata(0, "")
	for group in Motifs.GROUPS:
		_motif_pick.add_separator(group[0])
		for m in group[1]:
			_motif_pick.add_item(m[1])
			_motif_pick.set_item_metadata(_motif_pick.item_count - 1, m[0])
	_motif_pick.item_selected.connect(func(i: int):
		build.paint_motif = _motif_pick.get_item_metadata(i)
		_sync_sliders())
	motif_line.add_child(_motif_pick)
	box.add_child(motif_line)
	var accent_line := HBoxContainer.new()
	var accent_name := _label("Accent", 15)
	accent_name.custom_minimum_size.x = 96
	accent_line.add_child(accent_name)
	for hex in ["fff4e0", "ffffff", "6b4a3a", "c9a85c", "8f88a6", "3d3350"]:
		var b := _swatch(hex)
		b.custom_minimum_size = Vector2(32, 26)
		b.pressed.connect(func():
			build.paint_accent = Color(hex)
			_sync_sliders())
		accent_line.add_child(b)
	box.add_child(accent_line)
	box.add_child(_label("Palette", 15))
	var grid := GridContainer.new()
	grid.columns = 6
	box.add_child(grid)
	for p in build.PAINTS:
		var b := _swatch(p[1])
		b.pressed.connect(func():
			build.paint_color = Color(p[1])
			_sync_sliders())
		grid.add_child(b)
	box.add_child(_label("Recent", 15))
	_recent = HBoxContainer.new()
	box.add_child(_recent)
	box.add_child(_label("Each wall face paints on its own.  T or Esc to close", 13))
	_paint_panel.visible = false
	add_child(_paint_panel)


func _swatch(paint: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(44, 32)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(paint.get_slice(":", 0))
	style.set_corner_radius_all(8)
	style.set_border_width_all(2)
	style.border_color = Color("8f88a6")
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, style)
	return b


func _show_paint_panel(open: bool) -> void:
	_paint_panel.visible = open
	build.menu_open = open
	build.player.controls_locked = open
	if open:
		_sync_sliders()
		for c in _recent.get_children():
			c.queue_free()
		for paint in build.recent_paints:
			var b := _swatch(paint)
			b.pressed.connect(func():
				build.set_paint(paint)
				_sync_sliders())
			_recent.add_child(b)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED


func _sync_sliders() -> void:
	var c: Color = build.paint_color
	for key in _sliders:
		_sliders[key].set_value_no_signal({"h": c.h, "s": c.s, "v": c.v, "var": build.paint_variance}[key])
	for i in _motif_pick.item_count:
		if not _motif_pick.is_item_separator(i) and _motif_pick.get_item_metadata(i) == build.paint_motif:
			_motif_pick.select(i)
	_update_preview()


func _update_preview() -> void:
	var mat: ShaderMaterial = _paint_preview.material
	mat.set_shader_parameter("base_color", build.paint_color)
	mat.set_shader_parameter("accent_color", build.paint_accent)
	mat.set_shader_parameter("plain", build.paint_motif == "")
	if build.paint_motif != "":
		mat.set_shader_parameter("mask", Motifs.texture(build.paint_motif))
	build.tool_changed.emit(build.tool)


func _apply_sliders() -> void:
	build.paint_color = Color.from_hsv(_sliders.h.value, _sliders.s.value, _sliders.v.value)
	build.paint_variance = _sliders["var"].value
	_update_preview()


func _unhandled_input(event: InputEvent) -> void:
	if _paint_panel.visible:
		if event.is_action_pressed("cycle_material") or event.is_action_pressed("release_mouse"):
			_show_paint_panel(false)
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("quick_build"):
		if not build.menu_open or _menu.visible:
			_quick = true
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


func _input(event: InputEvent) -> void:
	# LineEdit normally consumes Tab as focus navigation and Esc as edit cancellation.
	if not _menu.visible and build.menu_open:
		return
	if event.is_action_pressed("build_menu"):
		_quick = false
		_set_open(not _menu.visible)
		get_viewport().set_input_as_handled()
	elif _menu.visible and event.is_action_pressed("release_mouse"):
		_set_open(false)
		get_viewport().set_input_as_handled()


func _set_open(open: bool) -> void:
	_menu.visible = open
	build.menu_open = open
	build.player.controls_locked = open
	_hovered = ""
	if open:
		_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if _quick:
			_menu.anchor_right = 0.44
			_menu.offset_left = 18
			_menu.offset_top = 22
			_menu.offset_bottom = -95
		_search.clear()
		_fill_menu()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if _quick:
			_search.grab_focus()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _fill_menu() -> void:
	for c in _entries.get_children():
		_entries.remove_child(c)
		c.queue_free()
	_first_match = ""
	if not _quick:
		_entries.add_child(_label("Build   ·   click to pick, hover + 1–9 to set a hotbar slot", 24))
	for category in Factory.CATEGORIES:
		var matching := []
		for id in Factory.MACHINES:
			if Factory.MACHINES[id].category == category and _matches(id):
				matching.append(id)
		if matching.is_empty():
			continue
		_entries.add_child(_label(category.capitalize(), 22))
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 10)
		row.add_theme_constant_override("v_separation", 10)
		_entries.add_child(row)
		for id in matching:
			row.add_child(_entry_button(id))
	var house := HFlowContainer.new()
	house.add_theme_constant_override("h_separation", 10)
	house.add_theme_constant_override("v_separation", 10)
	for id in Structures.PIECES:
		if _matches(id):
			house.add_child(_entry_button(id))
	if house.get_child_count() > 0:
		_entries.add_child(_label("Structures  ·  %s" % Structures.MATERIALS[build.material].name, 22))
		_entries.add_child(house)
	else:
		house.free()
	var decor := HFlowContainer.new()
	decor.add_theme_constant_override("h_separation", 10)
	decor.add_theme_constant_override("v_separation", 10)
	for id in Decor.ITEMS:
		if _matches(id):
			decor.add_child(_entry_button(id))
	if decor.get_child_count() > 0:
		_entries.add_child(_label("Furniture  ·  floors, walls, ceilings", 22))
		_entries.add_child(decor)
	else:
		decor.free()
	if _matches(build.PAINT):
		_entries.add_child(_label("Tools", 22))
		_entries.add_child(_entry_button(build.PAINT))
	if _first_match == "":
		_entries.add_child(_label("No matching build tools", 18))


func _matches(id: String) -> bool:
	var query := _search.text.strip_edges().to_lower()
	return query.is_empty() or build.name_of(id).to_lower().contains(query)


func _choose(id: String) -> void:
	if id == "":
		return
	build.set_tool(id)
	_set_open(false)


func _entry_button(id: String) -> Button:
	var b := Button.new()
	if _first_match == "":
		_first_match = id
	b.custom_minimum_size = Vector2(205, 62) if _quick else Vector2(260, 84)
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
	b.pressed.connect(_choose.bind(id))
	b.mouse_entered.connect(func():
		_hovered = id
		_details.text = _io_text(id))
	b.mouse_exited.connect(func(): if _hovered == id: _hovered = "")
	return b


## What a tool takes in and gives out, for the hover tooltip.
func _io_text(id: String) -> String:
	if id == build.PAINT:
		return "Paint Brush (P)\nLMB paints a building piece or machine, RMB clears it, T picks the next colour."
	if build.is_piece(id):
		return "%s\nCost: %s" % [build.name_of(id), _cost_text(id)]
	if build.is_decor(id):
		var d: Dictionary = Decor.ITEMS[id]
		var where: String = {"floor": "Stands on floors", "wall": "Hangs on walls", "ceiling": "Hangs from ceilings"}[d.mount]
		if d.get("small", false):
			where += ", tables and shelves"
		if d.get("top", false):
			where += ". Small things can sit on top"
		return "%s\n%s. Snaps to a 25 cm grid; R turns 90°, Shift+R 15°.\nE on a placed item picks it up to move it." % [d.name, where]
	var m: Dictionary = Factory.MACHINES[id]
	var lines := [m.name]
	if m.has("gathers"):
		var what: Array = m.gathers
		lines.append("Place on a resource patch. Gathers %s every %ss." % ["whatever the patch grows" if what.is_empty() else ", ".join(what.map(func(i): return Factory.ITEMS[i].name)), m.interval])
	for rid in Factory.recipes_for(id):
		var r: Dictionary = Factory.RECIPES[rid]
		lines.append("%s  →  %s   (%ss)" % [_items_text(r["in"]), _items_text(r.out), r.time])
	lines.append("Cost: %s" % _cost_text(id))
	return "\n".join(lines)


func _items_text(items: Dictionary) -> String:
	var parts := []
	for item in items:
		parts.append("%d %s" % [items[item], Factory.ITEMS[item].name])
	return " + ".join(parts)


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
