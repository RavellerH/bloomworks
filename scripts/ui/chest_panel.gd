extends CanvasLayer
## E on a chest: the bag in its leather satchel on the left, the chest in its wooden frame on the
## right. Click an item to send one across, right-click for ten, Shift+click for all of it. Below:
## what the chest sends out the side it faces, and where a Broom Post flies.

const COLUMNS := 6
const CELLS := 36
const TILE := 74.0
const SORTS := ["kind", "name", "amount"]
const LEATHER := Color("9a5f45")
const WOOD := Color("a9744a")

var player: Node
var build: Node
var _cell: Vector2i
var _grids: Dictionary = {}    # "bag" / "chest" -> GridContainer
var _tiles: Dictionary = {}    # side -> {item id: {tile, label}}
var _orders: Dictionary = {}   # side -> the item ids laid out, in order
var _title: Label
var _name := LineEdit.new()
var _icon: TextureRect
var _room: Control
var _sort := 0
var _sort_button: Button
var _out := OptionButton.new()
var _out_ids: Array[String] = []
var _fly_row: HBoxContainer
var _dest := OptionButton.new()
var _dest_cells: Array[Vector2i] = []
var _carry_row: HBoxContainer
var _carry := OptionButton.new()
var _fly_label: Label
var _go_row: HBoxContainer
var _drive: Button


func _ready() -> void:
	layer = 3
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.2, 0.12, 0.25, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(centre)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	centre.add_child(column)
	var sides := HBoxContainer.new()
	sides.add_theme_constant_override("separation", 14)
	column.add_child(sides)
	sides.add_child(_frame("bag"))
	sides.add_child(_make_middle())
	sides.add_child(_frame("chest"))
	column.add_child(_make_orders())


func _frame(side: String) -> Control:
	var frame := PanelContainer.new()
	var hide_color := LEATHER if side == "bag" else WOOD
	var style := UiKit.box(hide_color, hide_color.darkened(0.35), 34 if side == "bag" else 10, 3, 20.0)
	style.shadow_color = Color(0.1, 0.04, 0.15, 0.4)
	style.shadow_size = 14
	frame.add_theme_stylebox_override("panel", style)
	frame.draw.connect((_draw_satchel if side == "bag" else _draw_wood).bind(frame))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	frame.add_child(column)
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", UiKit.box(UiKit.CREAM, UiKit.GOLD, 12, 2, 6.0))
	column.add_child(plate)
	var head := HBoxContainer.new()
	head.custom_minimum_size.y = 44
	head.add_theme_constant_override("separation", 10)
	plate.add_child(head)
	var icon := UiKit.picture(UiKit.tool_icon("sack" if side == "bag" else "chest"), 44.0)
	head.add_child(icon)
	var title := UiKit.heading("Your bag", 21)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	if side == "chest":
		_icon = icon
		_title = title
		_name.max_length = StopNames.LONGEST
		_name.placeholder_text = "Give it a name"
		_name.tooltip_text = "Its name. Click to change it"
		_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_name.add_theme_font_override("font", UiKit.heading_font())
		_name.add_theme_font_size_override("font_size", 19)
		_name.select_all_on_focus = true
		_name.text_submitted.connect(func(_text: String): _name.release_focus())
		_name.focus_exited.connect(_call_it)
		head.add_child(_name)
		_room = Control.new()
		_room.custom_minimum_size = Vector2(150, 44)
		_room.draw.connect(_draw_room)
		head.add_child(_room)
	else:
		_sort_button = Button.new()
		_sort_button.pressed.connect(func(): _sort = (_sort + 1) % SORTS.size())
		head.add_child(_sort_button)
	var inside := PanelContainer.new()
	inside.add_theme_stylebox_override("panel", UiKit.box(Color("f3e2c4"), Color(0.35, 0.2, 0.15, 0.6), 14, 2, 8.0))
	column.add_child(inside)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(COLUMNS * (TILE + 6.0) + 6.0, 6 * (TILE + 6.0) - 6.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inside.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(grid)
	_grids[side] = grid
	return frame


func _make_middle() -> Control:
	var middle := VBoxContainer.new()
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.add_theme_constant_override("separation", 12)
	for entry: Array in [
		["Put all  ▶", "Everything the bag holds goes in", _move_all.bind("bag", false)],
		["Top up  ▶", "Only more of what is already inside", _move_all.bind("bag", true)],
		["◀  Take all", "Everything comes out", _move_all.bind("chest", false)],
	]:
		var b := Button.new()
		b.text = entry[0]
		b.tooltip_text = entry[1]
		b.custom_minimum_size = Vector2(124, 50)
		b.pressed.connect(entry[2])
		middle.add_child(b)
	return middle


func _make_orders() -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.panel(12.0, 16))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	card.add_child(column)
	var rows := HBoxContainer.new()
	rows.add_theme_constant_override("separation", 22)
	column.add_child(rows)
	rows.add_child(_choice("Sends out the front", _out, func(i: int): Factory.set_out_filter(Factory.pile(_cell)[0], _out_ids[i])))
	_fly_row = _choice("Broom flies to", _dest, func(i: int): Factory.set_link(_cell, _dest_cells[i]))
	rows.add_child(_fly_row)
	_carry_row = _choice("Carrying", _carry, func(i: int): Factory.set_carries(_cell, Factory.FILTER_ANY if i == 0 else _out_ids[i + 1]))
	rows.add_child(_carry_row)
	_fly_label = _fly_row.get_child(0)
	_go_row = HBoxContainer.new()
	_go_row.add_theme_constant_override("separation", 10)
	column.add_child(_go_row)
	_drive = Button.new()
	_drive.pressed.connect(func():
		close()
		build.driver.drive(_cell))
	_go_row.add_child(_drive)
	var ride := Button.new()
	ride.text = "Ride along"
	ride.pressed.connect(func():
		close()
		build.driver.ride(_cell))
	_go_row.add_child(ride)
	_go_row.add_child(UiKit.label("Two stops that send to each other share one, and it comes back full.", 14, UiKit.INK_SOFT))
	var foot := HBoxContainer.new()
	column.add_child(foot)
	var keys := UiKit.key_row([["Click", "one"], ["Right-click", "ten"], ["Shift+Click", "all of it"]], 14)
	keys.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(keys)
	var done := Button.new()
	done.text = "Close  (E)"
	done.pressed.connect(close)
	foot.add_child(done)
	return card


