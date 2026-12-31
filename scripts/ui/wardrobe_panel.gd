class_name WardrobePanel
extends CanvasLayer
## The wardrobe (C, or E on a wardrobe): the witch stands on the left as she is, in the live world,
## and everything she could wear is on a card at the right. Drag to turn her, scroll to come closer.
## What is put on stays on; "Never mind" puts back what she came in with. Her face and name are here
## too, and it is where a new game begins.

const ICONS := "wear_%s_%s"
const NEAR := 1.7
const FAR := 4.6
const FACE_NEAR := 0.95
## The pages about herself -> [name, the parts of WitchFace on it].
const FACE := {"skin": ["Skin", ["skin"]], "form": ["Shape", []], "iris": ["Eyes", ["eyes", "other", "brows", "lashes"]], "smile": ["Expression", ["shape", "mouth"]], "make_up": ["Make-up", ["lids", "blush", "lips"]], "marks": ["Freckles & marks", ["freckles", "mark"]], "cat": ["Your cat", []]}
const CAT_NAMES := ["Miso", "Pepper", "Sable", "Biscuit the Third", "Mochi", "Soot", "Clove", "Tempeh", "Comet", "Button", "Kopi", "Onion", "Professor", "Nimbus", "Thimble"]
const NAMES := ["Luna", "Hazel", "Ophelia", "Sable", "Clementine", "Noor", "Sekar", "Laras", "Melati", "Mirabel", "Odette", "Ivy", "Saffron", "Yuki", "Thea", "Wulan", "Juno", "Briar", "Rowena", "Anindya"]

var player: CharacterBody3D
var _root: Control
var _slot := "hair"
var _tabs: Dictionary = {}
var _items: GridContainer
var _dyes: VBoxContainer
var _parts: VBoxContainer
var _name: LineEdit
var _naming: HBoxContainer
var _wish: Label               # what Odile would like to see
var _back: Button
var _done: Button
var _way: VBoxContainer          # a new game: at her ease, or step by step
var _new := false              # a new game: she is being made
var _title: Label
var _look_row: HBoxContainer
var _camera: Camera3D
var _before: Dictionary = {}
var _before_face: Dictionary = {}
var _before_name := ""
var _before_cat: Dictionary = {}
var _cat: WitchCat
var _turn := 0.0
var _far := 3.6
var _drag := false
var _cut := 0.05
var _cut_for := 0.0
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
	_root.mouse_default_cursor_shape = Control.CURSOR_DRAG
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
	_back = Button.new()
	_back.custom_minimum_size.x = 112
	_back.pressed.connect(func(): _surprise() if _new else _undo())
	head.add_child(_back)
	_done = Button.new()
	_done.custom_minimum_size.x = 112
	_done.pressed.connect(close)
	head.add_child(_done)
	_naming = HBoxContainer.new()
	_naming.add_theme_constant_override("separation", 8)
	column.add_child(_naming)
	_naming.add_child(UiKit.label("Her name", 16, UiKit.INK_SOFT))
	_name = LineEdit.new()
	_name.max_length = 16
	_name.placeholder_text = "Little witch"
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.text_changed.connect(func(text: String): StoryState.witch_name = text.strip_edges())
	_name.text_submitted.connect(func(_text: String): _name.release_focus())
	_naming.add_child(_name)
	var pick := Button.new()
	pick.text = "Think of one"
	pick.pressed.connect(func():
		_name.text = NAMES.filter(func(n: String) -> bool: return n != _name.text).pick_random()
		StoryState.witch_name = _name.text)
	_naming.add_child(pick)
	_wish = UiKit.label("", 15, UiKit.GOLD_DEEP)
	column.add_child(_wish)
	for row: Array in [FACE.keys(), ["looks"] + Wardrobe.SLOTS.keys()]:
		var tabs := HFlowContainer.new()
		tabs.add_theme_constant_override("h_separation", 6)
		tabs.add_theme_constant_override("v_separation", 6)
		column.add_child(tabs)
		for slot: String in row:
			var b := Button.new()
			b.text = FACE[slot][0] if FACE.has(slot) else "Looks" if slot == "looks" else Wardrobe.SLOTS[slot][0]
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
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(pages)
	pages.add_child(_items)
	_parts = VBoxContainer.new()
	_parts.add_theme_constant_override("separation", 14)
	pages.add_child(_parts)
	_dyes = VBoxContainer.new()
	_dyes.add_theme_constant_override("separation", 6)
	column.add_child(_dyes)
	_way = VBoxContainer.new()
	_way.add_theme_constant_override("separation", 6)
	column.add_child(_way)
	var tip := UiKit.key_row([["Drag", "Turn her"], ["Scroll", "Closer"]], 14)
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


