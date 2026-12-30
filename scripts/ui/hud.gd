class_name Hud
extends CanvasLayer
## What stays on screen while playing, kept to the edges: the day clock, one line of story with
## the way to go, a prompt for whatever is aimed at, a card for the machine in view, little toasts
## for what lands in the bag. I opens the bag, H the list of keys, F3 the numbers for developers.

const HELP := [
	["W A S D", "Walk"], ["Shift", "Run"], ["Ctrl", "Tiptoe, or dive"], ["Space", "Jump"], ["F", "Broom  (Space / Ctrl up, down)"],
	["Tab", "Build catalog"], ["1–9", "Hotbar"], ["R", "Rotate"], ["Q", "Put the tool away"],
	["LMB", "Place, or cast"], ["RMB", "Take down"], ["E", "Use, talk, gather"], ["P", "Paint brush  (T colours)"], ["X", "Copy a piece of the factory"], ["Z  Y", "Undo, redo"],
	["I", "Bag"], ["J", "Journal and requests"], ["N", "World map"], ["M", "Minimap"], ["L", "A hint, at a puzzle of the story"],
	["V", "First or third person"], ["C", "Wardrobe"], ["K", "Take a photograph"], ["G", "Curtsy, twirl, wave"], ["Alt", "Hold: the wheel of small spells"], ["U", "Hold: look for something that grows"], ["F5  F9", "Save, load"], ["F8", "Creative or Survival"],
	["F10", "Picture quality"], ["Esc", "Menu, settings"],
]
const TOAST_TIME := 2.6
const GOAL_STAYS := 4.2
const GOAL_GOES := 0.6

var player: CharacterBody3D
var build: Node
var guide: Guide
var _known := {}           # a star in the list of keys -> what she has to know for it
var debug_text: Callable   # the developers' readout (F3)

var _clock: Label
var _day: Label
var _sky: Control
var _quest: PanelContainer
var _quest_title: Label
var _quest_text: Label
var _quest_way: Label
var _quest_words := ""
var _store: Label                # what the Town Storehouse is waiting for
var _quest_more: VBoxContainer   # keys for a first step, or how to make what is missing
var _needle: Control
var _pointer: Control            # shows the way on the screen itself
var _way := Vector3.INF          # where to
var _way_name := ""
var _bag_mouse := false          # the mouse was let go for the bag
var _by_puzzle := false          # near enough to a puzzle of the story to ask for a hint
var _touch_of := ""              # what a hint points at, and its node
var _touch: Node3D
var _bag_owes := false
var _prompt: PanelContainer
var _prompt_text := ""
const CARD_WIDE := 330.0       # a line in the machine card goes no further than this
var _card: PanelContainer
var _card_box: VBoxContainer
var _card_key := ""
var _card_status: Label
var _card_size := -1
var _card_drawn := ""
var _say: PanelContainer
var _say_near := false       # beside what she touched, not up out of the way
var _goal: PanelContainer    # something new to do: first where she is looking, then in its corner
var _goal_label: Label
var _goal_key := ""
var _goal_left := 0.0
var _side: VBoxContainer         # beside the crosshair: the card, and under it the choices when there are many
var _choices: PanelContainer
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
	_goal = _pill(Control.PRESET_CENTER_TOP, Vector2(0, 150))
	_goal_label = UiKit.label("", 21)
	_goal.add_child(_goal_label)
	_goal.pivot_offset = Vector2.ZERO
	_goal.visible = false
	_make_card()
	_toasts = VBoxContainer.new()
	_toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_toasts.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_toasts.grow_vertical = Control.GROW_DIRECTION_BOTH
	_toasts.offset_right = -18
	_toasts.add_theme_constant_override("separation", 6)
	add_child(_toasts)
	_pointer = Control.new()
	_pointer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.draw.connect(_draw_pointer)
	add_child(_pointer)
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
	_quest_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_title.custom_minimum_size.x = 272
	text.add_child(_quest_title)
	_quest_text = UiKit.label("", 15)
	_quest_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_text.custom_minimum_size.x = 272
	text.add_child(_quest_text)
	_quest_more = VBoxContainer.new()
	_quest_more.add_theme_constant_override("separation", 4)
	text.add_child(_quest_more)
	_store = UiKit.label("", 13, UiKit.INK_SOFT)
	_store.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_store.custom_minimum_size.x = 272
	text.add_child(_store)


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
	_card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_card.visible = false
	_side = VBoxContainer.new()
	_side.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_side.anchor_left = 0.60
	_side.anchor_right = 0.60
	_side.grow_vertical = Control.GROW_DIRECTION_BOTH
	_side.add_theme_constant_override("separation", 8)
	_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_side)
	_side.add_child(_card)
	_choices = PanelContainer.new()
	_choices.add_theme_stylebox_override("panel", UiKit.panel(12.0, 14))
	_choices.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choices.visible = false
	_side.add_child(_choices)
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
		var row := UiKit.key_row([entry], 15)
		grid.add_child(row)
		if Knacks.KEYS.has(entry[0]):
			var star := Control.new()
			star.custom_minimum_size = Vector2(16, 16)
			star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			star.draw.connect(func(): UiKit.star(star, Vector2(8, 8), 7.0, UiKit.GOLD))
			row.add_child(star)
			_known[star] = Knacks.KEYS[entry[0]]
	column.add_child(UiKit.label("A star: you know that one", 13))


