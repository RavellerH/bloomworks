class_name Musing
extends CanvasLayer
## What she thinks, when something turns up: a card at the top of the screen, with a thinking bubble's dots under it, that waits
## until nobody is talking and goes by itself. If somebody cuts it short it comes again. It is in the journal afterwards (Wonders).

const FIRST := 0.9             # a breath, before a thought
const STAYS := 3.5
const PER_LETTER := 0.07
const SIZE := 27
const WIDE := 700.0
const MOST := 3                # waiting, at once

var main: Node
var player: CharacterBody3D
var build: Node
var talks: Node
var knacks: Knacks
var _words: Label
var _moon: Control
var _row: PanelContainer
var _said := ""
var _thought := {}
var _queue: Array[String] = []
var _left := 0.0
var _quiet := 0.0


func _ready() -> void:
	layer = 4
	_row = PanelContainer.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_row.offset_top = 92
	var ground := UiKit.panel(16.0, 24)
	ground.content_margin_left = 20.0
	ground.content_margin_right = 28.0
	ground.border_color = UiKit.LILAC
	ground.shadow_color = Color("2a1c40", 0.35)
	ground.shadow_size = 10
	_row.add_theme_stylebox_override("panel", ground)
	_row.draw.connect(_draw_dots)
	add_child(_row)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 18)
	_row.add_child(line)
	_moon = Control.new()
	_moon.custom_minimum_size = Vector2(54, 54)
	_moon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_moon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_moon.draw.connect(_draw_moon)
	line.add_child(_moon)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation", 0)
	line.add_child(column)
	column.add_child(UiKit.heading("You think", 17, UiKit.GOLD_DEEP))
	_words = UiKit.label("", SIZE, Color("3a2340"))
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_words)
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
	return main.playing and not player.controls_locked and not build.menu_open and build.message == "" and not main._scene.playing() and not talks.camera.active() and not (knacks and knacks.showing()) and not main._hud._goal.visible


func speaking() -> bool:
	return _left > 0.0 or not _queue.is_empty()


func _process(delta: float) -> void:
	var alone := _alone()
	_quiet = _quiet + delta if alone else 0.0
	if _left > 0.0:
		_left -= delta
		if (player.controls_locked or build.menu_open) and _left > 0.5:      # somebody has begun to talk
			if _left > 1.6:
				_queue.push_front(_said)
			_left = 0.25
		_row.modulate.a = move_toward(_row.modulate.a, 1.0 if _left > 0.5 else 0.0, delta * (2.2 if _left > 0.5 else 3.0))
		return
	_row.modulate.a = move_toward(_row.modulate.a, 0.0, delta * 3.0)
	if _queue.is_empty() or _quiet < FIRST:
		return
	_said = _queue.pop_front()
	var text := StoryState.address(_said)
	_words.text = _in_lines(text)
	_row.reset_size()
	_left = STAYS + text.length() * PER_LETTER
	_quiet = 0.0


## Broken where it gets too wide, into lines of about the same length.
func _in_lines(text: String) -> String:
	var wide := func(s: String) -> float: return UiKit.body_font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
	var most: float = wide.call(text) / ceilf(wide.call(text) / WIDE) * 1.08
	var lines := PackedStringArray([""])
	for word in text.split(" "):
		var longer := (lines[-1] + " " + word).strip_edges()
		if lines[-1] != "" and wide.call(longer) > most:
			lines.append(word)
		else:
			lines[-1] = longer
	return "\n".join(lines)


func _draw_moon() -> void:
	var c := Vector2(27, 27)
	_moon.draw_circle(c, 27.0, Color("4a2f78"), true, -1.0, true)
	var shape := PackedVector2Array()
	for i in 15:
		shape.append(c + Vector2(-2, 0) + Vector2.from_angle(lerpf(-1.9, 1.9, i / 14.0) + PI) * 15.0)
	for i in 15:
		shape.append(c + Vector2(4, 0) + Vector2.from_angle(lerpf(1.75, -1.75, i / 14.0) + PI) * 12.3)
	_moon.draw_colored_polygon(shape, Color("ffe2a0"))
	UiKit.star(_moon, c + Vector2(11, -7), 5.0, Color("fff8ec"))


## Smaller and smaller, down towards her.
func _draw_dots() -> void:
	var at := Vector2(_row.size.x * 0.5, _row.size.y)
	for dot: Array in [[17.0, 8.0], [36.0, 5.0]]:
		_row.draw_circle(at + Vector2(0, dot[0]), dot[1] + 2.0, UiKit.LILAC, true, -1.0, true)
		_row.draw_circle(at + Vector2(0, dot[0]), dot[1], UiKit.CREAM, true, -1.0, true)
