class_name Hud
extends CanvasLayer
## What stays on screen while playing, kept to the edges: the day clock, one line of story with
## the way to go, a prompt for whatever is aimed at, a card for the machine in view, little toasts
## for what lands in the bag. I opens the bag, H the list of keys, F3 the numbers for developers.

const HELP := [
	["W A S D", "Walk"], ["Shift", "Run"], ["Ctrl", "Tiptoe, or dive"], ["Space", "Jump"], ["F", "Broom  (Space / Ctrl up, down)"],
	["Tab", "Build catalog"], ["1–9", "Hotbar"], ["R", "Rotate"], ["Q", "Put the tool away"],
	["LMB", "Place, or cast"], ["RMB", "Take down"], ["E", "Use, talk, gather"], ["P", "Paint brush  (T colours)"], ["X", "Copy a piece of the factory"], ["Z  Y", "Undo, redo"],
	["I", "Bag"], ["J", "Journal and requests"], ["N", "World map"], ["M", "Minimap"],
	["V", "First or third person"], ["C", "Wardrobe"], ["F5  F9", "Save, load"], ["F8", "Creative or Survival"],
	["F10", "Picture quality"], ["Esc", "Menu, settings"],
]
const TOAST_TIME := 2.6

var player: CharacterBody3D
var build: Node
var guide: Guide
var debug_text: Callable   # the developers' readout (F3)

var _clock: Label
var _day: Label
var _sky: Control
var _quest: PanelContainer
var _quest_title: Label
var _quest_text: Label
var _quest_way: Label
var _quest_words := ""
var _quest_more: VBoxContainer   # keys for a first step, or how to make what is missing
var _needle: Control
var _prompt: PanelContainer
var _prompt_text := ""
var _card: PanelContainer
var _card_box: VBoxContainer
var _card_key := ""
var _card_status: Label
var _card_size := -1
var _card_drawn := ""
var _say: PanelContainer
var _say_label: Label
var _toasts: VBoxContainer
var _toast_of: Dictionary = {}   # item id -> {node, label, count, left}
var _bag_before: Dictionary = {}
var _bag: PanelContainer
var _bag_grid: GridContainer
var _coins: Label
var _help: PanelContainer
var _debug: Label
var _angle := 0.0


func _ready() -> void:
	_make_clock()
	_make_quest()
	_make_cross()
	_prompt = _pill(Control.PRESET_CENTER, Vector2(0, 74))
	_say = _pill(Control.PRESET_CENTER_TOP, Vector2(0, 26))
	_say_label = UiKit.label("", 17)
	_say.add_child(_say_label)
	_make_card()
	_toasts = VBoxContainer.new()
	_toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_toasts.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_toasts.grow_vertical = Control.GROW_DIRECTION_BOTH
	_toasts.offset_right = -18
	_toasts.add_theme_constant_override("separation", 6)
	add_child(_toasts)
	_make_bag()
	_make_help()
	var corner := UiKit.key_row([["H", "Keys"], ["I", "Bag"], ["Tab", "Build"]], 13)
	corner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	corner.offset_left = 18
	corner.offset_bottom = -14
	corner.modulate.a = 0.85
	for c in corner.get_children():
		if c is Label:
			_outline(c)
	add_child(corner)
	_debug = UiKit.label("", 13)
	_outline(_debug)
	_debug.position = Vector2(18, 190)
	_debug.visible = false
	add_child(_debug)
	_bag_before = Factory.totals.duplicate()
	Factory.storage_changed.connect(_on_bag)