func _unhandled_input(event: InputEvent) -> void:
	var busy: bool = player.controls_locked or build.menu_open
	if event.is_action_pressed("toggle_bag") and not busy:
		_show_bag(not _bag.visible)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_help") and not busy:
		_help.visible = not _help.visible
		for star: Control in _known:
			star.visible = Knacks.knows(_known[star])
	elif event.is_action_pressed("nudge") and not busy and _by_puzzle:
		Nudges.ask()
	elif event.is_action_pressed("debug_readout"):
		_debug.visible = not _debug.visible
	elif event.is_action_pressed("release_mouse") and (_bag.visible or _help.visible):
		_show_bag(false)
		_help.visible = false
		get_viewport().set_input_as_handled()


## The bag, with the mouse free to point at what is in it.
func _show_bag(on: bool) -> void:
	_bag.visible = on
	if on and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_bag_mouse = true
	elif not on and _bag_mouse:
		_bag_mouse = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_fill_bag()


## An arrow over the one she is to go to, or at the edge of the screen on the side they are.
func _draw_pointer() -> void:
	var cam := get_viewport().get_camera_3d()
	if _way == Vector3.INF or cam == null or player.controls_locked or _way.distance_to(player.global_position) < (4.0 if _touch == null else 0.0):
		return
	var room := _pointer.size
	var at := cam.unproject_position(_way)
	var behind := cam.is_position_behind(_way)
	var middle := room / 2.0
	var inside := Rect2(Vector2(80, 130), room - Vector2(160, 290))
	var turn := PI / 2.0
	if behind or not inside.has_point(at):
		var d := (at - middle) * (-1.0 if behind else 1.0)
		if d.length() < 1.0:
			d = Vector2.DOWN
		var k := minf((inside.size.x / 2.0) / maxf(absf(d.x), 0.01), (inside.size.y / 2.0) / maxf(absf(d.y), 0.01))
		at = inside.get_center() + d * k
		at = at.clamp(inside.position, inside.end)
		turn = d.angle()
	else:
		at.y += sin(Time.get_ticks_msec() * 0.004) * 4.0
	var f := Vector2.from_angle(turn)
	var r := Vector2(-f.y, f.x)
	var shape := PackedVector2Array([at + f * 20.0, at - f * 12.0 + r * 17.0, at - f * 4.0, at - f * 12.0 - r * 17.0])
	_pointer.draw_colored_polygon(shape, Color("ff8fb3"))
	shape.append(shape[0])
	_pointer.draw_polyline(shape, Color("fff6e8"), 2.5, true)
	var words := "%s%d m" % [_way_name + "  ·  " if _way_name != "" else "", int(_way.distance_to(player.global_position))]
	var font := UiKit.heading_font()
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var spot := Vector2(clampf(at.x - wide / 2.0, 8.0, room.x - wide - 8.0), at.y - 26.0)
	_pointer.draw_string_outline(font, spot, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 7, Color("fff6e8"))
	_pointer.draw_string(font, spot, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("6b4a3e"))


var _near_of := ""             # what it last looked for, and from where
var _near_from := Vector3.INF
var _near := Vector3.INF


