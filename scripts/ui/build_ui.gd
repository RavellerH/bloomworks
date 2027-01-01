extends CanvasLayer
## Build catalog (Tab, or B with the search ready) and the hotbar. The catalog is a drawer over the
## left of the screen, so the world stays in view: tabs, cards with pictures, and what the hovered
## one makes and costs. Hover a card and press 1-9 to put it on that hotbar slot.

const INK := UiKit.INK
const DRAWER := 0.42
## Tabs: [id, name, the tool whose picture stands for it].
const TABS := [
	["all", "All", "alchemy_table"], ["gathering", "Gather", "gatherer"], ["logistics", "Move", "ribbon"],
	["processing", "Make", "cauldron"], ["storage", "Store", "chest"], ["structures", "Build", "wall_window_box"],
	["furniture", "Decor", "armchair"], ["tools", "Paint", ""],
]
## The furniture, room by room. What isn't here comes after it.
const ROOMS := [
	["Sit and sleep", ["sofa_left", "sofa_middle", "sofa_right", "sofa_corner", "sofa", "armchair", "chair", "stool", "bench", "moon_swing", "bed", "nightstand", "blanket_chest", "vanity", "wardrobe", "dress_form", "hat_stand", "folding_screen", "bubble_bath"]],
	["Kitchen", ["counter", "counter_drawers", "counter_sink", "counter_corner", "wall_cupboard", "wall_cupboard_glass", "pan_rack", "wood_stove", "bread_oven", "bread", "cake_stand", "tea_set"]],
	["Tables and shelves", ["table", "coffee_table", "writing_desk", "bookshelf", "bookcase_low", "shelf_open", "shelf_corner", "shelf", "potion_shelf", "half_wall"]],
	["Windows, walls and rugs", ["curtain_short", "curtain_short_wide", "curtain_long", "curtain_wide", "flower_box", "painting", "mirror", "clock", "moon_ornament", "bunting", "guild_banner", "fish_frame", "flower_frame", "signboard", "rug", "rug_square", "rug_runner", "rug_half"]],
	["Lamps and fires", ["candle", "wall_lamp", "copper_lamp", "floor_lamp", "guild_lamp", "bubble_lamp", "pendant", "chandelier", "comet_lamp", "hanging_star", "fireplace", "ever_hearth"]],
	["Garden", ["garden_lamp", "fence", "mailbox", "barrel", "crate", "sack", "market_cart", "parasol", "bed_moonpetal", "bed_sunflower", "bed_lavender", "bed_toadstool", "star_tree", "moon_arch", "star_fountain", "fish_pond"]],
]

var build: Node  # the BuildSystem

var _menu: PanelContainer
var _entries: VBoxContainer
var _tab := "all"
var _tab_buttons: Dictionary = {}
var _hotbar: HBoxContainer
var _hovered := ""
var _search := LineEdit.new()
var _first_match := ""
var _quick := false
var _details: VBoxContainer  # the hovered entry: picture, recipes, cost
var _slot_name: Label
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
	_hotbar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hotbar.offset_top = -92
	_hotbar.offset_bottom = -14
	_hotbar.add_theme_constant_override("separation", 7)
	_hotbar.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_hotbar)
	_slot_name = UiKit.heading("", 17)
	_slot_name.add_theme_color_override("font_outline_color", UiKit.CREAM)
	_slot_name.add_theme_constant_override("outline_size", 8)
	_slot_name.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_slot_name.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_slot_name.offset_top = -120
	_slot_name.offset_bottom = -96
	_slot_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_slot_name)

	_menu = PanelContainer.new()
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.anchor_right = DRAWER
	_menu.offset_left = 14
	_menu.offset_top = 14
	_menu.offset_bottom = -14
	_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	_menu.add_theme_stylebox_override("panel", UiKit.panel(16.0, 20))
	add_child(_menu)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 14)
	_menu.add_child(columns)
	var tabs := VBoxContainer.new()
	tabs.add_theme_constant_override("separation", 5)
	columns.add_child(tabs)
	for tab: Array in TABS:
		tabs.add_child(_tab_button(tab))
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	columns.add_child(content)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	content.add_child(header)
	header.add_child(UiKit.heading("Build", 26))
	_search.placeholder_text = "Search…"
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.text_changed.connect(func(_text): _fill_menu())
	_search.text_submitted.connect(func(_text): _choose(_first_match))
	header.add_child(_search)
	var close := Button.new()
	close.text = "✕"
	close.pressed.connect(_set_open.bind(false))
	header.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	_entries = VBoxContainer.new()
	_entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_entries.add_theme_constant_override("separation", 8)
	scroll.add_child(_entries)
	var foot := PanelContainer.new()
	foot.add_theme_stylebox_override("panel", UiKit.box(UiKit.TILE, Color("e3cfa6"), 14, 1, 12.0))
	foot.custom_minimum_size.y = 176
	content.add_child(foot)
	_details = VBoxContainer.new()
	_details.add_theme_constant_override("separation", 7)
	foot.add_child(_details)
	_show_details("")
	_menu.visible = false

	_make_paint_panel()
	build.paint_panel_requested.connect(func(): _show_paint_panel(not _paint_panel.visible))
	build.tool_changed.connect(func(t):
		_refresh_hotbar()
		if t != build.PAINT and _paint_panel.visible:
			_show_paint_panel(false))
	Factory.storage_changed.connect(func(_t):      # a busy workshop says so many times a second
		if not _bar_waits:
			_bar_waits = true
			_look_at_bar.call_deferred())
	_refresh_hotbar()


