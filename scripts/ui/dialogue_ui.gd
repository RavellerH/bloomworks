extends CanvasLayer
## Speech box for townsfolk: portrait, name, hearts and what they say, typed out between two soft
## cinema bars, with the replies open to the witch on ribbon tags beside it. It stays until
## TalkCamera closes it.

const LETTERS_PER_SECOND := 42.0
const BAR := 0.085       # bar height, share of the screen
const SIZE := Vector2(800, 168)
const ROSE := Color("e0668f")

signal said(text: String)
signal beat(mark: String)      # a breath in the middle of it, and what it came after

## Seconds taken for breath after each of these.
const BREATH := {",": 0.13, ";": 0.20, ":": 0.20, ".": 0.30, "!": 0.26, "?": 0.32, "…": 0.46}
const MUSE := 0.45       # and before answering her

var _panel: PanelContainer
var _face: TextureRect
var _name: Label
var _hearts: Control
var _text: Label
var _star: Control
var _replies: VBoxContainer
var _bars: Array[ColorRect] = []
var _caption: Label
var _open := 0.0
var _shown := 0.0
var _scene := false
var _asked := false      # answers of hers in the middle of a scene, with nobody's speech box under them
var _who := ""
var _breath := 0.0       # till the next word
var _muse := 0.0


func _ready() -> void:
	for bottom in [false, true]:
		var bar := ColorRect.new()
		bar.color = Color("1c1428")
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_right = 1.0
		bar.anchor_top = 1.0 if bottom else 0.0
		bar.anchor_bottom = bar.anchor_top
		add_child(bar)
		_bars.append(bar)
	_caption = UiKit.label("", 24, Color("fff4e0"))
	_caption.add_theme_color_override("font_outline_color", Color("1c1428"))
	_caption.add_theme_constant_override("outline_size", 10)
	_caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_caption.offset_left = 120
	_caption.offset_right = -120
	_caption.offset_top = -190
	_caption.offset_bottom = -96
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_caption)
	_make_panel()


func _make_panel() -> void:
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiKit.panel(18.0, 18))
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -SIZE.x / 2.0
	_panel.offset_right = SIZE.x / 2.0
	_panel.offset_top = -92 - SIZE.y
	_panel.offset_bottom = -92
	_panel.visible = false
	add_child(_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_panel.add_child(row)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.box(UiKit.LILAC_SOFT, UiKit.GOLD, 14, 2, 2.0))
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_face = UiKit.picture(null, 124.0)
	frame.add_child(_face)
	row.add_child(frame)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	_hearts = Control.new()
	_hearts.custom_minimum_size.y = 22
	_hearts.draw.connect(_draw_hearts)
	column.add_child(_hearts)
	_text = UiKit.label("", 19)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_text)
	# Drawn over the panel's own layout: the name plate on its top edge and the star that says "go on".
	var over := Control.new()
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(over)
	var plate := PanelContainer.new()
	var gold := UiKit.box(UiKit.HONEY, UiKit.GOLD, 12, 2, 4.0)
	gold.content_margin_left = 18
	gold.content_margin_right = 18
	plate.add_theme_stylebox_override("panel", gold)
	plate.position = Vector2(136, -40)
	over.add_child(plate)
	_name = UiKit.heading("", 20)
	plate.add_child(_name)
	_star = Control.new()
	_star.draw.connect(func(): UiKit.star(_star, Vector2(0, sin(Time.get_ticks_msec() * 0.006) * 3.0), 9.0, UiKit.GOLD))
	_star.position = Vector2(SIZE.x - 50, SIZE.y - 50)
	over.add_child(_star)
	_replies = VBoxContainer.new()
	_replies.anchor_left = 0.5
	_replies.anchor_right = 0.5
	_replies.anchor_top = 1.0
	_replies.anchor_bottom = 1.0
	_replies.offset_left = SIZE.x / 2.0 - 230.0
	_replies.offset_right = SIZE.x / 2.0
	_replies.offset_bottom = -92 - SIZE.y - 14
	_replies.offset_top = _replies.offset_bottom
	_replies.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_replies.add_theme_constant_override("separation", 7)
	_replies.visible = false
	add_child(_replies)


