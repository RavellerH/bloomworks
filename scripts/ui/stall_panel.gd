class_name StallPanel
extends CanvasLayer
## The stall from her side of it: six trays, what's in her bag to put in them, and the box.

const SIZE := Vector2(1120, 740)

var player: CharacterBody3D
var _shade: ColorRect
var _face: TextureRect
var _role: Label
var _slip: Label
var _trays: GridContainer
var _sum: Label
var _money: Label
var _take: Button
var _list: VBoxContainer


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
	card.add_theme_stylebox_override("panel", UiKit.panel(26.0, 18))
	centre.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	card.add_child(row)
	row.add_child(_make_courier())
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	row.add_child(right)
	right.add_child(UiKit.heading("The stall by the gate", 29))
	_trays = GridContainer.new()
	_trays.columns = 6
	_trays.add_theme_constant_override("h_separation", 10)
	right.add_child(_trays)
	_sum = UiKit.label("", 16, UiKit.INK_SOFT)
	right.add_child(_sum)
	right.add_child(UiKit.heading("From your bag", 20, UiKit.GOLD_DEEP))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	Stall.changed.connect(func(): if _shade.visible: _fill())


func _make_courier() -> Control:
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 250
	side.add_theme_constant_override("separation", 10)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.box(Color("dfe6f6"), UiKit.GOLD, 18, 3, 4.0))
	_face = UiKit.picture(load("res://assets/ui/faces/pell.png"), 238.0)
	frame.add_child(_face)
	side.add_child(frame)
	var name := UiKit.heading("Alder Pell", 22)
	_role = UiKit.heading("", 15, UiKit.INK_SOFT)
	_slip = UiKit.label("", 23, Color("6b4a3e"))
	_slip.add_theme_font_override("font", UiKit.hand_font())
	for l: Label in [name, _role, _slip]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		side.add_child(l)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(gap)
	var money := HBoxContainer.new()
	money.alignment = BoxContainer.ALIGNMENT_CENTER
	money.add_theme_constant_override("separation", 8)
	money.add_child(ShopPanel.coin(28.0))
	_money = UiKit.heading("", 22, UiKit.GOLD_DEEP)
	money.add_child(_money)
	side.add_child(money)
	_take = _button("Take it out of the box", func():
		if Stall.empty_box() > 0:
			Sound.play("coin", -6.0))
	side.add_child(_take)
	side.add_child(_button("That's all  (E)", close))
	return side


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(88, 44)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(action)
	return b


func open() -> void:
	_shade.visible = true
	player.controls_locked = true
	player.velocity = Vector3.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sound.play("page", -9.0)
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
	for box: Control in [_trays, _list]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	var here := Stall.waiting()
	_face.modulate = Color.WHITE if here else Color(1, 1, 1, 0.4)
	_role.text = "Courier to Aurelune" if here else "Courier. He comes by late every afternoon"
	_slip.text = "“%s”" % Stall.slip if Stall.slip != "" else "Put out what you can spare. He takes it over to Aurelune, and leaves what it fetched in the box."
	_money.text = str(Stall.box)
	_take.disabled = Stall.box == 0
	for i in Stall.TRAYS:
		_trays.add_child(_tray(i))
	_sum.text = "It will fetch %d coins. It can wait here as long as you like" % Stall.worth() if Stall.on_it() > 0 else "Nothing out today, and that's quite all right"
	var have: Array = Factory.ITEMS.keys().filter(func(id: String) -> bool: return Stall.takes(id) and int(Factory.totals.get(id, 0)) > 0)
	have.sort_custom(func(a: String, b: String) -> bool: return Shops.WORTH[a] > Shops.WORTH[b])
	if have.is_empty():
		_list.add_child(UiKit.label("Your bag has nothing in it that he'd carry", 15, UiKit.INK_SOFT))
	for id: String in have:
		_list.add_child(_from_bag(id))


func _tray(i: int) -> Control:
	var tray: Array = Stall.shelf[i]
	var b := Button.new()
	b.custom_minimum_size = Vector2(116, 116)
	b.disabled = tray.is_empty()
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, UiKit.box(UiKit.HONEY if state == "hover" else UiKit.TILE, Color("cfa56b"), 14, 2, 6.0))
	if tray.is_empty():
		return b
	b.tooltip_text = "%s. Click to put it back in your bag" % Factory.ITEMS[tray[0]].name
	b.pressed.connect(func(): Stall.take_back(i))
	var pic := UiKit.picture(UiKit.item_icon(tray[0]), 78.0)
	pic.position = Vector2(19, 8)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	var n := UiKit.label("%d" % tray[1], 18)
	n.position = Vector2(0, 86)
	n.size = Vector2(116, 24)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(n)
	return b


func _from_bag(id: String) -> Control:
	var have := int(Factory.totals.get(id, 0))
	var room := Stall.room_for(id)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.box(UiKit.TILE, Color("e3cfa6"), 14, 1, 7.0))
	card.modulate.a = 1.0 if room > 0 else 0.55
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	row.add_child(UiKit.item_tile(id, "", 52.0))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", -3)
	words.add_child(UiKit.label(Factory.ITEMS[id].name, 17))
	words.add_child(UiKit.label("%d in your bag" % have, 14, UiKit.INK_SOFT))
	row.add_child(words)
	row.add_child(ShopPanel.coin(22.0))
	var each := UiKit.label("%d each" % Shops.WORTH[id], 17, UiKit.GOLD_DEEP)
	each.custom_minimum_size.x = 76
	row.add_child(each)
	for n: int in [1, 6, Stall.A_TRAY]:
		var b := _button("Put %d" % n if n < Stall.A_TRAY else "A trayful", func():
			if Stall.put(id, n) > 0:
				Sound.play("place", -10.0))
		b.disabled = room <= 0 or (have < n and n < Stall.A_TRAY)
		row.add_child(b)
	return card
