class_name GameMenu
extends CanvasLayer
## The menu behind Esc. The world and its machines carry on while it is open.

var main: Node
var player: Node
var _buttons: PanelContainer
var _slots: SlotList
var _settings: SettingsPanel
var _where: Label
var _wait: Button


func _ready() -> void:
	layer = 60
	process_mode = PROCESS_MODE_ALWAYS
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.2, 0.12, 0.25, 0.5)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	_buttons = PanelContainer.new()
	_buttons.add_theme_stylebox_override("panel", UiKit.panel(26.0, 20))
	centre.add_child(_buttons)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	_buttons.add_child(column)
	var title := UiKit.heading("Bloomworks", 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	_where = UiKit.label("", 15, UiKit.INK_SOFT)
	_where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_where)
	_slots = SlotList.new()
	_slots.main = main
	centre.add_child(_slots)
	_settings = SettingsPanel.new()
	centre.add_child(_settings)
	for entry: Array in [
		["Keep playing", close],
		["Save", func():
			close()
			main.save_game()],
		["Load", func():
			_slots.fill()
			_show(_slots)],
		["Let the time go by", func():
			close()
			main.get_node("WhileAway").open(false)],
		["Settings", func(): _show(_settings)],
		["I'm stuck", func():
			close()
			player.free_her()],
		["Save and quit", func():
			if main.save_game():
				get_tree().quit()
			else:
				close()],
	]:
		var b := Button.new()
		b.text = entry[0]
		b.custom_minimum_size = Vector2(300, 48)
		b.add_theme_font_size_override("font_size", 19)
		b.pressed.connect(entry[1])
		if entry[0] == "Let the time go by":
			_wait = b
		column.add_child(b)
	_slots.picked.connect(func(slot: String):
		close()
		main.load_game(slot))
	_slots.closed.connect(func(): _show(_buttons))
	_settings.closed.connect(func(): _show(_buttons))


func open() -> void:
	get_tree().paused = true   # the workshop and the day both wait
	_where.text = "%sDay %d  ·  Slot %s  ·  Paused" % [StoryState.witch_name + "  ·  " if StoryState.witch_name != "" else "", Town.day(), main.current_slot.right(1)]
	_wait.visible = main.can_wait()
	visible = true
	_show(_buttons)
	player.controls_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	get_tree().paused = false
	_show(_buttons)
	visible = false
	player.controls_locked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _show(panel: Control) -> void:
	for p: Control in [_buttons, _slots, _settings]:
		p.visible = p == panel


## Keys stop here while it is open; this runs before every other screen's _unhandled_input.
func _shortcut_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("release_mouse"):
		if _buttons.visible:
			close()
		else:
			_show(_buttons)
	get_viewport().set_input_as_handled()