## The nearest wild patch of something, or INF for what is made or grows nowhere.
func _nearest(item: String) -> Vector3:
	var at := player.global_position
	if item != _near_of or at.distance_to(_near_from) > 6.0:
		_near_of = item
		_near_from = at
		_near = Vector3.INF
		for cell: Vector2i in Factory.source_nodes:
			if Factory.source_nodes[cell] == item:
				var p := Factory.cell_to_world(cell)
				p.y = SkyIslands.ground(p.x, p.z)
				if Vector2(p.x - at.x, p.z - at.z).length() < Vector2(_near.x - at.x, _near.z - at.z).length():
					_near = p
	return _near


## A request she has taken on, for as long as something is wanting: what for, and how to come by it.
func _request(id: String) -> Array:
	var q: Dictionary = Quests.quest(id)
	if Quests.can_deliver(id):
		return []
	var out := [["", "%s  %s" % [Wonders.about(id) if q.has("clues") or q.has("parts") else q.title + ":", Quests.progress_text(id)]]]
	for item: String in Factory.bag_missing(Quests.need_of(id)):
		out.append(["", UiKit.how_to_get(item)])
		break
	return out


## The thing in the world that a hint is about.
func _story_thing(tag: String) -> Node3D:
	if tag != _touch_of or (tag != "" and not is_instance_valid(_touch)):
		_touch_of = tag
		_touch = null
		if tag != "":
			for body: Node3D in get_tree().root.find_children("*", "StaticBody3D", true, false):
				if body.get_meta("story", "") == tag:
					_touch = body
					break
	return _touch


## Where the pointer goes: to the person themselves, if it is somebody.
func _find_way(to: Vector3, who: String) -> void:
	_way = to
	_way_name = ""
	if who == "":
		return
	_way_name = Town.NPCS[who].name.get_slice(" ", 0)
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if npc.id == who:
			_way = npc.global_position + Vector3(0, 2.6, 0)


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
	_day.text = "Day %d%s" % [Town.day(), "  ·  %s" % Festival.about().name if Festival.today() else "  ·  Counting Day" if CountDay.today() else ("  ·  %s" % Weather.title() if Weather.title() != "" else ("  ·  %s" % Season.about().name))]
	_show_quest()
	_show_card()
	_show_prompt()
	if player.controls_locked or build.menu_open:   # something else has been opened over them
		_help.visible = false
		if _bag.visible:   # whatever it is wants the mouse now; the bag lets go of it when that is shut
			_bag_owes = _bag_mouse
			_bag_mouse = false
			_show_bag(false)
	elif _bag_owes:
		_bag_owes = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_side.visible = not _help.visible
	_prompt.modulate.a = 0.0 if _help.visible else 1.0
	_say.visible = build.message != ""
	if _say_label.text != build.message or _say_near != build.answered:
		_say_label.text = build.message
		_say_near = build.answered
		_place_say()
	_announce(delta)
	var aside := 335.0 if build.menu_open and _catalog().visible else 0.0   # clear of the catalog
	_say.offset_left = aside
	_say.offset_right = aside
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


