extends CanvasLayer
## The caravan's counter: this visit's barters, the big order and Kito's maps.

const INK := Color("5a3d5c")
const OK_COLOR := Color("3f7a4a")
const SHORT_COLOR := Color("b0475e")
const GOLD := Color("9a6a08")

var player: CharacterBody3D
var _shade: ColorRect
var _list: VBoxContainer


func _ready() -> void:
	layer = 3
	_shade = ColorRect.new()
	_shade.color = Color(0.10, 0.06, 0.14, 0.62)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.visible = false
	add_child(_shade)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.add_child(centre)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(800, 0)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("fff6ea")
	bg.border_color = Color("e8b84a")
	bg.set_border_width_all(3)
	bg.set_corner_radius_all(16)
	bg.set_content_margin_all(22)
	card.add_theme_stylebox_override("panel", bg)
	centre.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)
	box.add_child(_label("The Lantern Caravan", 25, INK))
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 7)
	box.add_child(_list)
	var leave := Button.new()
	leave.text = "Safe travels  (E)"
	leave.pressed.connect(close)
	box.add_child(leave)
	Caravan.changed.connect(func():
		if _shade.visible:
			if Caravan.here():
				_fill()
			else:
				close())


func open() -> void:
	if not Caravan.here():
		return
	_shade.visible = true
	player.controls_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_fill()


func close() -> void:
	_shade.visible = false
	player.controls_locked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if _shade.visible and event is InputEventKey:
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			close()
		get_viewport().set_input_as_handled()


func _fill() -> void:
	for c in _list.get_children():
		c.queue_free()
	var v := Caravan.visit()
	_list.add_child(_label("Barter", 19, GOLD))
	var trades := Caravan.trades(v)
	for i in trades.size():
		var t := trades[i]
		var left := Caravan.deals_left(v, i)
		_row({t.give: t.n}, {t.get: t.m}, "%d left" % left if left > 0 else "sold out",
			left > 0 and Factory.bag_missing({t.give: t.n}).is_empty(), Caravan.trade.bind(i), "Trade")
	for o in Caravan.open_orders():
		var order := Caravan.order(o)
		_list.add_child(_label("Big order: %s" % order.title, 19, GOLD))
		_row(order.need, order.gives, "last chance" if o < v else "or bring it on day %d" % (Caravan.FIRST_DAY + (v + 1) * Caravan.EVERY),
			Factory.bag_missing(order.need).is_empty(), Caravan.deliver.bind(o), "Deliver")
	if Caravan.next_map() != "":
		_list.add_child(_label("Kito's maps", 19, GOLD))
		_row(Caravan.MAP_PRICE, {}, "a secret place, marked on your world map",
			Factory.bag_missing(Caravan.MAP_PRICE).is_empty(), Caravan.buy_map, "Buy")


func _row(give: Dictionary, gets: Dictionary, note: String, ready: bool, action: Callable, verb: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_list.add_child(row)
	for id: String in give:
		var have := int(Factory.totals.get(id, 0))
		_chip(row, id, "%d/%d %s" % [mini(have, give[id]), give[id], Factory.ITEMS[id].name], OK_COLOR if have >= int(give[id]) else SHORT_COLOR)
	if not gets.is_empty():
		row.add_child(_label("→", 18, INK))
	for id: String in gets:
		_chip(row, id, "%d %s" % [gets[id], Factory.ITEMS[id].name], INK)
	var hint := _label(note, 14, Color(INK, 0.65))
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(hint)
	var button := Button.new()
	button.text = verb
	button.disabled = not ready
	button.custom_minimum_size.x = 84
	button.pressed.connect(func(): action.call())
	row.add_child(button)


func _chip(row: HBoxContainer, id: String, text: String, color: Color) -> void:
	var dot := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Factory.ITEMS[id].color
	style.border_color = INK
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	dot.add_theme_stylebox_override("panel", style)
	dot.custom_minimum_size = Vector2(16, 16)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(dot)
	row.add_child(_label(text, 16, color))


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
