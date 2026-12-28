class_name ShopPanel
extends CanvasLayer
## A shop's counter: whoever keeps it (or the note they left) on the left, and on the right what is
## for sale and what they'd like to buy. Shops holds the prices; this only shows them.

const SIZE := Vector2(1180, 760)
const COLUMNS := 4

var player: CharacterBody3D
var _shade: ColorRect
var _shop := ""
var _selling := false
var _title: Label
var _purse: Label
var _face: TextureRect
var _name: Label
var _role: Label
var _bark: Label
var _tabs: Array[Button] = []
var _list: VBoxContainer
var _awning: Control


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
	style.content_margin_top = 66
	card.add_theme_stylebox_override("panel", style)
	centre.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	card.add_child(row)
	row.add_child(_make_keeper())
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	row.add_child(right)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	right.add_child(head)
	_title = UiKit.heading("", 29)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	head.add_child(coin(30.0, func() -> bool: return _shop == Shops.WELL))
	_purse = UiKit.heading("", 26, UiKit.GOLD_DEEP)
	head.add_child(_purse)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	right.add_child(tabs)
	for k in 2:
		var b := Button.new()
		b.custom_minimum_size = Vector2(190, 42)
		b.pressed.connect(_show.bind(k == 1))
		tabs.add_child(b)
		_tabs.append(b)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	_awning = Control.new()
	_awning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_awning.draw.connect(_draw_awning)
	_awning.top_level = true
	card.add_child(_awning)
	card.item_rect_changed.connect(func():
		_awning.global_position = card.global_position
		_awning.size = card.size
		_awning.queue_redraw())
	Shops.changed.connect(func(): if _shade.visible: _fill())


func _make_keeper() -> Control:
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 250
	side.add_theme_constant_override("separation", 10)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.box(Color("ffe9c4"), UiKit.GOLD, 18, 3, 4.0))
	_face = UiKit.picture(null, 238.0)
	frame.add_child(_face)
	side.add_child(frame)
	_name = UiKit.heading("", 22)
	_role = UiKit.heading("", 15, UiKit.INK_SOFT)
	for l: Label in [_name, _role]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	leave.text = "Goodbye  (E)"
	leave.custom_minimum_size.y = 46
	leave.pressed.connect(close)
	side.add_child(leave)
	return side


func open(shop: String) -> void:
	_shop = shop
	var about: Dictionary = Shops.LIST[shop]
	var well := shop == Shops.WELL
	var keeper: Dictionary = Town.NPCS.get(about.keeper, {"name": "Very deep", "role": "Older than the workshop"})
	var here := well or Shops.minding(about.keeper) == shop
	_tabs[0].text = "Wish for" if well else "For sale"
	_tabs[1].text = "Throw something in" if well else "Sell from your bag"
	_title.text = about.name
	_face.texture = load("res://assets/ui/faces/%s.png" % about.keeper) if not well else UiKit.tool_icon("wishing_well")
	_face.modulate = Color.WHITE if here else Color(1, 1, 1, 0.35)
	_name.text = keeper.name
	_role.text = keeper.role if here else "Not at the counter. A note says:"
	var note := OddDays.note(about.keeper)
	_bark.text = "“%s”" % (about.says[Town.day() % about.says.size()] if here else (note if note != "" else about.away))
	_shade.visible = true
	player.controls_locked = true
	player.velocity = Vector3.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sound.play("page", -9.0)
	_awning.queue_redraw()
	_purse.get_parent().get_child(1).queue_redraw()
	_show(false)


func close() -> void:
	_shade.visible = false
	player.controls_locked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if _shade.visible and event is InputEventKey:
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			close()
		get_viewport().set_input_as_handled()


func _show(selling: bool) -> void:
	_selling = selling
	for k in 2:
		var on := selling == (k == 1)
		for state in ["normal", "hover", "pressed"]:
			_tabs[k].add_theme_stylebox_override(state, UiKit.box(UiKit.HONEY if on else UiKit.TILE, UiKit.GOLD if on else Color("e3cfa6"), 12, 2, 6.0))
	_fill()