## An answer belongs where the question was asked: eyes are on the middle of the screen, and what comes up at
## the edge of it isn't read. News that nobody asked for keeps to the top.
func _place_say() -> void:
	_say_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if _say_near else TextServer.AUTOWRAP_OFF
	_say_label.custom_minimum_size.x = minf(460.0, _say_label.get_theme_font("font").get_string_size(_say_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 4.0) if _say_near else 0.0
	_say_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seat(_say, Control.PRESET_CENTER if _say_near else Control.PRESET_CENTER_TOP, 118.0 if _say_near else 26.0)
	if _say_near:
		_say.modulate.a = 0.0
		create_tween().tween_property(_say, "modulate:a", 1.0, 0.16)
	else:
		_say.modulate.a = 1.0


func _seat(p: Control, preset: Control.LayoutPreset, down: float) -> void:
	p.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_END
	p.offset_top = down
	p.offset_bottom = down


## A new thing to do is shown large, near the middle, and then goes to its place in the corner, so that she
## knows where to find it again.
func _announce(delta: float) -> void:
	var step := Chapter.current()
	var key: String = "%s|%d|%s" % [step.get("done", ""), Waterway.stage(), Quests.clue(Quests.followed) if _tale() else ""] if not step.is_empty() and not guide.on() and StoryState.has_flag("pim_delivery_done") else ""
	if _goal_left > 0.0:
		var was := _goal_left
		_goal_left -= delta
		if player.controls_locked or build.menu_open:
			_goal_left = 0.0
		if was > GOAL_GOES and _goal_left <= GOAL_GOES:
			var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(_goal, "global_position", _quest.global_position, GOAL_GOES)
			tw.tween_property(_goal, "scale", Vector2.ONE * 0.6, GOAL_GOES)
			tw.tween_property(_goal, "modulate:a", 0.0, GOAL_GOES).set_ease(Tween.EASE_IN)
			_quest.modulate = Color(1.18, 1.14, 1.0)
			create_tween().tween_property(_quest, "modulate", Color.WHITE, 1.6).set_delay(GOAL_GOES)
		_goal.visible = _goal_left > 0.0
		return
	if key == _goal_key or player.controls_locked or build.menu_open or (_say.visible and _say_near):   # one thing at a time
		return
	var first := _goal_key == ""
	_goal_key = key
	if first or key == "":
		return
	_goal_left = GOAL_STAYS
	_goal_label.text = _quest_text.text
	_goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_goal_label.custom_minimum_size.x = 520
	_goal.scale = Vector2.ONE
	_seat(_goal, Control.PRESET_CENTER_TOP, 150.0)
	_goal.modulate.a = 0.0
	_goal.visible = true
	create_tween().tween_property(_goal, "modulate:a", 1.0, 0.3)


## Whether it's one of the small stories that she's following up.
func _tale() -> bool:
	var on: String = Quests.followed
	return (on == Supper.ID or Errands.TALES.has(on)) and Quests.is_active(on) and not Quests.can_deliver(on)


func _show_quest() -> void:
	var step := Chapter.current()
	var to := Chapter.target()
	var more := []
	var guide: Node = build.cloud if build.cloud.on() else self.guide
	if guide.on():
		_quest_title.text = guide.title()
		_quest_text.text = guide.words()
		to = guide.target()
		more = guide.keys() + [["Backspace", "Put these tips away" if guide == self.guide else "Go straight to Moonwell"]]
	elif Hollow.within(player.global_position):
		_quest_title.text = "The Warm Dark"
		_quest_text.text = Quests.clue("garrick_below") if not StoryState.has_flag("hollow_done") else "It's asleep, and so might you be. Garrick would like to hear about it"
		to = Vector3.INF
	elif FarPlace.at(player.global_position):
		var far := FarPlace.at(player.global_position)
		_quest_title.text = far.title
		_quest_text.text = far.clue() if far.made else ""
		to = far.target() + far.middle if far.made and far.target() != Vector3.INF else Vector3.INF
	elif Mirrormere.within(player.global_position):
		_quest_title.text = "The Mirrormere"
		_quest_text.text = build.mere.story.clue() if build.mere.story else ""
		to = build.mere.story.target() if build.mere.story else Vector3.INF
	elif step.is_empty():
		var on: String = Quests.followed if Quests.is_active(Quests.followed) else ""
		var home := StoryState.has_flag("chapter_8")
		_quest_title.text = Quests.QUESTS[on].title if on != "" and home else ("Another story" if home else "Today")
		_quest_text.text = Quests.next_objective().trim_prefix("Objective: ") if on == "" or not home else Quests.progress_text(on)
		if on == "" and home and not Onward.next().is_empty():
			to = Town.place(Town.scheduled(Onward.next().who)[0])[0]
		for id in Quests.QUESTS:
			if Quests.QUESTS[id].type == "main" and Quests.is_active(id):
				to = Town.place(Town.scheduled(Quests.QUESTS[id].giver)[0])[0]
	else:
		_quest_title.text = Wonders.question()
		_quest_text.text = Chapter.goal()
	var soup: bool = _tale() and not guide.on() and not Hollow.within(player.global_position) and not Mirrormere.within(player.global_position) and FarPlace.at(player.global_position) == null
	if soup:
		_quest_title.text = Wonders.about(Quests.followed)
		_quest_text.text = Quests.clue(Quests.followed)
		to = Supper.target(player.global_position) if Quests.followed == Supper.ID else Errands.target(Quests.followed, player.global_position)
	var under := Hollow.within(player.global_position) or Mirrormere.within(player.global_position) or FarPlace.at(player.global_position) != null
	var wild := Vector3.INF      # where the first thing she is short of grows
	var wild_name := ""
	if not guide.on() and not under and (not soup or not Quests.need_of(Quests.followed).is_empty()):
		var need: Dictionary = step.get("need", {}) if not soup else Quests.need_of(Quests.followed)
		for id in Quests.QUESTS:
			if need.is_empty() and Quests.QUESTS[id].type != "side" and Quests.is_active(id):
				need = Quests.QUESTS[id].need
		for item: String in Factory.bag_missing(need):
			more = [["", UiKit.how_to_get(item) + ("\nOr buy it: " + UiKit.sold_at(item) if UiKit.sold_at(item) != "" else "")]]
			for raw: String in Quests.raw_of(item):      # what's made has to be fetched in pieces
				if wild == Vector3.INF and (raw == item or int(Factory.totals.get(raw, 0)) < 2):
					wild = _nearest(raw)
					wild_name = Factory.ITEMS[raw].name
			break
	_by_puzzle = not guide.on() and not under and not soup and Nudges.puzzle() != "" and to.distance_to(player.global_position) < 45.0
	if _by_puzzle:
		wild = Vector3.INF
		more = []
		if Nudges.words() != "":
			more = [["", Nudges.words()]]
		if Nudges.more():
			more.append(["L", "Ask for a hint" if Nudges.asked == 0 else "And a little more"])
		var touch := _story_thing(Nudges.pointed())
		if touch:
			to = touch.global_position
	elif more.is_empty() and Quests.followed != "" and Quests.is_active(Quests.followed) and Quests.clue(Quests.followed) != _quest_text.text and not guide.on() and not under:
		more = _request(Quests.followed)
	var asked_for := Quests.looking_for
	if asked_for != "" and not under and not guide.on():
		var there := _nearest(asked_for)
		if there == Vector3.INF or Vector2(there.x - player.global_position.x, there.z - player.global_position.z).length() < 7.0:
			Quests.looking_for = ""
		else:
			wild = there
			wild_name = Factory.ITEMS[asked_for].name
			_quest_title.text = "Looking for %s" % wild_name
			_quest_text.text = UiKit.how_to_get(asked_for)
			more = []
	var who: String = step.get("npc", "") if not step.has("festival") else ""
	for id in Quests.QUESTS:
		if step.is_empty() and Quests.QUESTS[id].type == "main" and Quests.is_active(id):
			who = Quests.QUESTS[id].giver
	var other: Dictionary = Onward.next() if (step.is_empty() and StoryState.has_flag("chapter_8")) or Onward.picked != "" or (step.has("festival") and not Festival.lanterns_lit()) else {}
	if step.is_empty() and who == "" and to != Vector3.INF and not other.is_empty():
		who = other.who
	elif not step.is_empty() and not other.is_empty() and not under and not soup and not guide.on() and not _by_puzzle and Quests.followed == "":
		if Onward.picked != "":
			who = other.who
			to = Town.place(Town.scheduled(who)[0])[0]
			_quest_title.text = "Another story"
			_quest_text.text = "%s: %s" % [other.say, Town.whereabouts(who)]
			more = []
		elif more.is_empty():
			more = [["", "Until then: %s, %s" % [other.say, Town.whereabouts(other.who)]]]
	var asked: String = Quests.followed
	if guide.on() or under or soup:
		who = ""
	elif asked != "" and Quests.is_active(asked) and Quests.can_deliver(asked):
		who = Quests.QUESTS[asked].giver
		to = Town.place(Town.scheduled(who)[0])[0]
		_quest_title.text = Quests.QUESTS[asked].title
		_quest_text.text = ("Go and see %s, %s" if Quests.QUESTS[asked].need.is_empty() else "Take it to %s, %s") % [Town.NPCS[who].name.get_slice(" ", 0), Town.whereabouts(who)]
		more = []
	for id: String in StoryLines.MEETINGS if not under else []:
		if who == "" and to == Vector3.INF and Stories.due(id):
			who = id
			to = Town.place(Town.scheduled(id)[0])[0]
	if wild != Vector3.INF and not (_quest_text.text.begins_with("Take it to") or _quest_text.text.begins_with("Go and see")):
		to = wild
		who = ""
	_find_way(to if to == Vector3.INF else to + Vector3(0, 2.2 if _touch == null else 1.4, 0), who)
	if to == wild and wild != Vector3.INF:
		_way_name = wild_name
	_pointer.queue_redraw()
	var has_way: bool = to != Vector3.INF and (guide.on() or soup or not step.is_empty() or _quest_title.text in ["Another story", "Today"] or who != "")
	_needle.get_parent().visible = has_way
	if has_way:
		var d := to - player.global_position
		var f: Vector3 = player.map_forward()
		var angle := Vector2(f.x, f.z).angle_to(Vector2(d.x, d.z))
		if absf(angle - _angle) > 0.005:
			_angle = angle
			_needle.queue_redraw()
		_quest_way.text = "%d m" % int(Vector2(d.x, d.z).length())
	_store.text = Milestones.words() if not guide.on() and not under else ""
	_store.visible = _store.text != ""
	var words := _quest_title.text + _quest_text.text + str(has_way) + str(more) + _store.text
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


func _show_prompt() -> void:
	var text: String = build.hint
	if player.flying and not player.controls_locked and not StoryState.has_flag("knows_down"):
		text = "Space  Up   ·   Ctrl  Down, and touch the ground to land   ·   F  Hop off"
	if text.begins_with("LMB  Cast") or build.menu_open:
		text = ""
	var parts := UiKit.parse_keys(text)
	var keyed := parts.filter(func(p: Array) -> bool: return p[0] != "")
	var many: bool = keyed.size() > 2 or (_card.visible and not keyed.is_empty())
	if text + str(many) == _prompt_text:
		return
	_prompt_text = text + str(many)
	_prompt.visible = text != "" and not many
	_choices.visible = many
	for box: PanelContainer in [_prompt, _choices]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	if many:
		_choices.add_child(_choice_list(parts))
	elif text != "":
		_prompt.add_child(UiKit.key_row(parts, 16))
	_prompt.reset_size()
	_side.reset_size()


## One choice to a line, what E does first.
func _choice_list(parts: Array) -> Control:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	var first := parts.filter(func(p: Array) -> bool: return p[0] == "E")
	for part: Array in first + parts.filter(func(p: Array) -> bool: return p[0] != "E"):
		var cap: Control = UiKit.key_cap(part[0], 15) if part[0] != "" else Control.new()
		cap.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		grid.add_child(cap)
		grid.add_child(UiKit.label(part[1], 16 if part[0] != "" else 14, UiKit.INK if part[0] != "" else UiKit.INK_SOFT))
	return grid


func _catalog() -> Control:
	return get_parent().get_node("BuildMenu")._menu


## Name, picture, recipe and state of the machine under the crosshair.
func _show_card() -> void:
	var cell: Vector2i = build.aimed_cell
	var on: bool = not build.menu_open and build.aimed_object.begins_with("cell|") and Factory.machines.has(cell)
	_card.visible = on
	if not on:
		_card_key = ""
		return
	var m: Dictionary = Factory.machines[cell]
	var key := "%s|%s|%s|%s" % [cell, m.type, m.recipe, m.get("title", "")]
	if key != _card_key:
		_card_key = key
		for c in _card_box.get_children():
			_card_box.remove_child(c)
			c.queue_free()
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 10)
		_card_box.add_child(head)
		head.add_child(UiKit.picture(UiKit.tool_icon(m.type), 46))
		head.add_child(UiKit.heading(Factory.title_of(cell), 18))
		var recipe: String = m.recipe if m.recipe != "" else m.selected_recipe
		if Factory.RECIPES.has(recipe):
			_card_box.add_child(UiKit.recipe_row(Factory.RECIPES[recipe], 38.0))
		_card_status = UiKit.label("", 15)
		_card_box.add_child(_card_status)
		var how := FactoryView.recipe_line(cell).split("·")[0].strip_edges()
		if how != "" and not how.begins_with("E:"):
			var note := UiKit.label(how, 13, UiKit.INK_SOFT)
			_card_box.add_child(note)
	var says := FactoryView.status_line(cell)
	if says != _card_status.text:
		_card_status.text = says
		var long := UiKit.body_font().get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > CARD_WIDE
		_card_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if long else TextServer.AUTOWRAP_OFF
		_card_status.custom_minimum_size.x = CARD_WIDE if long else 0.0
	var size := _card_status.text.length()
	if size != _card_size or key != _card_drawn:
		_card_size = size
		_card_drawn = key
		_card.reset_size()
		_side.reset_size()
