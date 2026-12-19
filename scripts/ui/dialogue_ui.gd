extends CanvasLayer
## Speech box for townsfolk: name, role, friendship hearts and what they say.

const SHOW_TIME := 6.0
const INK := Color("5a3d5c")
const HEART := Color("ff5f9e")

var _panel: PanelContainer
var _name: Label
var _hearts: Label
var _text: Label
var _timer := 0.0


func _ready() -> void:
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
	_panel.offset_top = -230
	_panel.offset_bottom = -80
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
	box.add_child(_text)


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
	_timer = SHOW_TIME


func _process(delta: float) -> void:
	if _timer > 0.0:
		_timer -= delta
		if _timer <= 0.0:
			_panel.visible = false