func open(making := false, page := "") -> void:
	if visible or player.controls_locked:
		return
	_wish.text = "Odile would like to see “%s”" % Wishes.open_now()
	_wish.visible = Wishes.open_now() != "" and not making
	_cat = player.get_parent().build.cat
	_tabs.cat.visible = _cat.known
	_before_cat = _cat.to_save()
	_new = making
	_back.text = "Surprise me" if making else "Never mind"
	_done.text = "Begin" if making else "Done"
	_name.text = StoryState.witch_name
	_before_name = StoryState.witch_name
	_before_face = player.wardrobe.face.worn.duplicate(true)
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
	_open_slot(page if page != "" else "skin" if making else "looks")


signal begun


func close() -> void:
	if not visible:
		return
	if _new:
		begun.emit.call_deferred()
	visible = false
	set_process(false)
	_show_hat(true)
	_cat.posed = Vector3.INF
	player.controls_locked = false
	player.camera.make_current()
	TalkCamera.show_layers(_hidden)
	Input.mouse_mode = _mouse
	if _first_person:
		player.set_first_person(true)


func _undo() -> void:
	StoryState.witch_name = _before_name
	player.wardrobe.make_up(_before_face)
	player.wear(_before)
	if _cat.known:
		_cat.along = _before_cat.along
		_cat.wear(_before_cat.look)
		StoryState.cat_name = _before_cat.name
	close()


func _surprise() -> void:
	player.wardrobe.make_up(WitchFace.surprise())
	var look: Dictionary = player.wardrobe.look.duplicate(true)
	look.hair = [Wardrobe.SLOTS.hair[1].keys().pick_random(), Wardrobe.DYES.pick_random(), Wardrobe.DYES.pick_random()]
	player.wear(look)
	_open_slot(_slot)


## Her hat is off while her face is looked at: the brim would be in the way.
func _show_hat(on: bool) -> void:
	for node: Node3D in player.wardrobe._worn.get("hat", []):
		node.visible = on


func _unhandled_input(event: InputEvent) -> void:
	if visible:
		if not _new and (event.is_action_pressed("wardrobe") or event.is_action_pressed("release_mouse")):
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
			_far = clampf(_far + (0.25 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -0.25), FACE_NEAR if _is_near(_slot) else NEAR, FAR)
	elif event is InputEventMouseMotion and _drag:
		_turn -= event.relative.x * 0.010


## Stands in front of her, a little to one side so the card doesn't cover her.
func _process(delta: float) -> void:
	var ahead: Vector3 = -player._model.global_basis.z
	ahead.y = 0.0
	ahead = ahead.normalized().rotated(Vector3.UP, _turn)
	var close_up := clampf((3.6 - _far) / (3.6 - NEAR), 0.0, 1.0)
	var tall: float = lerpf(0.92, 1.34 if _slot in ["looks", "hair", "hat", "neck", "eyes", "top", "extra"] else (0.35 if _slot == "feet" else 0.95), close_up)
	if _is_near(_slot):
		var eyes: float = (player._skeleton.global_transform * player._skeleton.get_bone_global_pose(player._head_bone).origin).y + 0.02 - player.global_position.y
		tall = lerpf(0.92, eyes, clampf((FAR - _far) / (FAR - 2.0), 0.0, 1.0))
	if _slot == "cat":
		var there := _cat.posed + Vector3(0, 0.24, 0)
		var over := ahead.cross(Vector3.UP).normalized() * _far * tan(deg_to_rad(_camera.fov / 2.0)) * (690.0 / get_viewport().get_visible_rect().size.y)
		_camera.look_at_from_position(there + ahead * _far + Vector3(0, 0.22, 0) - over, there - over)
		return
	var at := player.global_position + Vector3(0, tall + (0.25 if player.flying else 0.0), 0)
	var wide := get_viewport().get_visible_rect().size
	var aside := ahead.cross(Vector3.UP).normalized() * _far * tan(deg_to_rad(_camera.fov / 2.0)) * (690.0 / wide.y)
	_camera.look_at_from_position(at + ahead * _far + Vector3(0, 0.03 if _is_near(_slot) else 0.12, 0) - aside, at - aside)
	# What was cut away stays cut away for a while: at the very edge of a wall her breathing would switch it on and off.
	var cut := _through(ahead, aside)
	if cut > 0.06:
		_cut = cut if _cut < 0.06 else lerpf(_cut, cut, 1.0 - exp(-10.0 * delta))
		_cut_for = 1.2
	else:
		_cut_for -= delta
		if _cut_for <= 0.0:
			_cut = 0.05
	_camera.near = _cut


