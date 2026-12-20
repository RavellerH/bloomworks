extends AcceptDialog
## The processor continues its current batch while the player configures the next one.

var _cell: Vector2i
var _choices := OptionButton.new()
var _details := Label.new()
var _recipe_ids: Array[String] = []
var _previous_mouse_mode := Input.MOUSE_MODE_CAPTURED


func _ready() -> void:
	exclusive = true
	ok_button_text = "Apply"
	var fields := VBoxContainer.new()
	fields.custom_minimum_size = Vector2(490, 0)
	fields.add_theme_constant_override("separation", 12)
	add_child(fields)
	_choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fields.add_child(_choices)
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fields.add_child(_details)
	var note := Label.new()
	note.text = "Changing recipes returns buffered ingredients to your stash. The current batch will finish."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fields.add_child(note)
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
	if recipes.is_empty():
		return
	_cell = cell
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
	popup_centered()
	_choices.grab_focus()


func _show_details(index: int) -> void:
	var id := _recipe_ids[index]
	if id == "":
		_details.text = "Use any recipe that matches the ingredients delivered to this machine."
	else:
		_details.text = "%s  ·  %.1f s" % [FactoryView.recipe_summary(id), float(Factory.RECIPES[id].time)]


func _apply() -> void:
	Factory.select_recipe(_cell, _recipe_ids[_choices.selected])


func _restore_mouse() -> void:
	if not visible:
		Input.mouse_mode = _previous_mouse_mode
