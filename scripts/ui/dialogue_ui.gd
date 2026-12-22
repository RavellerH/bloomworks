extends CanvasLayer
## Speech box for townsfolk: name, role, friendship hearts and what they say, typed out between
## two soft cinema bars. It stays until TalkCamera closes it.

const LETTERS_PER_SECOND := 42.0
const BAR := 0.085       # bar height, share of the screen
const INK := Color("5a3d5c")
const HEART := Color("ff5f9e")

var _panel: PanelContainer
var _name: Label
var _hearts: Label
var _text: Label
var _hint: Label
var _bars: Array[ColorRect] = []
var _caption: Label
var _open := 0.0
var _shown := 0.0
var _scene := false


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
	_caption = _label(24, Color("fff4e0"))
	_caption.add_theme_color_override("font_outline_color", Color("1c1428"))
	_caption.add_theme_constant_override("outline_size", 10)
	_caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_caption.offset_top = -150
	_caption.offset_bottom = -100
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_caption)
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.97, 0.99, 0.96)
	style.border_color = Color("c9b6ff")
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(16)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -330
	_panel.offset_right = 330
	_panel.offset_top = -246
	_panel.offset_bottom = -92
	_panel.visible = false
	add_child(_panel)
	var box := VBoxContainer.new()
	_panel.add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	_name = _label(22, INK)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_name)
	_hearts = _label(20, HEART)
	top.add_child(_hearts)
	_text = _label(18, INK)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_text)
	_hint = _label(14, Color(INK, 0.6))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.text = "E  next   ·   walk away to say goodbye"
	box.add_child(_hint)


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func say(id: String, text: String) -> void:
	var npc: Dictionary = Town.NPCS[id]
	var points: int = Town.friendship.get(id, 0)
	_name.text = "%s  ·  %s" % [npc.name, npc.role]
	_hearts.text = "♥".repeat(points) + "♡".repeat(Town.MAX_FRIENDSHIP - points)
	_text.text = text
	_panel.visible = true
	_shown = 0.0
	_text.visible_characters = 0


## A narrated line between the bars, for scenes; "" ends it.
func caption(text: String) -> void:
	_scene = text != ""
	_caption.text = text
	_caption.modulate.a = 0.0
	if _scene:
		create_tween().tween_property(_caption, "modulate:a", 1.0, 0.6)


func typing() -> bool:
	return _panel.visible and _text.visible_characters >= 0 and _text.visible_characters < _text.get_total_character_count()


func reveal() -> void:
	_shown = 100000.0


func close() -> void:
	_panel.visible = false


func _process(delta: float) -> void:
	_open = move_toward(_open, 1.0 if _panel.visible or _scene else 0.0, delta * 3.0)
	var height := get_viewport().get_visible_rect().size.y * BAR * smoothstep(0.0, 1.0, _open)
	_bars[0].offset_bottom = height
	_bars[1].offset_top = -height
	if _panel.visible:
		_shown += delta * LETTERS_PER_SECOND
		_text.visible_characters = mini(int(_shown), _text.get_total_character_count())
		_hint.modulate.a = 0.0 if typing() else 1.0