## Paint colours: Hue / Saturation / Brightness sliders, Variance (how much each painted piece
## drifts from the colour), the design-study swatches and the last colours used. T or Esc closes.
func _make_paint_panel() -> void:
	_paint_panel = PanelContainer.new()
	_paint_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_paint_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_paint_panel.offset_right = -24
	_paint_panel.offset_top = 56
	_paint_panel.add_theme_stylebox_override("panel", UiKit.panel(16.0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_paint_panel.add_child(box)
	box.add_child(UiKit.heading("Paint", 22))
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
			if event.is_action_pressed("hotbar_%d" % (i + 1)) and _hovered != "" and _known(_hovered):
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
	for bar: Control in [_hotbar, _slot_name]:
		var middle := (1.0 + DRAWER) / 2.0 if open else 0.5
		bar.set_anchor_and_offset(SIDE_LEFT, middle, 0.0, true)
		bar.set_anchor_and_offset(SIDE_RIGHT, middle, 0.0, true)
	if open:
		_show_details(build.tool)
		_search.clear()
		_fill_menu()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if _quick:
			_search.grab_focus()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _tab_button(tab: Array) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(74, 68)
	b.pressed.connect(func():
		_tab = tab[0]
		_search.clear()
		_fill_menu())
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", -2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(column)
	if tab[2] != "":
		var picture := UiKit.picture(UiKit.tool_icon(tab[2]), 38)
		column.add_child(picture)
	else:
		column.add_child(_brush(38))
	var name := UiKit.label(tab[1], 12)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(name)
	_tab_buttons[tab[0]] = b
	return b


## The paint brush has no model: a drawn one, dipped in the current colour.
func _brush(size: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(size, size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var o := Vector2((c.size.x - size) / 2.0, 0)
		c.draw_line(o + Vector2(0.82, 0.14) * size, o + Vector2(0.46, 0.54) * size, Color("9a6a42"), size * 0.12, true)
		c.draw_line(o + Vector2(0.5, 0.5) * size, o + Vector2(0.4, 0.61) * size, UiKit.GOLD, size * 0.17, true)
		c.draw_circle(o + Vector2(0.31, 0.71) * size, size * 0.15, build.paint_color, true, -1.0, true)
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(0.43, 0.66) * size, o + Vector2(0.36, 0.59) * size, o + Vector2(0.13, 0.9) * size]), build.paint_color))
	return c


func _fill_menu() -> void:
	for c in _entries.get_children():
		_entries.remove_child(c)
		c.queue_free()
	_first_match = ""
	var searching := _search.text.strip_edges() != ""
	for id in _tab_buttons:
		var on: bool = id == _tab and not searching
		_tab_buttons[id].add_theme_stylebox_override("normal", UiKit.box(UiKit.HONEY if on else Color("fff3dc"), UiKit.GOLD if on else Color("e6d3ab"), 12, 2, 4.0))
	var groups := []
	for category in Factory.CATEGORIES:
		groups.append([category, {"gathering": "Gather", "logistics": "Move", "processing": "Make", "storage": "Store"}[category],
			Factory.MACHINES.keys().filter(func(id): return Factory.MACHINES[id].category == category)])
	groups.append(["structures", "Build  ·  %s" % Structures.MATERIALS[build.material].name, Structures.PIECES.keys().filter(func(id): return not Structures.PIECES[id].has("hidden"))])
	for room: Array in ROOMS:
		groups.append(["furniture", room[0], room[1]])
	groups.append(["furniture", "More for the home", Decor.ITEMS.keys().filter(func(id: String) -> bool: return not ROOMS.any(func(room: Array) -> bool: return id in room[1]))])
	groups.append(["tools", "Houses, rooms, paint, copies and the land", [build.HOUSE, build.ROOM, build.DORMER, build.SKYLIGHT, build.TOWER, build.LINE, build.GARDEN, build.FIELD, build.PAINT, build.COPY, build.LAND]])
	for group: Array in groups:
		if not searching and _tab != "all" and _tab != group[0]:
			continue
		var matching: Array = group[2].filter(_matches)
		if matching.is_empty():
			continue
		_entries.add_child(UiKit.heading(group[1], 18, UiKit.GOLD_DEEP))
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 8)
		row.add_theme_constant_override("v_separation", 8)
		_entries.add_child(row)
		for id in matching:
			row.add_child(_entry_button(id))
	if _first_match == "":
		_entries.add_child(UiKit.label("Nothing by that name", 16, UiKit.INK_SOFT))