func _fill() -> void:
	_purse.text = str(Shops.purse(_shop))
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	if _selling:
		_fill_wanted()
		return
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_list.add_child(grid)
	var offers: Array = Shops.LIST[_shop].sells
	for i in offers.size():
		grid.add_child(_offer(offers[i], i))


## What a ware looks like, what it's called and what it does for you.
static func describe(offer: Array) -> Array:
	var id: String = offer[0].substr(offer[0].find(":") + 1)
	match offer[0].get_slice(":", 0):
		"item":
			return [UiKit.item_icon(id), Factory.ITEMS[id].name, "For your bag" if Factory.ITEMS[id].kind != "treat" else "A treat, to give somebody"]
		"decor":
			return [UiKit.tool_icon(id), Decor.ITEMS[id].name, "Seeds. Up in a day" if Decor.ITEMS[id].has("grows") else "Pattern for the build catalog"]
		"wear":
			return [UiKit._icon("wear_" + id.replace(":", "_")), Wardrobe.SLOTS[id.get_slice(":", 0)][1][id.get_slice(":", 1)][0], "For the wardrobe"]
		"look":
			return [UiKit._icon("look_" + id), Wardrobe.LOOKS[id.to_int()][0], "A whole look, for the wardrobe"]
		"dyes":
			return [null, Shops.DYES[id][0], Shops.DYES[id][1]]
		"map":
			return [null, "A keeper's map", "Marks something hidden on your world map"]
	return [null, Shops.SERVICES[id][0], Shops.SERVICES[id][1]]