func say(id: String, text: String) -> void:
	var npc: Dictionary = Town.NPCS.get(id, SchoolFolk.WHO.get(id, {}))
	_who = id
	_hearts.visible = Town.NPCS.has(id)
	offer([])
	_name.text = "%s  ·  %s" % [npc.name, npc.role]
	_face.texture = load("res://assets/ui/faces/%s.png" % npc.get("face", id))
	_hearts.queue_redraw()
	_text.text = StoryState.address(text)
	said.emit(_text.text)
	_panel.visible = true
	_shown = 0.0
	_text.visible_characters = 0
	_breath = _muse
	_muse = 0.0


## The replies open right now: [[key, words], ...]. TalkCamera listens for the keys.
func offer(replies: Array) -> void:
	for c in _replies.get_children():
		_replies.remove_child(c)
		c.queue_free()
	for reply: Array in replies:
		var tag := PanelContainer.new()
		var s := UiKit.panel(6.0, 14)
		s.content_margin_left = 12
		s.content_margin_right = 16
		tag.add_theme_stylebox_override("panel", s)
		tag.add_child(UiKit.key_row([reply], 16))
		_replies.add_child(tag)


func ask(words: Array) -> void:
	offer(range(words.size()).map(func(i: int) -> Array: return [str(i + 1), words[i]]))
	_asked = not words.is_empty()


func _draw_hearts() -> void:
	var points := int(Town.friendship.get(_who, 0))
	for i in Town.MAX_FRIENDSHIP:
		_heart(Vector2(9 + i * 21, 10), 8.0, ROSE if i < points else Color(ROSE, 0.2))
	if points < Town.MAX_FRIENDSHIP:
		_heart(Vector2(9 + points * 21, 10), 8.0 * sqrt(Town.warmth(_who)), ROSE.lightened(0.25))


func _heart(at: Vector2, r: float, color: Color) -> void:
	if r < 0.5:
		return
	var shape := PackedVector2Array()
	for i in 24:
		var t := TAU * i / 24.0
		shape.append(at + Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * r / 16.0)
	_hearts.draw_colored_polygon(shape, color)


## A narrated line between the bars, for scenes; "" ends it.
func caption(text: String) -> void:
	_scene = text != ""
	_caption.text = text
	_caption.modulate.a = 0.0
	if _scene:
		create_tween().tween_property(_caption, "modulate:a", 1.0, 0.6)


func typing() -> bool:
	return _panel.visible and _text.visible_characters >= 0 and _text.visible_characters < _text.get_total_character_count()


## Between two words, with the mouth shut.
func resting() -> bool:
	return _breath > 0.0


## The next thing said is an answer: it takes a moment to think of.
func muse() -> void:
	_muse = MUSE


func reveal() -> void:
	_breath = 0.0
	_shown = 100000.0


## The mark at which they stop for breath, if the words up to `n` end with one.
static func breath_at(text: String, n: int) -> String:
	if n <= 0 or n >= text.length() or text[n] != " ":
		return ""
	var i := n - 1
	while i > 0 and text[i] in ["”", "'", "\"", ")"]:
		i -= 1
	if text[i] == "." and i > 1 and text[i - 1] == ".":
		return "…"
	return text[i] if BREATH.has(text[i]) else ""


func close() -> void:
	_panel.visible = false
	offer([])


func _process(delta: float) -> void:
	_open = move_toward(_open, 1.0 if _panel.visible or _scene or _asked else 0.0, delta * 3.0)
	var height := get_viewport().get_visible_rect().size.y * BAR * smoothstep(0.0, 1.0, _open)
	_bars[0].offset_bottom = height
	_bars[1].offset_top = -height
	_replies.visible = _asked or _panel.visible and not typing()
	if _panel.visible:
		var before := _text.visible_characters
		if _breath > 0.0:
			_breath -= delta
		else:
			_shown += delta * LETTERS_PER_SECOND
		var upto := mini(int(_shown), _text.get_total_character_count())
		if _shown < 90000.0:
			for n in range(before + 1, upto + 1):
				var mark := breath_at(_text.text, n)
				if mark != "":
					upto = n
					_shown = n
					_breath = BREATH[mark]
					beat.emit(mark)
					break
		_text.visible_characters = upto
		if _text.visible_characters / 3 != before / 3 and typing():
			Sound.speak(_who)
		_star.visible = not typing()
		_star.queue_redraw()
