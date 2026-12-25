class_name TownBook
extends CanvasLayer
## The Town Book, open on its stand: on the left page every place in Moonwell and how far it has come, on the
## right the one she's looking at, what the next step is called and what it wants. Township does the sums.

const SIZE := Vector2(1240, 780)
const PAPER := Color("fbf1da")

var player: CharacterBody3D
var _shade: ColorRect
var _rank: Label
var _says: Label
var _bar: Control
var _purse: Label
var _rows := {}
var _picked := "bakery"
var _name: Label
var _steps: VBoxContainer
var _needs: HBoxContainer
var _go: Button
var _plain: CheckButton
var _share: Label


func _ready() -> void:
	layer = 3
	_shade = ColorRect.new()
	_shade.color = Color(0.16, 0.08, 0.20, 0.6)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.visible = false
	add_child(_shade)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.add_child(centre)
	var cover := PanelContainer.new()
	cover.custom_minimum_size = SIZE
	cover.add_theme_stylebox_override("panel", UiKit.box(Color("6b4a86"), UiKit.GOLD, 20, 4, 16.0))
	centre.add_child(cover)
	var pages := HBoxContainer.new()
	pages.add_theme_constant_override("separation", 6)
	cover.add_child(pages)
	pages.add_child(_left())
	pages.add_child(_right())
	Township.changed.connect(func(): if _shade.visible: _fill())


func _page() -> Array:
	var page := PanelContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_stretch_ratio = 1.0
	page.add_theme_stylebox_override("panel", UiKit.box(PAPER, Color("d8bd8a"), 10, 2, 22.0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	page.add_child(box)
	return [page, box]


func _left() -> Control:
	var made := _page()
	var box: VBoxContainer = made[1]
	var top := UiKit.label("The Town of Moonwell, being a", 15, UiKit.INK_SOFT)
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(top)
	_rank = UiKit.heading("", 34, Color("6b4a86"))
	_rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_rank)
	_bar = Control.new()
	_bar.custom_minimum_size.y = 26
	_bar.draw.connect(_draw_bar)
	box.add_child(_bar)
	_says = UiKit.label("", 21, Color("6b4a3e"))
	_says.add_theme_font_override("font", UiKit.hand_font())
	_says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_says.custom_minimum_size.y = 58
	box.add_child(_says)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 7)
	box.add_child(grid)
	for id: String in Township.WORKS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = Township.WORKS[id].name
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(func():
			_picked = id
			Sound.play("tap", -10.0)
			_fill())
		var pips := Control.new()
		pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pips.draw.connect(func(): _pips(pips, Vector2(pips.size.x - 54.0, pips.size.y / 2.0), Township.at(id)))
		b.add_child(pips)
		grid.add_child(b)
		_rows[id] = [b, pips]
	_share = UiKit.label("", 15, UiKit.INK_SOFT)
	_share.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_share)
	return made[0]


func _right() -> Control:
	var made := _page()
	var box: VBoxContainer = made[1]
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	_name = UiKit.heading("", 28)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_name)
	head.add_child(ShopPanel.coin(28.0))
	_purse = UiKit.heading("", 24, UiKit.GOLD_DEEP)
	head.add_child(_purse)
	box.add_child(head)
	_steps = VBoxContainer.new()
	_steps.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_steps.add_theme_constant_override("separation", 10)
	box.add_child(_steps)
	_needs = HBoxContainer.new()
	_needs.alignment = BoxContainer.ALIGNMENT_CENTER
	_needs.custom_minimum_size.y = 74
	_needs.add_theme_constant_override("separation", 10)
	box.add_child(_needs)
	_go = Button.new()
	_go.custom_minimum_size.y = 54
	_go.add_theme_font_size_override("font_size", 19)
	_go.pressed.connect(_put_in)
	box.add_child(_go)
	var foot := HBoxContainer.new()
	_plain = CheckButton.new()
	_plain.text = "Show it as it used to be"
	_plain.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_plain.add_theme_font_size_override("font_size", 15)
	_plain.toggled.connect(func(on: bool): if Township.plain.has(_picked) != on: Township.as_it_was(_picked, on))
	foot.add_child(_plain)
	var shut := Button.new()
	shut.text = "Close the book  (E)"
	shut.custom_minimum_size = Vector2(190, 42)
	shut.pressed.connect(close)
	foot.add_child(shut)
	box.add_child(foot)
	return made[0]


func open() -> void:
	_shade.visible = true
	player.controls_locked = true
	player.velocity = Vector3.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sound.play("page", -7.0)
	_fill()


func close() -> void:
	_shade.visible = false
	player.controls_locked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sound.play("page_back", -9.0)


