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
var _charm_box := VBoxContainer.new()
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
	_charm_box.add_theme_constant_override("separation", 8)
	fields.add_child(_charm_box)
	Factory.charmed.connect(func(cell: Vector2i): if visible and cell == _cell: _fill_charms())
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
	if recipes.is_empty() and not sorts and not Factory.takes_charms(cell):
		return
	_cell = cell
	_recipe_box.visible = not sorts and not recipes.is_empty()
	_fill_charms()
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
	title = "%s · %s" % [Factory.MACHINES[machine.type].name, "Recipe" if _recipe_box.visible else "Shards and helpers"]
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


## The shards and the sprout in this machine, with what there is in the bag. Put in and out at once.
func _fill_charms() -> void:
	for c in _charm_box.get_children():
		_charm_box.remove_child(c)
		c.queue_free()
	var m: Dictionary = Factory.machines[_cell]
	var shards := int(m.get("shards", 0))
	var sprout: bool = m.get("sprout", false)
	var spare := [int(Factory.totals.get("starshard", 0)), int(Factory.totals.get("golden_sprout", 0))]
	var helper: String = m.get("helper", "")
	var idle: Array[String] = Gloomlings.idle_friends()
	var charms: bool = shards > 0 or sprout or spare[0] > 0 or spare[1] > 0
	_charm_box.visible = Factory.takes_charms(_cell) and (charms or helper != "" or not idle.is_empty())
	if not _charm_box.visible:
		return
	_charm_box.add_child(HSeparator.new())
	if helper != "" or not idle.is_empty():
		var hand := HBoxContainer.new()
		hand.add_theme_constant_override("separation", 10)
		hand.add_child(UiKit.picture(UiKit._icon("gloom_" + (helper if helper != "" else idle[0])), 48.0))
		var about := UiKit.label("%s is lending a hand  ·  a quarter quicker" % Gloomlings.name_of(helper) if helper != "" else "A Gloomling could lend a hand", 16)
		about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hand.add_child(about)
		var who := OptionButton.new()
		who.add_item("Nobody")
		var names := ([helper] if helper != "" else []) + Array(idle)
		for id: String in names:
			who.add_item(Gloomlings.name_of(id))
		who.select(1 if helper != "" else 0)
		who.item_selected.connect(func(i: int): Gloomlings.help_at(_cell, "" if i == 0 else names[i - 1]))
		hand.add_child(who)
		_charm_box.add_child(hand)
	if not charms:
		return
	for row: Array in [
		["starshard", "Starshards %d of %d  ·  works at %d%%" % [shards, Factory.MOST_SHARDS, 100 + int(shards * Factory.SHARD_SPEED * 100.0)], spare[0], shards > 0, spare[0] > 0 and shards < Factory.MOST_SHARDS,
			func(by: int): Factory.set_charms(_cell, shards + by, sprout)],
		["golden_sprout", "Golden Sprout  ·  %s" % ("gives double" if sprout else "would give double"), spare[1], sprout, spare[1] > 0 and not sprout,
			func(by: int): Factory.set_charms(_cell, shards, by > 0)]]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		line.add_child(UiKit.item_tile(row[0], str(row[2]) if row[2] > 0 else "", 48.0))
		var words := UiKit.label(row[1], 16)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(words)
		for button: Array in [["Take out", row[3], -1], ["Put in", row[4], 1]]:
			var b := Button.new()
			b.text = button[0]
			b.disabled = not button[1]
			b.pressed.connect(row[5].bind(button[2]))
			line.add_child(b)
		_charm_box.add_child(line)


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
	if _recipe_box.visible:
		Factory.select_recipe(_cell, _recipe_ids[_choices.selected])


func _restore_mouse() -> void:
	if not visible:
		Input.mouse_mode = _previous_mouse_mode