func _choice(text: String, options: OptionButton, pick: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 10)
	row.add_child(UiKit.label(text, 15))
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.clip_text = true
	options.add_theme_constant_override("icon_max_width", 26)
	options.get_popup().add_theme_constant_override("icon_max_width", 26)
	options.get_popup().max_size = Vector2i(600, 460)
	options.item_selected.connect(pick)
	row.add_child(options)
	return row


func open_for(cell: Vector2i) -> void:
	if visible or not Factory.machines.has(cell) or not Factory.machines[cell].has("contents"):
		return
	_cell = cell
	var m: Dictionary = Factory.machines[cell]
	_title.text = Factory.title_of(cell)
	_name.visible = m.has("title")
	_name.text = _title.text
	_title.visible = not _name.visible
	_icon.texture = UiKit.tool_icon(m.type)
	var names := Factory.ITEMS.keys()
	names.sort_custom(func(a, b):      # what's in here comes first, then what's in the bag, and then everything else
		var near := [a, b].map(func(id: String) -> int: return 0 if int(m.get("contents", {}).get(id, 0)) > 0 else 1 if int(Factory.totals.get(id, 0)) > 0 else 2)
		return near[0] < near[1] or (near[0] == near[1] and Factory.ITEMS[a].name < Factory.ITEMS[b].name))
	_out.clear()
	_out_ids.assign([Factory.FILTER_ANY, Factory.FILTER_NONE])
	_out.add_item("Everything")
	_out.add_item("Nothing")
	_carry.clear()
	_carry.add_item("Anything")
	for id: String in names:
		_out_ids.append(id)
		_out.add_icon_item(UiKit.item_icon(id), Factory.ITEMS[id].name)
		_carry.add_icon_item(UiKit.item_icon(id), Factory.ITEMS[id].name)
	_out.select(maxi(_out_ids.find(Factory.machines[Factory.pile(cell)[0]].out_filter), 0))
	_fly_row.visible = m.has("link")
	_carry_row.visible = _fly_row.visible
	_go_row.visible = false
	if _fly_row.visible:
		_carry.select(0 if m.carries == Factory.FILTER_ANY else _out_ids.find(m.carries) - 1)
		var by: String = Factory.MACHINES[m.type].courier
		_fly_label.text = {"broom": "Broom flies to", "carriage": "Carriage goes to", "raft": "Raft goes to", "rail": "Train goes to"}[by]
		_drive.text = "Drive a new way" if by == "carriage" else "Steer a new way"
		_drive.visible = by in ["carriage", "raft"]
		_go_row.visible = by != "broom"
		_dest.clear()
		_dest_cells.assign([cell])
		_dest.add_item("Nowhere (keep items here)")
		for other: Vector2i in Factory.machines:
			if other == cell or not Factory.machines[other].has("link") or Factory.way(cell, other).is_empty():
				continue
			var there := Factory.cell_to_world(other)
			var biome := Biomes.dominant(there.x, there.z)
			_dest_cells.append(other)
			_dest.add_item("%s%s · %d m · %.0f s" % [Factory.title_of(other), " · " + Biomes.LIST[biome].name if biome != "" else "", int(Factory.way(cell, other)[1]), Factory.trip_time(cell, other)])
		_dest.select(maxi(_dest_cells.find(Factory.link_of(cell)), 0))
	_orders.clear()
	_refresh()
	visible = true
	player.controls_locked = true
	build.menu_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _call_it() -> void:
	Factory.set_title(_cell, _name.text)
	_name.text = Factory.title_of(_cell) if Factory.machines.has(_cell) else ""