func _input(event: InputEvent) -> void:
	if _shade.visible and event is InputEventKey:
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			close()
		get_viewport().set_input_as_handled()


## It goes up while she's looking at it: the book shuts itself.
func _put_in() -> void:
	if Township.invest(_picked):
		Sound.play("coin", -6.0)
		close()


func _fill() -> void:
	var r := Township.rank()
	_rank.text = Township.RANKS[r - 1][0]
	_says.text = "“%s”" % Township.RANKS[r - 1][2]
	_purse.text = str(Shops.coins)
	_bar.queue_redraw()
	_share.text = "Every morning the town gives back %d coins%s" % [Township.share(), ", and something from its friends" if not Township.gifts().is_empty() else ""] if Township.share() > 0 else "What you put in, the town gives back, a little every morning"
	for id: String in _rows:
		var on := id == _picked
		for state in ["normal", "hover", "pressed", "focus"]:
			_rows[id][0].add_theme_stylebox_override(state, UiKit.box(UiKit.HONEY if on else Color("fff8e8"), UiKit.GOLD if on else Color("e3cfa6"), 10, 2, 8.0))
		_rows[id][1].queue_redraw()
	var work: Dictionary = Township.WORKS[_picked]
	_name.text = work.name
	for c in _steps.get_children() + _needs.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	var far: int = Township.at(_picked)
	for i in Township.TOP:
		_steps.add_child(_step(work.levels[i], i, far))
	var next: Array = Township.next(_picked)
	var why: String = Township.refusal(_picked)
	if not next.is_empty():
		var price := HBoxContainer.new()
		price.add_child(ShopPanel.coin(30.0))
		price.add_child(UiKit.heading(str(next[2]), 22, UiKit.GOLD_DEEP if Shops.coins >= int(next[2]) else UiKit.SHORT))
		_needs.add_child(price)
		for item: String in next[3]:
			var have := int(Factory.totals.get(item, 0))
			_needs.add_child(UiKit.item_tile(item, "%d/%d" % [mini(have, int(next[3][item])), int(next[3][item])], 62.0, have < int(next[3][item])))
	_go.disabled = why != ""
	_go.text = "Put it in the book" if why == "" else why
	_plain.visible = far > 0
	_plain.set_pressed_no_signal(Township.plain.has(_picked))


func _step(step: Array, i: int, far: int) -> Control:
	var done := i < far
	var coming := i == far
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.box(Color("fff3cf") if done else Color("fffaf0") if coming else Color("f3e8d2"), UiKit.GOLD if done or coming else Color("dccaa6"), 12, 2 if coming else 1, 12.0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	card.add_child(box)
	var row := HBoxContainer.new()
	var title := UiKit.heading(step[0], 20, UiKit.INK if done or coming else Color("a8977e"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	var mark := Control.new()
	mark.custom_minimum_size = Vector2(26, 26)
	mark.draw.connect(func(): UiKit.star(mark, Vector2(13, 13), 11.0, UiKit.GOLD if done else Color("e3d4b4")))
	row.add_child(mark)
	box.add_child(row)
	var text := UiKit.label(step[1] if done or coming else "When we're a %s" % Township.RANKS[Township.NEEDS[i] - 1][0] if Township.rank() < Township.NEEDS[i] else step[1], 21, Color("6b4a3e") if done or coming else Color("a8977e"))
	text.add_theme_font_override("font", UiKit.hand_font())
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(text)
	return card


func _pips(on: Control, at: Vector2, far: int) -> void:
	for i in Township.TOP:
		UiKit.star(on, at + Vector2(i * 18.0, 0), 7.5, UiKit.GOLD if i < far else Color("e3d4b4"))


func _draw_bar() -> void:
	var w := _bar.size.x - 40.0
	var y := _bar.size.y / 2.0
	var r := Township.rank()
	var go: Array = Township.toward()
	var k := 1.0
	if not go.is_empty():
		var from: int = Township.RANKS[r - 1][1]
		k = clampf(float(go[0] - from) / maxf(go[1] - from, 1.0), 0.0, 1.0)
	_bar.draw_style_box(UiKit.box(Color("eadbb8"), Color("d8bd8a"), 8, 1, 0.0), Rect2(20, y - 7, w, 14))
	if k > 0.02:
		_bar.draw_style_box(UiKit.box(Color("e79ab8"), Color("c9749a"), 8, 1, 0.0), Rect2(20, y - 7, w * k, 14))
	UiKit.star(_bar, Vector2(20, y), 12.0, UiKit.GOLD_DEEP)
	UiKit.star(_bar, Vector2(20 + w, y), 12.0, UiKit.GOLD if go.is_empty() else Color("d8c8a4"))