func _matches(id: String) -> bool:
	var query := _search.text.strip_edges().to_lower()
	return query.is_empty() or build.name_of(id).to_lower().contains(query)


## Whether she has the pattern: some furnishings are sold in town.
func _known(id: String) -> bool:
	return (not build.is_decor(id) or Shops.has("decor:" + id)) and Unlocks.waits_for(id) == ""


func _choose(id: String) -> void:
	if id == "" or not _known(id):
		return
	build.set_tool(id)
	_set_open(false)


func _entry_button(id: String) -> Button:
	var b := Button.new()
	if _first_match == "" or (not _known(_first_match) and _known(id)):
		_first_match = id
	b.custom_minimum_size = Vector2(98, 110)
	var afford: bool = Factory.can_pay(build.cost_of(id))
	var on: bool = id == build.tool
	b.add_theme_stylebox_override("normal", UiKit.box(UiKit.HONEY if on else Color.WHITE, UiKit.GOLD if on else UiKit.LILAC, 14, 2, 4.0))
	b.add_theme_stylebox_override("hover", UiKit.box(Color("fff3d0"), UiKit.GOLD, 14, 2, 4.0))
	b.add_theme_stylebox_override("pressed", UiKit.box(UiKit.HONEY, UiKit.GOLD, 14, 2, 4.0))
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(column)
	var picture: Control = _brush(60) if id == build.PAINT else UiKit.picture(UiKit.tool_icon(id), 62)
	picture.modulate = Color.WHITE if afford and _known(id) else Color(1, 1, 1, 0.55)
	if not _known(id):
		b.modulate.a = 0.6
	column.add_child(picture)
	var name := UiKit.label(build.name_of(id), 12, INK if afford else UiKit.SHORT)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name.size_flags_vertical = Control.SIZE_EXPAND_FILL
	name.add_theme_constant_override("line_spacing", -4)
	name.clip_text = false
	name.max_lines_visible = 2
	column.add_child(name)
	b.pressed.connect(_choose.bind(id))
	b.mouse_entered.connect(func():
		_hovered = id
		_show_details(id))
	b.mouse_exited.connect(func(): if _hovered == id: _hovered = "")
	return b


## The card at the foot of the drawer: what it is, what it makes, what it costs.
func _show_details(id: String) -> void:
	for c in _details.get_children():
		_details.remove_child(c)
		c.queue_free()
	if id == "":
		_details.add_child(UiKit.heading("Pick something to build", 18))
		_details.add_child(UiKit.key_row([["1–9", "over a card puts it on the hotbar"]], 14))
		return
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	_details.add_child(head)
	head.add_child(_brush(56) if id == build.PAINT else UiKit.picture(UiKit.tool_icon(id), 58))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	head.add_child(text)
	text.add_child(UiKit.heading(build.name_of(id), 20))
	var about := UiKit.label(_about(id), 14, UiKit.INK_SOFT)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(about)
	if Factory.MACHINES.has(id):
		var recipes := HFlowContainer.new()
		recipes.add_theme_constant_override("h_separation", 20)
		recipes.add_theme_constant_override("v_separation", 4)
		for rid in Factory.recipes_for(id).slice(0, 4):
			recipes.add_child(UiKit.recipe_row(Factory.RECIPES[rid], 34.0))
		var more: int = Factory.recipes_for(id).size() - 4
		if more > 0:
			recipes.add_child(UiKit.label("+%d more" % more, 14, UiKit.INK_SOFT))
		if recipes.get_child_count() == 0:
			recipes.free()
		else:
			_details.add_child(recipes)
	var cost := HBoxContainer.new()
	cost.add_theme_constant_override("separation", 6)
	_details.add_child(cost)
	var price: Dictionary = build.cost_of(id)
	if not _known(id):
		pass
	elif price.is_empty() or Factory.creative:
		cost.add_child(UiKit.label("Free to build", 14, UiKit.OK))
	else:
		cost.add_child(UiKit.label("Costs", 14, UiKit.INK_SOFT))
		for item in price:
			var have := int(Factory.totals.get(item, 0))
			cost.add_child(UiKit.item_tile(item, "%d/%d" % [mini(have, 999), price[item]], 44.0, have < int(price[item])))
		for item: String in Factory.missing(price):
			var how := UiKit.label(UiKit.how_to_get(item), 13, UiKit.INK_SOFT)
			how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_details.add_child(how)


