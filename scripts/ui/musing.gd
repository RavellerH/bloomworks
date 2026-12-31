class_name Musing
extends CanvasLayer
## What she thinks, when something turns up: a cloud beside her head that goes where she goes, with its small bubbles coming
## out of her hat. It waits until nobody is talking and goes by itself. If somebody cuts it short it comes again. It is in the journal afterwards (Wonders).

const FIRST := 0.9             # a breath, before a thought
const STAYS := 3.5
const PER_LETTER := 0.07
const SIZE := 23
const WIDE := 470.0
const BUMP := 17.0             # the edge of the cloud
const MOST := 3                # waiting, at once

var main: Node
var player: CharacterBody3D
var build: Node
var talks: Node
var knacks: Knacks
var _words: Label
var _tail := Vector2.ZERO      # where her head is on the screen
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
	var ground := StyleBoxEmpty.new()
	ground.content_margin_left = 24.0
	ground.content_margin_right = 24.0
	ground.content_margin_top = 16.0
	ground.content_margin_bottom = 17.0
	_row.add_theme_stylebox_override("panel", ground)
	_row.draw.connect(_draw_cloud)
	add_child(_row)
	_words = UiKit.label("", SIZE, Color("3a2340"))
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
	return main.playing and not player.controls_locked and not build.menu_open and build.message == "" and not main._scene.playing() and not talks.camera.active() and not (knacks and knacks.showing()) and not main._hud._goal.visible


func speaking() -> bool:
	return _left > 0.0 or not _queue.is_empty()


func _process(delta: float) -> void:
	if _row.modulate.a > 0.0:
		_stand_by_her(1.0 - exp(-9.0 * delta))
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
	_stand_by_her(1.0)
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


## Up and to the right of her head; or beside the middle, when one looks out of her eyes.
func _stand_by_her(how_soon: float) -> void:
	var all := _row.get_viewport_rect().size
	var to: Vector2
	var tail: Vector2
	if player.first_person:
		to = Vector2(all.x * 0.5 + 150.0, all.y * 0.46 - _row.size.y)      # clear of the dot, and of what's written under it
		tail = Vector2(all.x * 0.5 + 96.0, all.y * 0.46 + 60.0)
	else:
		var head: Vector3 = player._skeleton.global_transform * player._skeleton.get_bone_global_pose(player._head_bone).origin
		var eye: Camera3D = player.camera
		tail = eye.unproject_position(head + Vector3(0, 0.20, 0) + eye.global_basis.x * 0.20)
		to = tail + Vector2(74.0, -46.0 - _row.size.y)
		to.x = clampf(to.x, 250.0, all.x - _row.size.x - 190.0)     # clear of what's in the corners
		to.y = clampf(to.y, 40.0, maxf(all.y * 0.62 - _row.size.y, 40.0))     # and of the keys below
	for box: PanelContainer in [main._hud._prompt, main._hud._choices]:
		if box.visible and Rect2(to, _row.size).grow(12.0).intersects(box.get_global_rect()):
			to.y = maxf(box.global_position.y - _row.size.y - 26.0, 40.0)
	_row.position = _row.position.lerp(to, how_soon)
	_tail = _tail.lerp(tail, how_soon)
	_row.queue_redraw()


func _draw_cloud() -> void:
	var size := _row.size
	var inner := Rect2(Vector2.ONE * BUMP * 0.7, size - Vector2.ONE * BUMP * 1.4)
	var round_it: Array[Vector2] = []
	for side in 2:
		var across := maxi(roundi(inner.size.x / (BUMP * 1.45)), 2)
		for i in across + 1:
			round_it.append(inner.position + Vector2(inner.size.x * i / across, inner.size.y * side))
		var down := maxi(roundi(inner.size.y / (BUMP * 1.45)), 1)
		for i in range(1, down):
			round_it.append(inner.position + Vector2(inner.size.x * side, inner.size.y * i / down))
	var near := Vector2(clampf(_tail.x - _row.position.x, inner.position.x + 14.0, inner.end.x - 14.0), size.y + 2.0)
	var way := _tail - _row.position - near
	var dots := [[0.22, 9.0], [0.56, 6.5], [0.86, 4.5]]
	for k in 2:                                 # the edge, and what's inside it
		var dye := UiKit.LILAC if k == 0 else UiKit.CREAM
		var more := 2.5 if k == 0 else 0.0
		for i in round_it.size():
			_row.draw_circle(round_it[i], BUMP * (1.0 + 0.16 * sin(i * 2.7)) + more, dye, true, -1.0, true)
		for dot: Array in dots:
			_row.draw_circle(near + way * float(dot[0]), float(dot[1]) + more, dye, true, -1.0, true)
	_row.draw_rect(inner, UiKit.CREAM)