func close() -> void:
	_name.release_focus()
	visible = false
	player.controls_locked = false
	build.menu_open = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("interact") or event.is_action_pressed("release_mouse")):
		close()
		get_viewport().set_input_as_handled()


## Machines keep feeding the chest while it is open, so the counts follow every frame.
func _process(_delta: float) -> void:
	if not visible:
		return
	if Factory.machines.has(_cell) and Factory.machines[_cell].has("contents"):
		_refresh()
	else:
		close()


func _held(side: String) -> Dictionary:
	return Factory.totals if side == "bag" else Factory.machines[_cell].contents


func _refresh() -> void:
	_sort_button.text = "Sort: %s" % SORTS[_sort]
	for side: String in _grids:
		var items := _held(side)
		var ids := Factory.ITEMS.keys().filter(func(id): return int(items.get(id, 0)) > 0)
		if SORTS[_sort] == "name":
			ids.sort_custom(func(a, b): return Factory.ITEMS[a].name < Factory.ITEMS[b].name)
		elif SORTS[_sort] == "amount":
			ids.sort_custom(func(a, b): return int(items[a]) > int(items[b]) if int(items[a]) != int(items[b]) else a < b)
		var stacks := []      # in the chest a slot holds one stack; in the bag everything lies together
		for id: String in ids:
			for k in ceili(int(items[id]) / float(Factory.STACK)) if side == "chest" else 1:
				stacks.append("%s|%d" % [id, k])
		if stacks != _orders.get(side):
			_orders[side] = stacks
			_lay_out(side, stacks)
		for stack: String in stacks:
			var id := stack.get_slice("|", 0)
			var t: Dictionary = _tiles[side][stack]
			t.label.text = str(int(items[id]) if side == "bag" else mini(int(items[id]) - stack.get_slice("|", 1).to_int() * Factory.STACK, Factory.STACK))
			t.tile.modulate.a = 0.45 if side == "bag" and Factory.room_for(_cell, id) == 0 else 1.0
	_room.queue_redraw()


func _lay_out(side: String, ids: Array) -> void:
	var grid: GridContainer = _grids[side]
	for c in grid.get_children():
		grid.remove_child(c)
		c.queue_free()
	_tiles[side] = {}
	for stack: String in ids:
		var id := stack.get_slice("|", 0)
		var b := Button.new()
		b.custom_minimum_size = Vector2(TILE, TILE)
		b.tooltip_text = UiKit.how_to_get(id)
		b.add_theme_stylebox_override("normal", UiKit.box(Color("fffaf0"), Color("d9bf8e"), 11, 2, 4.0))
		b.add_theme_stylebox_override("hover", UiKit.box(UiKit.HONEY, UiKit.GOLD, 11, 2, 4.0))
		b.gui_input.connect(_on_tile.bind(side, id))
		var icon := UiKit.picture(UiKit.item_icon(id), TILE - 16.0)
		icon.position = Vector2(8, 4)
		icon.size = Vector2(TILE - 16.0, TILE - 16.0)
		b.add_child(icon)
		var count := UiKit.label("", 16)
		count.add_theme_color_override("font_outline_color", UiKit.CREAM)
		count.add_theme_constant_override("outline_size", 7)
		count.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		count.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		count.grow_vertical = Control.GROW_DIRECTION_BEGIN
		count.offset_right = -7
		count.offset_bottom = -2
		b.add_child(count)
		grid.add_child(b)
		_tiles[side][stack] = {"tile": b, "label": count}
	var room: int = maxi(CELLS, ceili(ids.size() / float(COLUMNS)) * COLUMNS) if side == "bag" else int(Factory.MACHINES[Factory.machines[_cell].type].slots)
	for i in range(ids.size(), room):
		var empty := Panel.new()
		empty.custom_minimum_size = Vector2(TILE, TILE)
		empty.mouse_filter = Control.MOUSE_FILTER_PASS
		empty.add_theme_stylebox_override("panel", UiKit.box(Color(1, 0.98, 0.93, 0.35), Color(0.6, 0.45, 0.3, 0.22), 11, 1, 0.0))
		grid.add_child(empty)