func _about(id: String) -> String:
	if id == build.PAINT:
		return "Colours pieces and machines. RMB clears, T picks the colour. Hold Shift to paint a whole house at once."
	if id in [build.COPY, build.PASTE]:
		return "Hold and drag over anything you built, then put the copy down as often as you like. R turns it."
	if id == build.HOUSE:
		return "Hold and drag on the ground, and a whole house comes up: walls, windows, a roof, and a door toward the path. Click a house to pull its sides, raise it, move it or turn it. You can change any part of it afterwards."
	if id == build.ROOM:
		return "Point into a room of a house, and a whole room of furniture stands there: a kitchen, a bedroom, a sitting room and more. T changes which, R turns it. It keeps clear of doors and of what's there already. The last one on T keeps a room of your own, to put down again elsewhere."
	if id == build.DORMER:
		return "A window with a little roof of its own, for the slope of a Roof or a Hip Roof. Point at the slope and click. RMB takes it out. T makes the whole roof low, medium or steep: a dormer needs some height."
	if id == build.SKYLIGHT:
		return "A window that lies flat in the slope of a roof, so you can see the sky from your bed. Point at the slope and click. RMB takes it out. T makes the whole roof low, medium or steep."
	if id == build.LINE:
		return "Hold and draw on the ground: a stone path, a fence, a low wall or a hedge comes up along the line. T changes which, R how wide a path is. Where a path goes through a fence there's a gate, and on a steep bit it has steps. RMB rubs out."
	if id == build.TOWER:
		return "Hold where its middle should be and pull outward: a round tower stands there, with its door toward you and a stair inside. R changes how many floors it has, T its stone. It works on a tower that stands, too."
	if id == build.GARDEN:
		return "Hold and draw: a bed of flowers grows along the line. T changes to a pond, which fills whatever you draw round, to bare earth, or to ivy: draw that along a wall, as high as it should grow. RMB rubs out, and a pond takes its hollow with it."
	if id == build.FIELD:
		return "Hold and drag on the ground: a field with a fence round it, and baskets along one side that fill by themselves. T chooses what grows there, or hens, cows or goats, R which side the baskets are. E empties a basket. Put a gatherer on the round stone and lead a ribbon from it, and it goes wherever you like. RMB takes the field away."
	if id == build.LAND:
		return "Levels, raises, lowers or softens a patch of wild ground, and the grass goes along with it. T changes what it does, R how much it takes in, and RMB puts the ground back."
	if build.is_piece(id):
		return "Hold and draw: the walls follow, round corners too, and all the way round makes a room. Click a wall that's there to change it to this one. R turns it, and slants it from corner to corner. T changes the material." if Structures.PIECES.get(id, {}).get("slot", "") == "edge" else "Snaps to the house grid. Hold to drag a row, T changes its material."
	if Unlocks.waits_for(id) != "":
		return "Opens with the end of %s." % Unlocks.waits_for(id)
	if not _known(id):
		return "%s sold at %s." % ["The seeds are" if Decor.ITEMS[id].has("grows") else "The pattern is", Shops.LIST[Shops.seller("decor:" + id)].name]
	if build.is_decor(id):
		var d: Dictionary = Decor.ITEMS[id]
		var where: String = {"floor": "Stands on floors", "wall": "Hangs on walls", "ceiling": "Hangs from ceilings"}[d.mount]
		if d.has("window"):
			return "Point at a window, and they hang in the middle of it. Hold Alt to hang them anywhere on the wall."
		if d.has("corner"):
			return "Goes into the corner of a room: walls behind it and on its left. R turns it. The straight ones go on from both its ends."
		if id.begins_with("sofa_"):
			return "Put them side by side for as long a sofa as you like. Near a wall it goes right up against it."
		if d.get("small", false):
			where += ", tables and shelves"
		return where + (". Small things can sit on top." if d.get("top", false) else ".")
	var m: Dictionary = Factory.MACHINES[id]
	if id in RibbonPath.BANDS:
		return "Carries up to %s things a minute. Hold and draw it from one machine to another: it finds its way, corners and all." % UiKit.much(float(m.speed) * 60.0)
	if m.has("gathers"):
		var what: Array = m.gathers
		return "Gathers %s: %s a minute. Place it on a patch." % ["whatever the patch grows" if what.is_empty() else ", ".join(what.map(func(i): return Factory.ITEMS[i].name)), UiKit.much(Factory.gathered_in_a_minute(id))]
	if m.has("span"):
		return "Soars up to %d m from one place to another, bending as it needs to and over whatever is between. Click where it starts, then where it ends. T sets the height." % int(ArcPath.LONGEST)
	if m.has("well"):
		return "Lead a ribbon of whatever you have too much of to it. Enough thrown in is a wish, and wishes buy things nobody sells."
	if m.has("burrow"):
		return "Takes a pipe under ribbons and machines. Put two facing each other, up to %d squares apart." % int(m.burrow)
	if m.has("gate"):
		return "A pipe with a wheel on it: E opens and shuts it."
	if m.has("brook"):
		return "Liquids run through it any way they like, and up or down a storey. Pipes side by side join up, and pour into whatever wants what's in them."
	if m.has("courier"):
		return {"broom": "A broom that flies %d things at a time to another post, over anything.",
			"carriage": "Drive the pumpkin carriage to another stop once, and it goes on carrying %d things at a time along that road.",
			"raft": "Steer the lily raft to another dock once. It carries %d things at a time by river, lake and sea.",
			"rail": "The biggest loads: %d things at a time, and fast. Join two stations with Moonrail Posts."}[m.courier] % int(m.load)
	if m.has("rails"):
		return "Holds the rails up. Each new one joins the last, up to %d m away, on any slope." % int(Factory.RAIL_SPAN)
	if m.has("speed"):
		return "Carries things along, one after another."
	if m.has("capacity"):
		return "%d slots, a stack of %d in each: up to %d things. Takes ribbons from any side and sends out the front.%s" % [int(m.slots), Factory.STACK, int(m.capacity), " Up to %d can stand on one another: when the lowest is full, the next one fills." % Factory.STACKED if m.has("stack") else ""]
	return "Turns what a ribbon brings it into something new." if not Factory.recipes_for(id).is_empty() else ""


