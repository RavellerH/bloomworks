extends CanvasLayer
## The caravan's counter under its striped awning: Zahra beside this visit's barters, the big order
## on a sealed scroll and the map Kito has for sale.

const CLOTH := [Color("b8434f"), Color("2f8f8c")]
const SIZE := Vector2(1180, 760)
const GREETINGS := [
	"Look, touch, haggle. In that order.",
	"The road was kind this time. So are my prices.",
	"Bring me what your workshop makes in its sleep.",
	"The lanterns pulled us here early. They like you.",
]

var player: CharacterBody3D
var _shade: ColorRect
var _trades: VBoxContainer
var _foot: HBoxContainer
var _bark: Label


func _ready() -> void:
	layer = 3
	_shade = ColorRect.new()
	_shade.color = Color(0.16, 0.08, 0.14, 0.6)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.visible = false
	add_child(_shade)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.add_child(centre)
	var card := PanelContainer.new()
	card.custom_minimum_size = SIZE
	var style := UiKit.panel(26.0, 18)
	style.content_margin_top = 78
	card.add_theme_stylebox_override("panel", style)
	centre.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	card.add_child(row)
	row.add_child(_make_zahra())
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	row.add_child(right)
	right.add_child(UiKit.heading("The Lantern Caravan", 29))
	_trades = VBoxContainer.new()
	_trades.add_theme_constant_override("separation", 6)
	right.add_child(_trades)
	_foot = HBoxContainer.new()
	_foot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_foot.add_theme_constant_override("separation", 12)
	right.add_child(_foot)
	var awning := Control.new()
	awning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	awning.draw.connect(_draw_awning.bind(awning))
	awning.top_level = true
	card.add_child(awning)
	card.item_rect_changed.connect(func():
		awning.global_position = card.global_position
		awning.size = card.size
		awning.queue_redraw())
	Caravan.changed.connect(func():
		if _shade.visible:
			if Caravan.here():
				_fill()
			else:
				close())


