class_name WardrobePanel
extends CanvasLayer
## The wardrobe (C, or E on a wardrobe): the witch stands on the left as she is, in the live world,
## and everything she could wear is on a card at the right. Drag to turn her, scroll to come closer.
## What is put on stays on; "Never mind" puts back what she came in with.

const ICONS := "wear_%s_%s"
const NEAR := 1.7
const FAR := 4.6

var player: CharacterBody3D
var _root: Control
var _slot := "hair"
var _tabs: Dictionary = {}
var _items: GridContainer
var _dyes: VBoxContainer
var _title: Label
var _look_row: HBoxContainer
var _camera: Camera3D
var _before: Dictionary = {}
var _turn := 0.0
var _far := 3.6
var _drag := false
var _hidden: Array[CanvasLayer] = []
var _mouse := Input.MOUSE_MODE_CAPTURED
var _first_person := false


func _ready() -> void:
	layer = 6
	visible = false
	_camera = Camera3D.new()
	_camera.fov = 34.0
	_camera.far = 3000.0
	add_child(_camera)
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.gui_input.connect(_on_drag)
	add_child(_root)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.panel(20.0, 20))
	card.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	card.offset_left = -690
	card.offset_right = -24
	card.offset_top = 24
	card.offset_bottom = -24
	_root.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	card.add_child(column)
	var head := HBoxContainer.new()
	column.add_child(head)
	_title = UiKit.heading("Wardrobe", 28)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	for entry: Array in [["Never mind", _undo], ["Done", close]]:
		var b := Button.new()
		b.text = entry[0]
		b.custom_minimum_size.x = 112
		b.pressed.connect(entry[1])
		head.add_child(b)
	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 6)
	tabs.add_theme_constant_override("v_separation", 6)
	column.add_child(tabs)
	for slot: String in ["looks"] + Wardrobe.SLOTS.keys():
		var b := Button.new()
		b.text = "Looks" if slot == "looks" else Wardrobe.SLOTS[slot][0]
		b.add_theme_font_size_override("font_size", 15)
		b.custom_minimum_size = Vector2(98, 38)
		b.pressed.connect(_open_slot.bind(slot))
		tabs.add_child(b)
		_tabs[slot] = b
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_items = GridContainer.new()
	_items.columns = 4
	_items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_items.add_theme_constant_override("h_separation", 10)
	_items.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_items)
	_dyes = VBoxContainer.new()
	_dyes.add_theme_constant_override("separation", 6)
	column.add_child(_dyes)
	var tip := UiKit.key_row([["Drag", "Turn her"], ["Scroll", "Closer"], ["C", "Done"]], 14)
	tip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	tip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tip.offset_left = 26
	tip.offset_bottom = -20
	for c in tip.get_children():
		if c is Label:
			c.add_theme_color_override("font_outline_color", UiKit.CREAM)
			c.add_theme_constant_override("outline_size", 8)
	_root.add_child(tip)
	set_process(false)


func open() -> void:
	if visible:
		return
	_before = player.wardrobe.look.duplicate(true)
	_first_person = player.first_person
	if _first_person:
		player.set_first_person(false)
	_turn = 0.35
	_far = 3.6
	player.controls_locked = true
	player.velocity = Vector3.ZERO
	_hidden = TalkCamera.hide_layers(get_parent(), self)
	_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	set_process(true)
	_process(0.0)
	_camera.make_current()
	_open_slot("looks")


func close() -> void:
	if not visible:
		return
	visible = false
	set_process(false)
	player.controls_locked = false
	player.camera.make_current()
	TalkCamera.show_layers(_hidden)
	Input.mouse_mode = _mouse
	if _first_person:
		player.set_first_person(true)


func _undo() -> void:
	player.wear(_before)
	close()


func _unhandled_input(event: InputEvent) -> void:
	if visible:
		if event.is_action_pressed("wardrobe") or event.is_action_pressed("release_mouse"):
			close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("wardrobe") and not player.controls_locked:
		open()
		get_viewport().set_input_as_handled()


