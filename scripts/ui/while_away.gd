class_name WhileAway
extends CanvasLayer
## Letting some of the day go by: a nap, or just sitting. Nothing is missed by it but the time.

const TIMES := [["An hour", -1.0], ["Until morning", 7.0], ["Until noon", 12.0], ["Until evening", 18.0], ["Until the stars are out", 21.5]]

signal chosen(until: float, bed: bool)

var main: Node
var player: CharacterBody3D
var _shade: ColorRect
var _title: Label
var _night: Button
var _bed := false


func _ready() -> void:
	layer = 5
	_shade = ColorRect.new()
	_shade.color = Color(0.2, 0.12, 0.25, 0.35)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.visible = false
	add_child(_shade)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.add_child(centre)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiKit.panel(24.0, 20))
	centre.add_child(box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	box.add_child(column)
	_title = UiKit.heading("", 26)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)
	_night = _button("Sleep until morning")
	_night.pressed.connect(func():
		close()
		main._sleep())
	column.add_child(_night)
	for time: Array in TIMES:
		var b := _button(time[0])
		b.pressed.connect(func():
			close()
			chosen.emit(Town.minutes + 60.0 if time[1] < 0.0 else next(Town.minutes, time[1]), _bed))
		column.add_child(b)
	var stay := _button("Not now")
	stay.pressed.connect(func():
		close()
		if _bed:
			player.stand_up())
	column.add_child(stay)


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 42)
	b.add_theme_font_size_override("font_size", 18)
	return b


## The next time that it is `hour` o'clock.
static func next(minutes: float, hour: float) -> float:
	return minutes + fposmod(hour * 60.0 - fmod(minutes, 1440.0) - 1.0, 1440.0) + 1.0


func open(bed: bool) -> void:
	_bed = bed
	_title.text = "A little nap?" if bed else "Let the time go by"
	_night.visible = bed
	_shade.visible = true
	player.controls_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	_shade.visible = false
	player.controls_locked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if _shade.visible:
		if event.is_action_pressed("release_mouse"):
			close()
			if _bed:
				player.stand_up()
		get_viewport().set_input_as_handled()
	elif player.resting == "sit" and not player.held() and event.is_action_pressed("cycle_material") and not player.controls_locked and main.can_wait():
		get_viewport().set_input_as_handled()
		open(false)