func _offer(offer: Array, i: int) -> Control:
	var what := describe(offer)
	var no := Shops.refusal(offer, _shop)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(198, 214)
	card.add_theme_stylebox_override("panel", UiKit.box(UiKit.TILE, UiKit.GOLD if no == "Yours" else Color("e3cfa6"), 14, 2, 8.0))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	card.add_child(column)
	var picture: Control = UiKit.picture(what[0], 84.0) if what[0] else _drawn(offer[0], 84.0)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(picture)
	for line: Array in [[what[1] + ("  ×%d" % offer[2] if int(offer[2]) > 1 else ""), 16, UiKit.INK, 0], [what[2], 13, UiKit.INK_SOFT, 36]]:
		var l := UiKit.label(line[0], line[1], line[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.y = line[3]
		l.add_theme_constant_override("line_spacing", -3)
		column.add_child(l)
	var b := Button.new()
	b.size_flags_vertical = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
	b.custom_minimum_size.y = 38
	b.disabled = no != ""
	b.pressed.connect(func(): Shops.buy(_shop, i))
	column.add_child(b)
	if no in ["Yours", "None left"]:
		b.text = no
	else:
		var price := HBoxContainer.new()
		price.alignment = BoxContainer.ALIGNMENT_CENTER
		price.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		price.mouse_filter = Control.MOUSE_FILTER_IGNORE
		price.add_child(coin(22.0, func() -> bool: return _shop == Shops.WELL))
		price.add_child(UiKit.label(str(offer[1]), 17, UiKit.SHORT if no != "" else UiKit.INK))
		b.add_child(price)
	return card


## Things without a model of their own: colours in a box, a rolled map, a cup, a bed.
func _drawn(ware: String, size: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(size, size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(_draw_ware.bind(c, ware, size / 84.0))
	return c


func _draw_ware(c: Control, ware: String, u: float) -> void:
	match ware:
		"dyes:sunset", "dyes:lagoon", "dyes:aurora":
			var shades: Array = Wardrobe.RARE_DYES[ware.get_slice(":", 1)]
			c.draw_style_box(UiKit.box(Color("b98552"), Color("8a5a3c"), 10, 3, 0.0), Rect2(4 * u, 12 * u, 76 * u, 62 * u))
			for k in shades.size():
				var at := Vector2(20 + (k % 4) * 15 + (7 if k > 3 else 0), 31 + (k / 4) * 24) * u
				c.draw_circle(at, 9.5 * u, Color("5a3a28"), true, -1.0, true)
				c.draw_circle(at, 8.0 * u, Color(shades[k]), true, -1.0, true)
		"map:secret":
			c.draw_style_box(UiKit.box(Color("f3dfb2"), Color("b98a4a"), 4, 2, 0.0), Rect2(12 * u, 14 * u, 60 * u, 56 * u))
			for x: float in [9.0, 67.0]:
				c.draw_style_box(UiKit.box(Color("e6c98c"), Color("b98a4a"), 5, 2, 0.0), Rect2(x * u, 9 * u, 9 * u, 66 * u))
			for k in 6:
				var a := Vector2(24 + k * 6.2, 58 - 26 * sin(k * 0.45)) * u
				c.draw_line(a, a + Vector2(3.4, -2.0) * u, Color("8a5a3c"), 2.5 * u, true)
			UiKit.star(c, Vector2(59, 30) * u, 8.0 * u, UiKit.SHORT)
		"serve:cocoa":
			c.draw_arc(Vector2(63, 48) * u, 10.0 * u, -PI / 2.0, PI / 2.0, 20, Color("5f9a92"), 5.0 * u, true)
			c.draw_style_box(UiKit.box(Color("7fc0b6"), Color("5f9a92"), 12, 2, 0.0), Rect2(20 * u, 30 * u, 42 * u, 40 * u))
			c.draw_style_box(UiKit.box(Color("6b4030"), Color("5f9a92"), 6, 2, 0.0), Rect2(20 * u, 27 * u, 42 * u, 11 * u))
			for x: float in [33.0, 46.0]:
				c.draw_style_box(UiKit.box(Color("fff6ea"), Color("fff6ea"), 3, 0, 0.0), Rect2((x - 4) * u, 26 * u, 8 * u, 7 * u))
				c.draw_polyline(PackedVector2Array([Vector2(x, 21) * u, Vector2(x + 4, 16) * u, Vector2(x - 1, 11) * u, Vector2(x + 3, 5) * u]), Color(UiKit.INK_SOFT, 0.5), 2.5 * u, true)
		"serve:bed":
			c.draw_style_box(UiKit.box(Color("a9744f"), Color("8a5a3c"), 6, 2, 0.0), Rect2(8 * u, 24 * u, 10 * u, 48 * u))
			c.draw_style_box(UiKit.box(Color("a9744f"), Color("8a5a3c"), 5, 2, 0.0), Rect2(68 * u, 44 * u, 8 * u, 28 * u))
			c.draw_style_box(UiKit.box(Color("fff6ea"), Color("d9c4a0"), 8, 2, 0.0), Rect2(18 * u, 40 * u, 22 * u, 14 * u))
			c.draw_style_box(UiKit.box(Color("b8a3e3"), Color("8f7bc9"), 7, 2, 0.0), Rect2(18 * u, 50 * u, 50 * u, 16 * u))
			c.draw_circle(Vector2(56, 20) * u, 11.0 * u, UiKit.GOLD, true, -1.0, true)
			c.draw_circle(Vector2(61, 17) * u, 9.5 * u, UiKit.TILE, true, -1.0, true)


func _fill_wanted() -> void:
	var pedlar := _shop in [Shops.PEDLAR, Shops.WELL]
	var wanted: Array = Shops.LIST[_shop].buys if not pedlar else Factory.ITEMS.keys().filter(func(id): return Shops.buys(_shop, id) and int(Factory.totals.get(id, 0)) > 0)
	var note := UiKit.label("The first %d of a thing fetch the full price each day. After that, half." % Shops.FRESH if not wanted.is_empty() else "Your bag is empty. Bring anything at all.", 14, UiKit.INK_SOFT)
	if _shop == Shops.WELL:
		note.text = "%d of %d toward the next wish" % [Shops.thrown, Shops.next_wish()] + ("" if not wanted.is_empty() else ". Your bag is empty")
	_list.add_child(note)
	if _shop == Shops.WELL:
		var bar := ProgressBar.new()
		bar.max_value = Shops.next_wish()
		bar.value = Shops.thrown
		bar.show_percentage = false
		bar.custom_minimum_size.y = 14
		bar.add_theme_stylebox_override("background", UiKit.box(UiKit.LILAC_SOFT, UiKit.LILAC, 7, 1, 0.0))
		bar.add_theme_stylebox_override("fill", UiKit.box(UiKit.HONEY, UiKit.GOLD, 7, 1, 0.0))
		_list.add_child(bar)
	wanted = wanted.duplicate()
	wanted.sort_custom(func(a, b): return int(Factory.totals.get(a, 0)) > 0 and int(Factory.totals.get(b, 0)) == 0)
	for id: String in wanted:
		_list.add_child(_wanted(id))


func _wanted(id: String) -> Control:
	var have := int(Factory.totals.get(id, 0))
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.box(UiKit.TILE, Color("e3cfa6"), 14, 1, 7.0))
	card.modulate.a = 1.0 if have > 0 else 0.55
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	row.add_child(UiKit.item_tile(id, "", 52.0))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", -3)
	words.add_child(UiKit.label(Factory.ITEMS[id].name, 17))
	words.add_child(UiKit.label("%d in your bag" % have if have > 0 else "None in your bag", 14, UiKit.INK_SOFT))
	row.add_child(words)
	if _shop != Shops.WELL:
		row.add_child(coin(22.0))
	var each := UiKit.label(("%d each" if _shop != Shops.WELL else "worth %d") % Shops.price(_shop, id), 17, UiKit.GOLD_DEEP if Shops.fresh_left(_shop, id) > 0 else UiKit.INK_SOFT)
	each.custom_minimum_size.x = 76
	row.add_child(each)
	for n: int in [1, 10]:
		row.add_child(_sell_button(id, ("Sell %d" if _shop != Shops.WELL else "Throw %d") % n, n, have))
	row.add_child(_sell_button(id, "All", have, have))
	return card


func _sell_button(id: String, text: String, n: int, have: int) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = have < maxi(n, 1)
	if not b.disabled:
		b.tooltip_text = "Brings %d" % Shops.value(_shop, id, n)
	b.custom_minimum_size = Vector2(88, 42)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func(): Shops.sell(_shop, id, n))
	return b


## A Moonwell coin: a gold round with the moon cut into it.
static func coin(size: float, star := Callable()) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(size, size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.draw.connect(func():
		var mid := Vector2(size, size) / 2.0
		if star.is_valid() and star.call():   # a wish instead
			UiKit.star(c, mid + Vector2(0, size * 0.03), size * 0.52, UiKit.GOLD_DEEP)
			UiKit.star(c, mid + Vector2(0, size * 0.03), size * 0.40, Color("ffe58f"))
			return
		c.draw_circle(mid, size * 0.48, UiKit.GOLD_DEEP, true, -1.0, true)
		c.draw_circle(mid, size * 0.42, Color("ffd56b"), true, -1.0, true)
		c.draw_circle(mid, size * 0.27, UiKit.GOLD_DEEP, true, -1.0, true)
		c.draw_circle(mid + Vector2(size * 0.11, -size * 0.06), size * 0.23, Color("ffd56b"), true, -1.0, true))
	return c


## A scalloped shop awning in the shop's own colour.
func _draw_awning() -> void:
	if _shop == "":
		return
	var cloth := Color(Shops.LIST[_shop].cloth)
	var w := _awning.size.x + 28.0
	var n := 18
	var step := w / n
	for i in n:
		var x := -14.0 + i * step
		var tint := cloth if i % 2 == 0 else Color("fff3dc")
		_awning.draw_circle(Vector2(x + step / 2.0, 26), step / 2.0, tint.darkened(0.12), true, -1.0, true)
		_awning.draw_circle(Vector2(x + step / 2.0, 24), step / 2.0, tint, true, -1.0, true)
		_awning.draw_rect(Rect2(x, -14, step + 0.5, 38), tint)
	_awning.draw_style_box(UiKit.box(UiKit.GOLD, UiKit.GOLD_DEEP, 6, 2, 0.0), Rect2(-20, -20, w + 12, 12))