func _make_zahra() -> Control:
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 250
	side.add_theme_constant_override("separation", 10)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.box(Color("ffdca0"), UiKit.GOLD, 18, 3, 4.0))
	frame.add_child(UiKit.picture(load("res://assets/ui/faces/zahra.png"), 238.0))
	side.add_child(frame)
	for line: Array in [["Zahra Emberlane", 22, UiKit.INK], ["Caravan Leader", 15, UiKit.INK_SOFT]]:
		var l := UiKit.heading(line[0], line[1], line[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		side.add_child(l)
	_bark = UiKit.label("", 24, Color("6b4a3e"))
	_bark.add_theme_font_override("font", UiKit.hand_font())
	_bark.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side.add_child(_bark)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(gap)
	var leave := Button.new()
	leave.text = "Safe travels  (E)"
	leave.custom_minimum_size.y = 46
	leave.pressed.connect(close)
	side.add_child(leave)
	return side


func open() -> void:
	if not Caravan.here():
		return
	_shade.visible = true
	player.controls_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_bark.text = "“%s”" % GREETINGS[Caravan.visit() % GREETINGS.size()]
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
	for box: Control in [_trades, _foot]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	var v := Caravan.visit()
	var trades := Caravan.trades(v)
	for i in trades.size():
		_trades.add_child(_trade(v, i, trades[i]))
	for o in Caravan.open_orders():
		_foot.add_child(_order(v, o))
	if Caravan.open_orders().is_empty():
		_foot.add_child(_card("The big order", "Delivered. The lanterns say thank you."))
	if Caravan.next_map() != "":
		var card := _card("Kito's map", "A secret place, marked on your world map.")
		card.size_flags_horizontal = Control.SIZE_FILL
		card.custom_minimum_size.x = 210
		var column: VBoxContainer = card.get_child(0)
		column.add_child(_price(Caravan.MAP_PRICE))
		column.add_child(_button("Buy", Factory.bag_missing(Caravan.MAP_PRICE).is_empty(), Caravan.buy_map))
		_foot.add_child(card)


func _trade(v: int, i: int, t: Dictionary) -> Control:
	var left := Caravan.deals_left(v, i)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.box(UiKit.TILE, Color("e3cfa6"), 14, 1, 7.0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	var have := int(Factory.totals.get(t.give, 0))
	row.add_child(UiKit.item_tile(t.give, "", 50.0))
	row.add_child(_two_lines(Factory.ITEMS[t.give].name, "%d of %d" % [mini(have, t.n), t.n], UiKit.OK if have >= t.n else UiKit.SHORT))
	var arrow := UiKit.label("⇄", 26, UiKit.GOLD_DEEP)
	arrow.custom_minimum_size.x = 40
	row.add_child(arrow)
	row.add_child(UiKit.item_tile(t.get, "", 50.0))
	row.add_child(_two_lines(Factory.ITEMS[t.get].name, "×%d" % t.m, UiKit.GOLD_DEEP))
	var pips := Control.new()
	pips.custom_minimum_size = Vector2(58, 50)
	pips.tooltip_text = "%d left this visit" % left
	pips.draw.connect(func():
		for k in Caravan.DEALS_EACH:
			pips.draw_circle(Vector2(10 + k * 18, 25), 6.0, UiKit.GOLD if k < left else Color(UiKit.INK, 0.15), true, -1.0, true))
	row.add_child(pips)
	row.add_child(_button("Trade" if left > 0 else "Sold out", left > 0 and have >= t.n, Caravan.trade.bind(i)))
	if left == 0:
		card.modulate.a = 0.6
	return card


func _two_lines(name: String, note: String, color: Color) -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 150
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", -3)
	box.add_child(UiKit.label(name, 16))
	box.add_child(UiKit.label(note, 14, color))
	return box


func _button(text: String, ready: bool, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not ready
	b.custom_minimum_size = Vector2(104, 42)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func(): action.call())
	return b


func _card(title: String, note: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UiKit.box(Color("f9ecd0"), Color("cfa56b"), 10, 2, 12.0))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	card.add_child(column)
	column.add_child(UiKit.heading(title, 19, UiKit.GOLD_DEEP))
	var n := UiKit.label(note, 14, UiKit.INK_SOFT)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(n)
	return card


func _price(need: Dictionary) -> Control:
	var row := HBoxContainer.new()
	for id: String in need:
		var have := int(Factory.totals.get(id, 0))
		row.add_child(UiKit.item_tile(id, "%d/%d" % [mini(have, need[id]), need[id]], 52.0, have < int(need[id])))
	return row


## The order on its scroll: a bar for everything asked, what comes back, and a wax seal to break.
func _order(v: int, o: int) -> Control:
	var order := Caravan.order(o)
	var card := _card(order.title, "Last chance, they leave with it unfilled" if o < v else "Now, or when they come back on day %d" % (Caravan.FIRST_DAY + (v + 1) * Caravan.EVERY))
	var column: VBoxContainer = card.get_child(0)
	for id: String in order.need:
		var have := mini(int(Factory.totals.get(id, 0)), int(order.need[id]))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		column.add_child(row)
		row.add_child(UiKit.picture(UiKit.item_icon(id), 30.0))
		var bar := Control.new()
		bar.custom_minimum_size = Vector2(90, 26)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.tooltip_text = Factory.ITEMS[id].name
		bar.draw.connect(func():
			var full := Rect2(0, 5, bar.size.x, 16)
			var part := float(have) / float(order.need[id])
			bar.draw_style_box(UiKit.box(Color("fffaf0"), Color("cfa56b"), 8, 1, 0.0), full)
			if have > 0:
				bar.draw_style_box(UiKit.box(Color("9fd3a4") if part >= 1.0 else UiKit.HONEY, UiKit.GOLD, 8, 1, 0.0), Rect2(full.position, Vector2(maxf(full.size.x * part, 16.0), 16)))
			bar.draw_string(UiKit.body_font(), Vector2(0, 18), "%d / %d" % [have, order.need[id]], HORIZONTAL_ALIGNMENT_CENTER, bar.size.x, 13, UiKit.INK))
		row.add_child(bar)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	column.add_child(foot)
	foot.add_child(UiKit.label("for", 14, UiKit.INK_SOFT))
	for id: String in order.gives:
		foot.add_child(UiKit.item_tile(id, str(order.gives[id]), 44.0))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	foot.add_child(_button("Deliver", Factory.bag_missing(order.need).is_empty(), Caravan.deliver.bind(o)))
	var seal := Control.new()
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.draw.connect(func():
		var c := Vector2(card.size.x - 30, 20) - Vector2(12, 12)
		for k in 9:
			seal.draw_circle(c + Vector2.from_angle(TAU * k / 9.0) * 11.0, 7.0, CLOTH[0], true, -1.0, true)
		seal.draw_circle(c, 13.0, CLOTH[0].lightened(0.12), true, -1.0, true)
		UiKit.star(seal, c, 9.0, CLOTH[0].darkened(0.25)))
	card.add_child(seal)
	return card


## Striped cloth with a scalloped hem along the top, hung with small lanterns.
func _draw_awning(on: Control) -> void:
	var w := on.size.x + 28.0
	var n := 18
	var step := w / n
	for i in n:
		var x := -14.0 + i * step
		var tint: Color = CLOTH[(i / 2) % 2] if i % 2 == 0 else Color("fff3dc")
		on.draw_circle(Vector2(x + step / 2.0, 44), step / 2.0, tint.darkened(0.12), true, -1.0, true)
		on.draw_circle(Vector2(x + step / 2.0, 42), step / 2.0, tint, true, -1.0, true)
		on.draw_rect(Rect2(x, -14, step + 0.5, 56), tint)
	on.draw_rect(Rect2(-14, 36, w, 5), Color(0.3, 0.1, 0.15, 0.10))
	on.draw_style_box(UiKit.box(UiKit.GOLD, UiKit.GOLD_DEEP, 6, 2, 0.0), Rect2(-20, -20, w + 12, 12))
	for i in range(2, n, 4):
		var c := Vector2(-14.0 + i * step, 72)
		on.draw_line(Vector2(c.x, 44), c - Vector2(0, 10), UiKit.GOLD_DEEP, 1.5, true)
		on.draw_circle(c, 17.0, Color(1.0, 0.82, 0.42, 0.25), true, -1.0, true)
		on.draw_circle(c, 9.0, Color("ffd778"), true, -1.0, true)
		on.draw_circle(c, 5.0, Color("fff4cf"), true, -1.0, true)
		on.draw_rect(Rect2(c.x - 5, c.y - 12, 10, 4), UiKit.GOLD_DEEP)