func _on_tile(event: InputEvent, side: String, id: String) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	if event.button_index == MOUSE_BUTTON_LEFT:
		_move(side, id, int(_held(side).get(id, 0)) if event.shift_pressed else 1)
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		_move(side, id, 10)


func _move(from: String, id: String, count: int) -> void:
	if from == "bag":
		Factory.put(_cell, id, count)
	else:
		Factory.take(_cell, id, count)


func _move_all(from: String, matching: bool) -> void:
	for id: String in _held(from).keys():
		if not matching or int(_held("chest").get(id, 0)) > 0:
			_move(from, id, int(_held(from)[id]))


func _draw_room() -> void:
	if not Factory.machines.has(_cell):
		return
	var holds := int(Factory.MACHINES[Factory.machines[_cell].type].slots)
	var held := Factory.slots_used(_cell)
	var bar := Rect2(0, 26, _room.size.x, 12)
	_room.draw_style_box(UiKit.box(UiKit.LILAC_SOFT, UiKit.LILAC, 6, 1, 0.0), bar)
	if held > 0:
		_room.draw_style_box(UiKit.box(UiKit.SHORT if held >= holds else UiKit.HONEY, UiKit.GOLD, 6, 1, 0.0), Rect2(bar.position, Vector2(maxf(bar.size.x * held / holds, 12.0), 12)))
	_room.draw_string(UiKit.body_font(), Vector2(0, 19), "%d / %d slots" % [held, holds], HORIZONTAL_ALIGNMENT_RIGHT, _room.size.x, 15, UiKit.INK)


## Stitches round the leather, and two buckled straps over the top edge.
func _draw_satchel(on: Control) -> void:
	var s := on.size
	var thread := Color("f0cfa0")
	var x := 34.0
	while x < s.x - 34.0:
		for y: float in [9.0, s.y - 9.0]:
			on.draw_line(Vector2(x, y), Vector2(x + 9.0, y), thread, 2.0, true)
		x += 16.0
	var y := 34.0
	while y < s.y - 34.0:
		for edge: float in [9.0, s.x - 9.0]:
			on.draw_line(Vector2(edge, y), Vector2(edge, y + 9.0), thread, 2.0, true)
		y += 16.0
	for at: float in [0.22, 0.78]:
		on.draw_style_box(UiKit.box(LEATHER.darkened(0.25), LEATHER.darkened(0.5), 5, 2, 0.0), Rect2(s.x * at - 15, -10, 30, 26))
		on.draw_style_box(UiKit.box(Color.TRANSPARENT, UiKit.GOLD, 4, 3, 0.0), Rect2(s.x * at - 11, -5, 22, 16))


## Plank lines, corners bound in gold, and a lock on the top edge.
func _draw_wood(on: Control) -> void:
	var s := on.size
	for i in range(1, 9):
		on.draw_line(Vector2(5, s.y * i / 9.0), Vector2(s.x - 5, s.y * i / 9.0), WOOD.darkened(0.28), 2.0)
		on.draw_line(Vector2(5, s.y * i / 9.0 + 2.0), Vector2(s.x - 5, s.y * i / 9.0 + 2.0), WOOD.lightened(0.14), 1.0)
	for x: float in [0.0, 1.0]:
		for y: float in [0.0, 1.0]:
			var c := Vector2(x, y) * s
			var d := Vector2(1.0 - 2.0 * x, 1.0 - 2.0 * y)
			var plate := PackedVector2Array([c - d * 4.0, c + Vector2(d.x * 58, -d.y * 4), c + Vector2(d.x * 48, d.y * 14), c + Vector2(d.x * 14, d.y * 14), c + Vector2(d.x * 14, d.y * 48), c + Vector2(-d.x * 4, d.y * 58)])
			on.draw_colored_polygon(plate, UiKit.GOLD)
			on.draw_circle(c + Vector2(d.x * 40, d.y * 5), 2.5, UiKit.GOLD_DEEP, true, -1.0, true)
			on.draw_circle(c + Vector2(d.x * 5, d.y * 40), 2.5, UiKit.GOLD_DEEP, true, -1.0, true)
	on.draw_style_box(UiKit.box(UiKit.GOLD, UiKit.GOLD_DEEP, 6, 2, 0.0), Rect2(s.x / 2.0 - 17, -12, 34, 30))
	on.draw_circle(Vector2(s.x / 2.0, 1), 4.0, UiKit.INK, true, -1.0, true)
	on.draw_line(Vector2(s.x / 2.0, 1), Vector2(s.x / 2.0, 10), UiKit.INK, 3.0, true)