func _on_drag(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_drag = event.pressed
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_far = clampf(_far + (0.25 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -0.25), NEAR, FAR)
	elif event is InputEventMouseMotion and _drag:
		_turn -= event.relative.x * 0.010


## Stands in front of her, a little to one side so the card doesn't cover her.
func _process(_delta: float) -> void:
	var ahead: Vector3 = -player._model.global_basis.z
	ahead.y = 0.0
	ahead = ahead.normalized().rotated(Vector3.UP, _turn)
	var close_up := clampf((3.6 - _far) / (3.6 - NEAR), 0.0, 1.0)
	var tall: float = lerpf(0.92, 1.34 if _slot in ["looks", "hair", "hat", "neck", "top", "extra"] else (0.35 if _slot == "feet" else 0.95), close_up)
	var at := player.global_position + Vector3(0, tall + (0.25 if player.flying else 0.0), 0)
	var wide := get_viewport().get_visible_rect().size
	var aside := ahead.cross(Vector3.UP).normalized() * _far * tan(deg_to_rad(_camera.fov / 2.0)) * (690.0 / wide.y)
	_camera.look_at_from_position(at + ahead * _far + Vector3(0, 0.12, 0) - aside, at - aside)


func _open_slot(slot: String) -> void:
	_slot = slot
	for id: String in _tabs:
		for state in ["normal", "hover", "pressed"]:
			_tabs[id].add_theme_stylebox_override(state, UiKit.box(UiKit.HONEY if id == slot else UiKit.TILE, UiKit.GOLD if id == slot else Color("e3cfa6"), 12, 2, 6.0))
	_fill()


func _fill() -> void:
	for c in _items.get_children():
		_items.remove_child(c)
		c.queue_free()
	for c in _dyes.get_children():
		_dyes.remove_child(c)
		c.queue_free()
	var look: Dictionary = player.wardrobe.look
	_title.text = Wardrobe.name_of(look)
	if _slot == "looks":
		for i in Wardrobe.LOOKS.size():
			_items.add_child(_tile("look_%d" % i, Wardrobe.LOOKS[i][0], look == Wardrobe.ready_made(i), func(): _put(Wardrobe.ready_made(i)), "look:%d" % i))
		_dyes.add_child(UiKit.label("Put a look on, then change any part of it.", 15, UiKit.INK_SOFT))
		return
	var now: Array = look[_slot]
	for item: String in Wardrobe.SLOTS[_slot][1]:
		_items.add_child(_tile(ICONS % [_slot, item], Wardrobe.SLOTS[_slot][1][item][0], now[0] == item, func():
			var next := look.duplicate(true)
			next[_slot] = [item, now[1], now[2]]
			_put(next), "wear:%s:%s" % [_slot, item]))
	var count := Wardrobe.colours(_slot, now[0])
	var names := ["Colour", "Second colour"] if _slot != "hair" else ["Colour", "Tips"]
	for k in count:
		_dyes.add_child(_swatches(names[k], now[k + 1], func(hex: String):
			var next := look.duplicate(true)
			next[_slot][k + 1] = hex
			_put(next)))


func _put(look: Dictionary) -> void:
	player.wear(look)
	_fill()


func _tile(icon: String, text: String, on: bool, press: Callable, ware: String) -> Button:
	var b := Button.new()
	if not Shops.has(ware) and not on:
		text = Shops.EARNED.get(ware, "") if Shops.EARNED.has(ware) else "Sold at %s" % Shops.LIST[Shops.seller(ware)].name
		b.disabled = true
		b.modulate.a = 0.55
	b.custom_minimum_size = Vector2(148, 158)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, UiKit.box(UiKit.HONEY if on else (UiKit.CREAM if state == "hover" else UiKit.TILE), UiKit.GOLD if on or state == "hover" else Color("e3cfa6"), 14, 3 if on else 2, 6.0))
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	b.add_child(box)
	var path := UiKit.ICONS + icon + ".png"
	if ResourceLoader.exists(path):
		var pic := UiKit.picture(load(path), 104)
		pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(pic)
	var l := UiKit.label(text, 13)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_vertical = Control.SIZE_SHRINK_END if ResourceLoader.exists(path) else Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.y = 36
	box.add_child(l)
	b.pressed.connect(press)
	return b


func _swatches(text: String, now: String, pick: Callable) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.add_child(UiKit.label(text, 14, UiKit.INK_SOFT))
	var grid := GridContainer.new()
	grid.columns = 14
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	box.add_child(grid)
	var shades: Array = Wardrobe.DYES.duplicate()
	for set: String in Wardrobe.RARE_DYES:
		if Shops.has("dyes:" + set):
			shades.append_array(Wardrobe.RARE_DYES[set])
	for hex: String in shades:
		var b := Button.new()
		b.custom_minimum_size = Vector2(39, 32)
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, UiKit.box(Color(hex), UiKit.INK if hex == now else (UiKit.GOLD if state == "hover" else Color("d8c49c")), 9, 3 if hex == now else 2, 0.0))
		b.pressed.connect(pick.bind(hex))
		grid.add_child(b)
	return box