var _bar_waits := false
var _bar_shows := []


## Draws the bar again only if something on it can be paid for now that couldn't, or the other way about.
func _look_at_bar() -> void:
	_bar_waits = false
	if _what_can_be_paid() != _bar_shows:
		_refresh_hotbar()


func _what_can_be_paid() -> Array:
	return build.hotbar.map(func(id: String) -> bool: return id == "" or Factory.can_pay(build.cost_of(id)))


func _refresh_hotbar() -> void:
	_bar_shows = _what_can_be_paid()
	for c in _hotbar.get_children():
		_hotbar.remove_child(c)
		c.queue_free()
	var held := ""
	for i in build.HOTBAR_SIZE:
		var id: String = build.hotbar[i]
		var on: bool = id != "" and id == build.tool
		if on:
			held = build.name_of(id)
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(66, 78)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tile := PanelContainer.new()
		var style := UiKit.box(UiKit.HONEY if on else Color(UiKit.CREAM, 0.93), UiKit.GOLD, 14, 3 if on else 2, 5.0)
		style.shadow_color = Color(UiKit.LILAC, 0.7)
		style.shadow_size = 3
		tile.add_theme_stylebox_override("panel", style)
		tile.position = Vector2(0, 0 if on else 10)
		tile.size = Vector2(66, 66)
		slot.add_child(tile)
		if id != "":
			var picture: Control = _brush(52) if id == build.PAINT else UiKit.picture(UiKit.tool_icon(id), 52)
			if not Factory.can_pay(build.cost_of(id)):
				picture.modulate = Color(1, 0.75, 0.78, 0.6)
			tile.add_child(picture)
		var number := PanelContainer.new()
		var tag := UiKit.box(UiKit.INK if not on else UiKit.GOLD_DEEP, UiKit.CREAM, 8, 1, 0.0)
		tag.content_margin_left = 6
		tag.content_margin_right = 6
		number.add_theme_stylebox_override("panel", tag)
		number.position = tile.position + Vector2(-4, -7)
		number.add_child(UiKit.label(str(i + 1), 12, UiKit.CREAM))
		slot.add_child(number)
		_hotbar.add_child(slot)
	if held == "" and build.tool != "":
		held = build.name_of(build.tool)
	_slot_name.text = held


func _label(text: String, size: int) -> Label:
	return UiKit.label(text, size)