## In a small room the camera stands outside it: the picture begins on her side of whatever is between.
func _through(ahead: Vector3, aside: Vector3) -> float:
	var eye := _camera.global_position
	var space := player.get_world_3d().direct_space_state
	var room := _far
	for over: float in [-0.6, 0.0, 0.6]:
		for up: float in [0.3, 1.0, 1.7]:
			var her := player.global_position + ahead.cross(Vector3.UP).normalized() * over + Vector3(0, up, 0)
			for to: Vector3 in [eye, eye + aside * 2.0]:
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(her, to, 1, [player.get_rid()]))
				if not hit.is_empty():
					room = minf(room, (hit.position - player.global_position).dot(ahead))
	return 0.05 if room >= _far else clampf(_far - room + 0.06, 0.05, _far - 0.5)


## What is on her face is looked at from close by.
func _is_near(slot: String) -> bool:
	return FACE.has(slot) or slot == "eyes"


func _open_slot(slot: String) -> void:
	if _is_near(slot) != _is_near(_slot) or not _tabs[slot].has_theme_stylebox_override("normal"):
		_far = 1.0 if _is_near(slot) else 3.6
		_turn = -0.12 if _is_near(slot) else 0.35
	if slot == "cat":
		_far = 1.7
		var beside: Vector3 = player._model.global_basis.orthonormalized() * Vector3(-0.75, 0, -0.55)
		_cat.posed = _cat._ground(player.global_position + beside, player.global_position.y)
	elif _slot == "cat":
		_far = 1.0 if _is_near(slot) else 3.6
		_cat.posed = Vector3.INF
	_slot = slot
	_show_hat(not FACE.has(slot) or slot == "cat")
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
	for c in _parts.get_children():
		_parts.remove_child(c)
		c.queue_free()
	var look: Dictionary = player.wardrobe.look
	_title.text = "Who are you?" if _new else Wardrobe.name_of(look)
	_naming.visible = _new or _slot == "skin"
	_fill_way()
	if _slot == "cat":
		_fill_cat()
		return
	if _slot == "form":
		_fill_form()
		return
	if FACE.has(_slot):
		for id: String in FACE[_slot][1]:
			_parts.add_child(_part(id))
		return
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


## The shape of her face: she changes as the knob moves.
func _fill_form() -> void:
	var face: WitchFace = player.wardrobe.face
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 12)
	_parts.add_child(grid)
	for id: String in WitchFace.FORMS:
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_constant_override("separation", 1)
		grid.add_child(box)
		box.add_child(UiKit.label(WitchFace.FORMS[id][0], 16))
		var slider := HSlider.new()
		slider.min_value = -1.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.custom_minimum_size.y = 26
		slider.value = face.worn.form.get(id, 0.0)
		slider.value_changed.connect(func(to: float): face.form(id, to))
		box.add_child(slider)
		var ends := HBoxContainer.new()
		box.add_child(ends)
		var low := UiKit.label(WitchFace.FORMS[id][1], 13, UiKit.INK_SOFT)
		low.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ends.add_child(low)
		ends.add_child(UiKit.label(WitchFace.FORMS[id][2], 13, UiKit.INK_SOFT))
	var again := Button.new()
	again.text = "Put it back as it was made"
	again.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	again.pressed.connect(func():
		for id: String in WitchFace.FORMS:
			face.form(id, 0.0)
		_fill())
	_parts.add_child(again)


