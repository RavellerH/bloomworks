extends AcceptDialog
## The processor continues its current batch while the player configures the next one.

var _cell: Vector2i
var _choices := OptionButton.new()
var _details := Label.new()
var _picture := HBoxContainer.new()
var _recipe_ids: Array[String] = []
## Smart Splitter mode: one filter list per branch instead of the recipe list.
var _recipe_box := VBoxContainer.new()
var _filter_box := VBoxContainer.new()
var _filters: Array[OptionButton] = []
var _filter_ids: Array[String] = []
var _previous_mouse_mode := Input.MOUSE_MODE_CAPTURED


func _ready() -> void:
	exclusive = true
	ok_button_text = "Apply"
	var fields := VBoxContainer.new()
	fields.custom_minimum_size = Vector2(490, 0)
	fields.add_theme_constant_override("separation", 12)
	add_child(fields)
	_recipe_box.add_theme_constant_override("separation", 12)
	fields.add_child(_recipe_box)
	_choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_recipe_box.add_child(_choices)
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.custom_minimum_size.x = 490
	_picture.custom_minimum_size.y = 60
	_recipe_box.add_child(_picture)
	_recipe_box.add_child(_details)
	var note := Label.new()
	note.text = "Changing recipes returns buffered ingredients to your bag. The current batch will finish."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 490
	note.add_theme_color_override("font_color", UiKit.INK_SOFT)
	_recipe_box.add_child(note)
	_filter_box.add_theme_constant_override("separation", 10)
	fields.add_child(_filter_box)
	_filter_ids.assign([Factory.FILTER_ANY, Factory.FILTER_NONE, Factory.FILTER_OVERFLOW])
	var names := Factory.ITEMS.keys()
	names.sort_custom(func(a, b): return Factory.ITEMS[a].name < Factory.ITEMS[b].name)
	_filter_ids.append_array(names)
	for branch in ["Forward", "Left", "Right"]:
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = branch
		label.custom_minimum_size.x = 90
		row.add_child(label)
		var pick := OptionButton.new()
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for id in _filter_ids:
			pick.add_item(FactoryView.filter_name(id))
		row.add_child(pick)
		_filter_box.add_child(row)
		_filters.append(pick)
	var how := Label.new()
	how.text = "Items go to branches that name them; anything else goes to Any branches. When those are full or missing, items spill to Overflow. None never gets items."
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how.custom_minimum_size.x = 490
	_filter_box.add_child(how)
	_choices.item_selected.connect(_show_details)
	confirmed.connect(_apply)
	visibility_changed.connect(_restore_mouse)
	Factory.machine_removed.connect(func(cell: Vector2i): if visible and cell == _cell: hide())
	hide()


func open_for(cell: Vector2i) -> void:
	if visible or not Factory.machines.has(cell):
		return
	var machine: Dictionary = Factory.machines[cell]
	var recipes := Factory.recipes_for(machine.type)
	var sorts: bool = machine.has("filters")
	if recipes.is_empty() and not sorts:
		return
	_cell = cell
	_recipe_box.visible = not sorts
	_filter_box.visible = sorts
	if sorts:
		title = "%s · Filters" % Factory.MACHINES[machine.type].name
		for i in 3:
			_filters[i].select(maxi(_filter_ids.find(machine.filters[i]), 0))
		_previous_mouse_mode = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		reset_size()
		popup_centered()
		_filters[0].grab_focus()
		return
	title = "%s · Recipe" % Factory.MACHINES[machine.type].name
	_choices.clear()
	_recipe_ids.assign([""])
	_choices.add_item("Automatic")
	for id: String in recipes:
		var recipe: Dictionary = Factory.RECIPES[id]
		var label := FactoryView.inputs_text(recipe["out"])
		if "alternate" in recipe.tags:
			label += " (alternate)"
		_choices.add_item(label)
		_recipe_ids.append(id)
	var selected := maxi(_recipe_ids.find(machine.selected_recipe), 0)
	_choices.select(selected)
	_show_details(selected)
	_previous_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	reset_size()
	popup_centered()
	_choices.grab_focus()


func _show_details(index: int) -> void:
	var id := _recipe_ids[index]
	_picture.visible = id != ""
	for c in _picture.get_children():
		c.queue_free()
	if id != "":
		_picture.add_child(UiKit.recipe_row(Factory.RECIPES[id], 56.0))
	if id == "":
		_details.text = "Use any recipe that matches the ingredients delivered to this machine."
	else:
		_details.text = "%s  ·  %.1f s" % [FactoryView.recipe_summary(id), float(Factory.RECIPES[id].time)]
	reset_size()


func _apply() -> void:
	if _filter_box.visible:
		for i in 3:
			Factory.set_filter(_cell, i, _filter_ids[_filters[i].selected])
		return
	Factory.select_recipe(_cell, _recipe_ids[_choices.selected])


func _restore_mouse() -> void:
	if not visible:
		Input.mouse_mode = _previous_mouse_mode
