class_name Musing
extends CanvasLayer
## What she thinks, when something turns up: a line in her own hand, low in the middle of the screen, that waits
## until nobody is talking and goes by itself. It is in the journal afterwards (Wonders).

const FIRST := 0.9             # a breath, before a thought
const STAYS := 2.4
const PER_LETTER := 0.050
const MOST := 3                # waiting, at once

var main: Node
var player: CharacterBody3D
var build: Node
var talks: Node
var knacks: Knacks
var _words: Label
var _moon: Control
var _row: HBoxContainer
var _thought := {}
var _queue: Array[String] = []
var _left := 0.0
var _quiet := 0.0


func _ready() -> void:
	layer = 4
	_row = HBoxContainer.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 10)
	_row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_row.offset_bottom = -132
	_row.offset_top = -132
	add_child(_row)
	_moon = Control.new()
	_moon.custom_minimum_size = Vector2(26, 26)
	_moon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_moon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_moon.draw.connect(_draw_moon)
	_row.add_child(_moon)
	_words = UiKit.label("", 30, Color("fbf0ff"))
	_words.add_theme_font_override("font", UiKit.hand_font())
	_words.add_theme_color_override("font_outline_color", Color("2a1c40"))
	_words.add_theme_constant_override("outline_size", 11)
	_words.add_theme_constant_override("line_spacing", -4)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(_words)
	_row.modulate.a = 0.0
	StoryState.changed.connect(_look)
	Quests.changed.connect(_look)
	settle()


## A game that has been begun already: what she knows by now, she has thought.
func settle() -> void:
	_thought.clear()
	_queue.clear()
	_left = 0.0
	if _row:
		_row.modulate.a = 0.0
	for wonder: Dictionary in Wonders.all():
		for note: Array in wonder.notes:
			if Wonders.known(note[0]):
				_thought[note[0]] = true


func _look() -> void:
	for wonder: Dictionary in Wonders.all():
		for note: Array in wonder.notes:
			if not _thought.has(note[0]) and Wonders.known(note[0]):
				_thought[note[0]] = true
				_queue.append(note[1])
	while _queue.size() > MOST:
		_queue.pop_front()


## Whether there's nothing else to listen to, or to read.
func _alone() -> bool:
	return main.playing and not player.controls_locked and not build.menu_open and build.message == "" and not main._scene.playing() and not talks.camera.active() and not (knacks and knacks.showing())


func speaking() -> bool:
	return _left > 0.0 or not _queue.is_empty()


func _process(delta: float) -> void:
	var alone := _alone()
	_quiet = _quiet + delta if alone else 0.0
	if _left > 0.0:
		_left -= delta
		if player.controls_locked or build.menu_open:      # somebody has begun to talk: it can go
			_left = minf(_left, 0.25)
		_row.modulate.a = move_toward(_row.modulate.a, 1.0 if _left > 0.5 else 0.0, delta * (2.2 if _left > 0.5 else 3.0))
		return
	_row.modulate.a = move_toward(_row.modulate.a, 0.0, delta * 3.0)
	if _queue.is_empty() or _quiet < FIRST:
		return
	var text := StoryState.address(_queue.pop_front())
	_words.text = text
	var wide := UiKit.hand_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide > 760.0 else TextServer.AUTOWRAP_OFF
	_words.custom_minimum_size.x = clampf(wide / 2.0 + 60.0, 420.0, 760.0) if wide > 760.0 else 0.0
	_left = STAYS + text.length() * PER_LETTER
	_quiet = 0.0


func _draw_moon() -> void:
	var c := Vector2(13, 13)
	for part: Array in [[13.0, Color("2a1c40")], [10.5, Color("ffe2a0")]]:
		var shape := PackedVector2Array()
		for i in 15:
			shape.append(c + Vector2.from_angle(lerpf(-1.9, 1.9, i / 14.0) + PI) * part[0])
		for i in 15:
			shape.append(c + Vector2(4.0, 0) + Vector2.from_angle(lerpf(1.75, -1.75, i / 14.0) + PI) * part[0] * 0.82)
		_moon.draw_colored_polygon(shape, part[1])
