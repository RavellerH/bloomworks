extends AcceptDialog
## E on a chest: what it holds, what the bag holds, moving items between them, and what the
## chest sends out the side it faces.

var _cell: Vector2i
var _chest := VBoxContainer.new()
var _bag := VBoxContainer.new()
var _chest_title := Label.new()
var _out := OptionButton.new()
var _out_ids: Array[String] = []
var _fly_row := HBoxContainer.new()
var _dest := OptionButton.new()
var _dest_cells: Array[Vector2i] = []
var _carry_row := HBoxContainer.new()
var _carry := OptionButton.new()
var _previous_mouse_mode := Input.MOUSE_MODE_CAPTURED


func _ready() -> void:
	exclusive = true
	ok_button_text = "Close"
	var fields := VBoxContainer.new()
	fields.custom_minimum_size = Vector2(620, 0)
	fields.add_theme_constant_override("separation", 10)
	add_child(fields)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	fields.add_child(columns)
	for side in [[_chest_title, _chest, "Take all", _take_all], [Label.new(), _bag, "", Callable()]]:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.custom_minimum_size.x = 300
		var head := HBoxContainer.new()
		var title: Label = side[0]
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(title)
		if side[2] != "":
			var all := Button.new()
			all.text = side[2]
			all.pressed.connect(side[3])
			head.add_child(all)
		col.add_child(head)
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size.y = 260
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var list: VBoxContainer = side[1]
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(list)
		col.add_child(scroll)
		columns.add_child(col)
	(columns.get_child(1).get_child(0).get_child(0) as Label).text = "Your bag"
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = "Sends out the front"
	label.custom_minimum_size.x = 170
	row.add_child(label)
	_out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_out.item_selected.connect(func(i: int): Factory.set_out_filter(_cell, _out_ids[i]))
	row.add_child(_out)
	fields.add_child(row)
	var fly_label := Label.new()
	fly_label.text = "Broom flies to"
	fly_label.custom_minimum_size.x = 170
	_fly_row.add_child(fly_label)
	_dest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dest.item_selected.connect(func(i: int): Factory.set_link(_cell, _dest_cells[i]))
	_fly_row.add_child(_dest)
	fields.add_child(_fly_row)
	var carry_label := Label.new()
	carry_label.text = "Broom carries"
	carry_label.custom_minimum_size.x = 170
	_carry_row.add_child(carry_label)
	_carry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_carry.item_selected.connect(func(i: int): Factory.set_carries(_cell, Factory.FILTER_ANY if i == 0 else _out_ids[i + 1]))
	_carry_row.add_child(_carry)
	fields.add_child(_carry_row)
	Factory.storage_changed.connect(func(_t): if visible: _fill())
	Factory.machine_removed.connect(func(cell: Vector2i): if visible and cell == _cell: hide())
	visibility_changed.connect(_restore_mouse)
	hide()


func open_for(cell: Vector2i) -> void:
	if visible or not Factory.machines.has(cell) or not Factory.machines[cell].has("contents"):
		return
	_cell = cell
	title = Factory.MACHINES[Factory.machines[cell].type].name
	_out.clear()
	_out_ids.assign([Factory.FILTER_ANY, Factory.FILTER_NONE])
	_out.add_item("Everything")
	_out.add_item("Nothing")
	var names := Factory.ITEMS.keys()
	names.sort_custom(func(a, b): return Factory.ITEMS[a].name < Factory.ITEMS[b].name)
	for id: String in names:
		_out_ids.append(id)
		_out.add_item("Only %s" % Factory.ITEMS[id].name)
	_out.select(maxi(_out_ids.find(Factory.machines[cell].out_filter), 0))
	_fly_row.visible = Factory.machines[cell].has("link")
	_carry_row.visible = _fly_row.visible
	if _fly_row.visible:
		_carry.clear()
		_carry.add_item("Anything")
		for id: String in names:
			_carry.add_item("Only %s" % Factory.ITEMS[id].name)
		var carries: String = Factory.machines[cell].carries
		_carry.select(0 if carries == Factory.FILTER_ANY else _out_ids.find(carries) - 1)
		_dest.clear()
		_dest_cells.assign([cell])
		_dest.add_item("Nowhere (keep items here)")
		var here := Factory.cell_to_world(cell)
		for other: Vector2i in Factory.machines:
			if other == cell or not Factory.machines[other].has("link"):
				continue
			var there := Factory.cell_to_world(other)
			var biome := Biomes.dominant(there.x, there.z)
			_dest_cells.append(other)
			_dest.add_item("Post in %s · %d m · %.0f s" % [biome.capitalize() if biome != "" else "Countryside", int(here.distance_to(there)), Factory.flight_time(cell, other)])
		_dest.select(maxi(_dest_cells.find(Factory.link_of(cell)), 0))
	_fill()
	_previous_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	reset_size()
	popup_centered()


func _fill() -> void:
	if not Factory.machines.has(_cell):
		return
	var def: Dictionary = Factory.MACHINES[Factory.machines[_cell].type]
	_chest_title.text = "In the %s  %d/%d" % [def.name.to_lower(), Factory.held(_cell), int(def.capacity)]
	_rows(_chest, Factory.machines[_cell].contents, "Take", func(id: String, n: int): Factory.take(_cell, id, n))
	_rows(_bag, Factory.totals, "Put in", func(id: String, n: int): Factory.put(_cell, id, n))


func _rows(list: VBoxContainer, items: Dictionary, verb: String, move: Callable) -> void:
	for child in list.get_children():
		child.queue_free()
	var ids := items.keys().filter(func(id): return int(items[id]) > 0)
	ids.sort_custom(func(a, b): return Factory.ITEMS[a].name < Factory.ITEMS[b].name)
	if ids.is_empty():
		var empty := Label.new()
		empty.text = "(empty)"
		empty.modulate = Color(1, 1, 1, 0.6)
		list.add_child(empty)
	for id: String in ids:
		var row := HBoxContainer.new()
		var swatch := ColorRect.new()
		swatch.color = Factory.ITEMS[id].color
		swatch.custom_minimum_size = Vector2(14, 14)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(swatch)
		var name := Label.new()
		name.text = "%s ×%d" % [Factory.ITEMS[id].name, int(items[id])]
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name)
		for n in [1, 0]:
			var button := Button.new()
			button.text = verb if n == 1 else "All"
			button.pressed.connect(func(): move.call(id, n if n == 1 else int(items.get(id, 0))))
			row.add_child(button)
		list.add_child(row)


func _take_all() -> void:
	for id in Factory.machines[_cell].contents.keys():
		Factory.take(_cell, id, int(Factory.machines[_cell].contents[id]))


func _restore_mouse() -> void:
	if not visible:
		Input.mouse_mode = _previous_mouse_mode