func _outline(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", UiKit.CREAM)
	l.add_theme_constant_override("outline_size", 7)


func _pill(preset: Control.LayoutPreset, at: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	var s := UiKit.panel(7.0, 18)
	s.content_margin_left = 16
	s.content_margin_right = 16
	p.add_theme_stylebox_override("panel", s)
	p.set_anchors_and_offsets_preset(preset)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.offset_top += at.y
	p.offset_bottom += at.y
	p.visible = false
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	return p


func _make_clock() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.panel(8.0, 30))
	p.position = Vector2(18, 16)
	add_child(p)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	p.add_child(row)
	_sky = Control.new()
	_sky.custom_minimum_size = Vector2(46, 46)
	_sky.draw.connect(_draw_sky)
	row.add_child(_sky)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", -5)
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(text)
	_clock = UiKit.heading("", 23)
	text.add_child(_clock)
	_day = UiKit.label("", 13, UiKit.INK_SOFT)
	text.add_child(_day)
	var gap := Control.new()
	gap.custom_minimum_size.x = 6
	row.add_child(gap)


## A little window on the sky: the sun or a crescent moon rides an arc across it.
func _draw_sky() -> void:
	var c := _sky.size / 2.0
	var h := Town.hour()
	var day := h >= 6.0 and h < 18.5
	var dusk := 1.0 - clampf(minf(absf(h - 6.0), absf(h - 18.5)) / 1.5, 0.0, 1.0)
	_sky.draw_circle(c, 22.0, (Color("9fd8f4") if day else Color("34407a")).lerp(Color("ffb38a"), dusk * 0.8), true, -1.0, true)
	var t := (h - 6.0) / 12.5 if day else fposmod(h - 18.5, 24.0) / 11.5
	var at := c + Vector2(-cos(t * PI) * 13.0, 7.0 - sin(t * PI) * 15.0)
	if day:
		_sky.draw_circle(at, 6.5, Color("ffd24a"), true, -1.0, true)
		for k in 8:
			var ray := Vector2.from_angle(TAU * k / 8.0)
			_sky.draw_line(at + ray * 8.0, at + ray * 10.0, Color("ffd24a"), 1.6, true)
	else:
		_sky.draw_circle(at, 6.5, Color("fff4d0"), true, -1.0, true)
		_sky.draw_circle(at + Vector2(3.4, -1.8), 5.6, Color("34407a").lerp(Color("ffb38a"), dusk * 0.8), true, -1.0, true)
		for k in 3:
			_sky.draw_circle(c + Vector2([-12, 9, 2][k], [-5, 6, -14][k]), 1.1, Color("fff4d0"), true, -1.0, true)
	var cloud := Weather.amount("cloud")
	if cloud > 0.2:
		for puff: Array in [[Vector2(-8, 6), 6.0], [Vector2(0, 3), 8.0], [Vector2(8, 6), 6.0], [Vector2(0, 8), 6.0]]:
			_sky.draw_circle(c + puff[0], puff[1], Color("fdfbff").lerp(Color("a9b4c8"), cloud * 0.6), true, -1.0, true)
	if Weather.amount("rain") > 0.3:
		for x: float in [-8.0, -1.0, 6.0]:
			_sky.draw_line(c + Vector2(x, 13), c + Vector2(x - 2, 18), Color("5f9fe0"), 2.0, true)
	if Weather.amount("petals") > 0.3:
		for at_petal: Vector2 in [Vector2(-10, 8), Vector2(3, 12), Vector2(11, 3)]:
			_sky.draw_circle(c + at_petal, 2.6, Color("ff9cc6"), true, -1.0, true)
	_sky.draw_arc(c, 22.0, 0.0, TAU, 48, UiKit.GOLD, 2.0, true)


func _make_quest() -> void:
	_quest = PanelContainer.new()
	var s := UiKit.panel(10.0, 14)
	s.content_margin_left = 14
	s.content_margin_right = 16
	_quest.add_theme_stylebox_override("panel", s)
	_quest.position = Vector2(18, 94)
	add_child(_quest)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_quest.add_child(row)
	var way := VBoxContainer.new()
	way.add_theme_constant_override("separation", 0)
	row.add_child(way)
	_needle = Control.new()
	_needle.custom_minimum_size = Vector2(40, 32)
	_needle.draw.connect(_draw_needle)
	way.add_child(_needle)
	_quest_way = UiKit.label("", 12, UiKit.GOLD_DEEP)
	_quest_way.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	way.add_child(_quest_way)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	_quest_title = UiKit.heading("", 15, UiKit.GOLD_DEEP)
	text.add_child(_quest_title)
	_quest_text = UiKit.label("", 15)
	_quest_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_text.custom_minimum_size.x = 272
	text.add_child(_quest_text)
	_quest_more = VBoxContainer.new()
	_quest_more.add_theme_constant_override("separation", 4)
	text.add_child(_quest_more)


func _draw_needle() -> void:
	var c := _needle.size / 2.0
	_needle.draw_circle(c, 15.0, UiKit.LILAC_SOFT, true, -1.0, true)
	_needle.draw_arc(c, 15.0, 0.0, TAU, 40, UiKit.GOLD, 1.5, true)
	var f := Vector2.UP.rotated(_angle)
	var r := f.orthogonal()
	_needle.draw_colored_polygon(PackedVector2Array([c + f * 11.0, c - f * 6.0 + r * 6.5, c - f * 2.5, c - f * 6.0 - r * 6.5]), Color("e0668f"))


func _make_cross() -> void:
	var dot := Control.new()
	dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dot.draw.connect(func():
		dot.draw_circle(Vector2.ZERO, 4.0, Color(UiKit.INK, 0.55), true, -1.0, true)
		dot.draw_circle(Vector2.ZERO, 2.4, Color("fffaf0"), true, -1.0, true))
	add_child(dot)


func _make_card() -> void:
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", UiKit.panel(12.0, 14))
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_card.anchor_left = 0.62
	_card.anchor_right = 0.62
	_card.grow_vertical = Control.GROW_DIRECTION_BOTH
	_card.visible = false
	add_child(_card)
	_card_box = VBoxContainer.new()
	_card_box.add_theme_constant_override("separation", 7)
	_card.add_child(_card_box)


func _make_bag() -> void:
	_bag = PanelContainer.new()
	_bag.add_theme_stylebox_override("panel", UiKit.panel(16.0))
	_bag.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_bag.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bag.offset_left = 18
	_bag.offset_bottom = -52
	_bag.visible = false
	add_child(_bag)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	_bag.add_child(column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 7)
	column.add_child(head)
	var title := UiKit.heading("Your bag", 21)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(ShopPanel.coin(24.0))
	_coins = UiKit.heading("", 20, UiKit.GOLD_DEEP)
	head.add_child(_coins)
	Shops.changed.connect(_fill_bag)
	_bag_grid = GridContainer.new()
	_bag_grid.columns = 6
	_bag_grid.add_theme_constant_override("h_separation", 6)
	_bag_grid.add_theme_constant_override("v_separation", 6)
	column.add_child(_bag_grid)


func _make_help() -> void:
	_help = PanelContainer.new()
	_help.add_theme_stylebox_override("panel", UiKit.panel(20.0))
	_help.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_help.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_help.grow_vertical = Control.GROW_DIRECTION_BOTH
	_help.visible = false
	add_child(_help)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_help.add_child(column)
	column.add_child(UiKit.heading("Keys", 24))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", 7)
	column.add_child(grid)
	for entry: Array in HELP:
		grid.add_child(UiKit.key_row([entry], 15))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_bag"):
		_bag.visible = not _bag.visible
		_fill_bag()
	elif event.is_action_pressed("toggle_help"):
		_help.visible = not _help.visible
	elif event.is_action_pressed("debug_readout"):
		_debug.visible = not _debug.visible
	elif event.is_action_pressed("release_mouse") and (_bag.visible or _help.visible):
		_bag.visible = false
		_help.visible = false
		get_viewport().set_input_as_handled()


func _fill_bag() -> void:
	if not _bag.visible:
		return
	_coins.text = str(Shops.coins)
	for c in _bag_grid.get_children():
		c.queue_free()
	for id in Factory.ITEMS:
		var n := int(Factory.totals.get(id, 0))
		if n > 0:
			_bag_grid.add_child(UiKit.item_tile(id, str(n), 58.0))
	if _bag_grid.get_child_count() == 0 or Factory.totals.values().all(func(n): return int(n) <= 0):
		_bag_grid.add_child(UiKit.label("Empty, for now", 15, UiKit.INK_SOFT))


func _on_bag(_totals: Dictionary) -> void:
	for id in Factory.totals:
		var more := int(Factory.totals[id]) - int(_bag_before.get(id, 0))
		if more > 0 and Factory.ITEMS.has(id):
			_toast(id, more)
	_bag_before = Factory.totals.duplicate()
	_fill_bag()


func _toast(id: String, count: int) -> void:
	if _toast_of.has(id):
		var t: Dictionary = _toast_of[id]
		t.count += count
		t.left = TOAST_TIME
		t.label.text = "+%d  %s" % [t.count, Factory.ITEMS[id].name]
		return
	if _toast_of.size() >= 6:
		return
	var p := PanelContainer.new()
	var s := UiKit.panel(4.0, 14)
	s.content_margin_right = 14
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_horizontal = Control.SIZE_SHRINK_END
	var row := HBoxContainer.new()
	p.add_child(row)
	row.add_child(UiKit.picture(UiKit.item_icon(id), 34))
	var l := UiKit.label("+%d  %s" % [count, Factory.ITEMS[id].name], 15)
	row.add_child(l)
	_toasts.add_child(p)
	p.modulate.a = 0.0
	create_tween().tween_property(p, "modulate:a", 1.0, 0.18)
	_toast_of[id] = {"node": p, "label": l, "count": count, "left": TOAST_TIME}


func _process(delta: float) -> void:
	var h := Town.hour()
	var time := "%02d:%02d" % [int(h), int(fmod(h * 60.0, 60.0))]
	if _clock.text != time:
		_clock.text = time
		_sky.queue_redraw()
	_day.text = "Day %d%s" % [Town.day(), "  ·  %s" % Festival.about().name if Festival.today() else ("  ·  %s" % Weather.title() if Weather.title() != "" else ("" if Factory.creative else "  ·  Survival"))]
	_show_quest()
	_show_prompt()
	_show_card()
	_say.visible = build.message != ""
	_say_label.text = build.message
	for id in _toast_of.keys():
		var t: Dictionary = _toast_of[id]
		t.left -= delta
		if t.left < 0.4:
			t.node.modulate.a = maxf(t.left / 0.4, 0.0)
		if t.left <= 0.0:
			t.node.queue_free()
			_toast_of.erase(id)
	if _debug.visible:
		_debug.text = debug_text.call()


func _show_quest() -> void:
	var step := Chapter.current()
	var to := Chapter.target()
	var more := []
	if guide.on():
		_quest_title.text = guide.title()
		_quest_text.text = guide.words()
		to = guide.target()
		more = guide.keys() + [["Backspace", "Put these tips away"]]
	elif step.is_empty():
		_quest_title.text = "Today"
		_quest_text.text = Quests.next_objective().trim_prefix("Objective: ")
		for id in Quests.QUESTS:
			if Quests.QUESTS[id].type == "main" and Quests.is_active(id):
				to = Town.place(Town.scheduled(Quests.QUESTS[id].giver)[0])[0]
	else:
		_quest_title.text = Chapter.title()
		_quest_text.text = Chapter.goal()
	if not guide.on():
		var need: Dictionary = step.get("need", {})
		for id in Quests.QUESTS:
			if need.is_empty() and Quests.QUESTS[id].type != "side" and Quests.is_active(id):
				need = Quests.QUESTS[id].need
		for item: String in Factory.bag_missing(need):
			more = [["", how_to_get(item)]]
			break
	var has_way := to != Vector3.INF and (guide.on() or not step.is_empty() or _quest_title.text == "Today")
	_needle.get_parent().visible = has_way
	if has_way:
		var d := to - player.global_position
		var f: Vector3 = player.map_forward()
		var angle := Vector2(f.x, f.z).angle_to(Vector2(d.x, d.z))
		if absf(angle - _angle) > 0.005:
			_angle = angle
			_needle.queue_redraw()
		_quest_way.text = "%d m" % int(Vector2(d.x, d.z).length())
	var words := _quest_title.text + _quest_text.text + str(has_way) + str(more)
	if words != _quest_words:
		_quest_words = words
		for c in _quest_more.get_children():
			_quest_more.remove_child(c)
			c.queue_free()
		if not more.is_empty():
			var gap := Control.new()
			gap.custom_minimum_size.y = 3
			_quest_more.add_child(gap)
		for part: Array in more:
			if part[0] != "":
				var row := UiKit.key_row([part], 13 if part[0] == "Backspace" else 14)
				row.modulate.a = 0.6 if part[0] == "Backspace" else 1.0
				_quest_more.add_child(row)
			else:
				var how := UiKit.label(part[1], 13, UiKit.INK_SOFT)
				how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				how.custom_minimum_size.x = 272
				_quest_more.add_child(how)
		_quest.reset_size()


## Where something comes from, in a few words.
static func how_to_get(item: String) -> String:
	var name: String = Factory.ITEMS[item].name
	for id: String in Factory.RECIPES:
		var recipe: Dictionary = Factory.RECIPES[id]
		if recipe["out"].has(item):
			return "%s: %s, in a %s" % [name, FactoryView.inputs_text(recipe["in"]), Factory.MACHINES[recipe.machine].name]
	for id: String in Factory.RECIPES:
		if Factory.RECIPES[id].get("byproduct", {}).has(item):
			return "%s: left over from %s, in a %s" % [name, Factory.ITEMS[Factory.RECIPES[id]["out"].keys()[0]].name, Factory.MACHINES[Factory.RECIPES[id].machine].name]
	var biome: String = Factory.ITEMS[item].get("biome", "")
	if biome != "":
		return "%s grows in %s" % [name, Biomes.LIST[biome].name]
	return "%s is found on the sky islands" % name if item == "star_ore" else "%s grows round the workshop meadow" % name


func _show_prompt() -> void:
	var text: String = build.hint
	if text.begins_with("LMB  Cast") or build.menu_open:
		text = ""
	if text == _prompt_text:
		return
	_prompt_text = text
	_prompt.visible = text != ""
	for c in _prompt.get_children():
		c.queue_free()
	if text != "":
		_prompt.add_child(UiKit.key_row(UiKit.parse_keys(text), 16))
	_prompt.reset_size()


## Name, picture, recipe and state of the machine under the crosshair.
func _show_card() -> void:
	var cell: Vector2i = build.aimed_cell
	var on: bool = not build.menu_open and build.aimed_object.begins_with("cell|") and Factory.machines.has(cell)
	_card.visible = on
	if not on:
		_card_key = ""
		return
	var m: Dictionary = Factory.machines[cell]
	var key := "%s|%s|%s" % [cell, m.type, m.recipe]
	if key != _card_key:
		_card_key = key
		for c in _card_box.get_children():
			_card_box.remove_child(c)
			c.queue_free()
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 10)
		_card_box.add_child(head)
		head.add_child(UiKit.picture(UiKit.tool_icon(m.type), 46))
		head.add_child(UiKit.heading(Factory.MACHINES[m.type].name, 18))
		var recipe: String = m.recipe if m.recipe != "" else m.selected_recipe
		if Factory.RECIPES.has(recipe):
			_card_box.add_child(UiKit.recipe_row(Factory.RECIPES[recipe], 38.0))
		_card_status = UiKit.label("", 14)
		_card_box.add_child(_card_status)
		var how := FactoryView.recipe_line(cell).split("·")[0].strip_edges()
		if how != "" and not how.begins_with("E:"):
			var note := UiKit.label(how, 13, UiKit.INK_SOFT)
			_card_box.add_child(note)
	_card_status.text = FactoryView.status_line(cell)
	var size := _card_status.text.length()
	if size != _card_size or key != _card_drawn:
		_card_size = size
		_card_drawn = key
		_card.reset_size()