## The cat's page: its name, its coat, and whether it comes along.
func _fill_cat() -> void:
	_title.text = StoryState.cat_name if StoryState.cat_name != "" else "Your cat"
	var called := HBoxContainer.new()
	called.add_theme_constant_override("separation", 8)
	_parts.add_child(called)
	called.add_child(UiKit.label("Its name", 16, UiKit.INK_SOFT))
	var field := LineEdit.new()
	field.max_length = 18
	field.placeholder_text = "The cat"
	field.text = StoryState.cat_name
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.text_changed.connect(func(text: String):
		StoryState.cat_name = text.strip_edges()
		_title.text = StoryState.cat_name if StoryState.cat_name != "" else "Your cat")
	field.text_submitted.connect(func(_text: String): field.release_focus())
	called.add_child(field)
	var pick := Button.new()
	pick.text = "Think of one"
	pick.pressed.connect(func():
		StoryState.cat_name = CAT_NAMES.filter(func(n: String) -> bool: return n != StoryState.cat_name).pick_random()
		_fill())
	called.add_child(pick)
	var change := func(id: String, to: String):
		_cat.wear({id: to})
		_fill()
	for row: Array in [["Coat", "coat", WitchCat.COATS], ["Chest and paws", "patch", WitchCat.PATCHES], ["Eyes", "eyes", WitchCat.EYES]]:
		_parts.add_child(UiKit.heading(row[0], 19))
		_parts.add_child(_swatches("", _cat.look[row[1]], func(hex: String): change.call(row[1], hex), row[2]))
	_parts.add_child(UiKit.heading("Wearing", 19))
	_parts.add_child(_chips(WitchCat.WEARS, _cat.look.wears, func(style: String): change.call("wears", style)))
	if _cat.look.wears != "none":
		_parts.add_child(_swatches("", _cat.look.sash, func(hex: String): change.call("sash", hex)))
	_parts.add_child(UiKit.heading("When you go out", 19))
	_parts.add_child(_chips({"along": "Comes along", "home": "Stays at home"}, "along" if _cat.along else "home", func(what: String):
		_cat.along = what == "along"
		_fill()))


func _fill_way() -> void:
	for c in _way.get_children():
		_way.remove_child(c)
		c.queue_free()
	_way.visible = _new
	if not _new:
		return
	_way.add_child(_chips({"ease": "At my ease", "steps": "Step by step"}, "ease" if Factory.creative else "steps", func(how: String):
		Factory.creative = how == "ease"
		_fill_way()))
	_way.add_child(UiKit.label("Building is free, and everything is there from the start." if Factory.creative else "Building costs what you gather, and finer machines open up as the story goes on.", 14, UiKit.INK_SOFT))


func _chips(styles: Dictionary, now: String, pick: Callable) -> Control:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 7)
	row.add_theme_constant_override("v_separation", 7)
	for style: String in styles:
		var b := Button.new()
		b.text = styles[style]
		b.add_theme_font_size_override("font_size", 15)
		b.custom_minimum_size = Vector2(110, 40)
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, UiKit.box(UiKit.HONEY if style == now else (UiKit.CREAM if state == "hover" else UiKit.TILE), UiKit.GOLD if style == now or state == "hover" else Color("e3cfa6"), 12, 2, 8.0))
		b.pressed.connect(pick.bind(style))
		row.add_child(b)
	return row


## One part of her face: its styles, and the colours it comes in.
func _part(id: String) -> Control:
	var now: Array = player.wardrobe.face.worn[id]
	var styles: Dictionary = WitchFace.PARTS[id][1]
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	box.add_child(UiKit.heading(WitchFace.PARTS[id][0], 19))
	var change := func(at: int, to: String):
		var next: Dictionary = player.wardrobe.face.worn.duplicate(true)
		next[id][at] = to
		player.wardrobe.make_up(next)
		_fill()
	if styles.size() > 1:
		box.add_child(_chips(styles, now[0], func(style: String): change.call(0, style)))
	if not WitchFace.colours(id).is_empty() and now[0] not in ["none", "same"]:
		box.add_child(_swatches("", now[1], func(hex: String): change.call(1, hex), WitchFace.colours(id)))
	return box


func _put(look: Dictionary) -> void:
	player.wear(look)
	_fill()


func _tile(icon: String, text: String, on: bool, press: Callable, ware: String) -> Button:
	var b := Button.new()
	if not Shops.has(ware) and not on:
		text = Shops.EARNED.get(ware, "") if Shops.EARNED.has(ware) else "Sold at %s" % Shops.LIST[Shops.seller(ware)].name
		b.disabled = true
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
		pic.modulate.a = 0.4 if b.disabled else 1.0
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


func _swatches(text: String, now: String, pick: Callable, shades := []) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	if text != "":
		box.add_child(UiKit.label(text, 14, UiKit.INK_SOFT))
	var grid := GridContainer.new()
	grid.columns = 14
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	box.add_child(grid)
	if shades.is_empty():
		shades = Wardrobe.DYES.duplicate()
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
