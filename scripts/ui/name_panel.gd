class_name NamePanel
extends CanvasLayer
## A leaf of paper to write a name on: the small dragon's, or an animal's of hers. Enter keeps it; leaving it empty is all right too.

signal closed

var names := ["Ember", "Kettle", "Plum", "Button", "Marigold", "Thimble", "Clementine", "Pebble", "Hazel", "Crumpet"]

var player: CharacterBody3D
var asks := "“I've been calling her Egg for eleven years,” says Moira. “That won't do any more. What do you think she's called?”"
var empty := "The little one"       # what it says while there's nothing written
var now := StoryState.little_name
var agreed := "That's her"
var keep := func(text: String): StoryState.little_name = text


func _ready() -> void:
	layer = 4
	player.controls_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var shade := ColorRect.new()
	shade.color = Color(0.08, 0.05, 0.12, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(centre)
	var paper := PanelContainer.new()
	paper.custom_minimum_size = Vector2(560, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("f7e8c6")
	style.border_color = Color("c9a56a")
	style.border_width_bottom = 5
	style.border_width_right = 3
	style.set_corner_radius_all(4)
	style.set_content_margin_all(34)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 14
	paper.add_theme_stylebox_override("panel", style)
	centre.add_child(paper)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	paper.add_child(box)
	var ask := UiKit.label(asks, 26, Color("4a3344"))
	ask.add_theme_font_override("font", UiKit.hand_font())
	ask.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(ask)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var field := LineEdit.new()
	field.max_length = 16
	field.placeholder_text = empty
	field.text = now
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_font_override("font", UiKit.hand_font())
	field.add_theme_font_size_override("font_size", 30)
	field.text_submitted.connect(func(_text: String): _keep(field.text))
	row.add_child(field)
	var pick := Button.new()
	pick.text = "Think of one"
	pick.pressed.connect(func(): field.text = names.filter(func(n: String) -> bool: return n != field.text).pick_random())
	row.add_child(pick)
	var done := Button.new()
	done.text = agreed
	done.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	done.custom_minimum_size.x = 160
	done.pressed.connect(func(): _keep(field.text))
	box.add_child(done)
	field.grab_focus.call_deferred()


func _keep(text: String) -> void:
	keep.call(text.strip_edges())
	Sound.play("page_back", -8.0)
	player.controls_locked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_keep(now)
