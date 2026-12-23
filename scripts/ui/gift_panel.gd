class_name GiftPanel
extends CanvasLayer
## Picks a gift out of the bag during a conversation. What someone thought of a thing before is
## marked on it with a heart.

signal chosen(item: String)
signal closed
signal bouquet       # three flowers, rather

const COLUMNS := 8
const TILE := 74.0
const MARKS := {"loved": Color("e0668f"), "liked": Color("f3b3c6"), "fine": Color("d8cdbd"), "unwanted": Color("8a8298")}
const WORDS := {"loved": "loves it", "liked": "likes it", "fine": "thinks it's nice", "unwanted": "would rather not"}

var _title: Label
var _grid: GridContainer
var _who := ""
var _tie: Button


func _ready() -> void:
	layer = 6
	visible = false
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.offset_bottom = -180
	add_child(centre)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.panel(20.0, 18))
	centre.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	card.add_child(column)
	var head := HBoxContainer.new()
	column.add_child(head)
	_title = UiKit.heading("", 24)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	_tie = Button.new()
	_tie.text = "Tie a bouquet"
	_tie.pressed.connect(func():
		visible = false
		bouquet.emit())
	head.add_child(_tie)
	var back := Button.new()
	back.text = "Not now"
	back.pressed.connect(close)
	head.add_child(back)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(COLUMNS * (TILE + 6.0) + 8.0, 3 * (TILE + 6.0))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_grid)
	column.add_child(UiKit.label("One gift a day. Hearts show what they thought of it before.", 14, UiKit.INK_SOFT))


func open(id: String) -> void:
	_who = id
	_title.text = "A gift for %s" % Town.NPCS[id].name.get_slice(" ", 0)
	_tie.visible = BouquetPanel.enough()
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	for item: String in Factory.ITEMS:
		if int(Factory.totals.get(item, 0)) > 0 and Hearts.is_gift(item):
			_grid.add_child(_tile(item))
	if _grid.get_child_count() == 0:
		_grid.add_child(UiKit.label("Your bag is empty", 16, UiKit.INK_SOFT))
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()


func _tile(item: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(TILE, TILE)
	b.add_theme_stylebox_override("normal", UiKit.box(Color("fffaf0"), Color("d9bf8e"), 11, 2, 4.0))
	b.add_theme_stylebox_override("hover", UiKit.box(UiKit.HONEY, UiKit.GOLD, 11, 2, 4.0))
	var tile := UiKit.picture(UiKit.item_icon(item), TILE - 16.0)
	tile.position = Vector2(8, 6)
	tile.size = Vector2(TILE - 16.0, TILE - 16.0)
	b.add_child(tile)
	var known: bool = item in Hearts.known.get(_who, [])
	var taste := Hearts.taste(_who, item)
	b.tooltip_text = Factory.ITEMS[item].name + (" · " + WORDS[taste] if known else "")
	if known:
		var mark := UiKit.label("♥", 22, MARKS[taste])
		mark.add_theme_color_override("font_outline_color", UiKit.CREAM)
		mark.add_theme_constant_override("outline_size", 6)
		mark.position = Vector2(TILE - 25.0, -3)
		b.add_child(mark)
	b.pressed.connect(func():
		close()
		chosen.emit(item))
	return b


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey:
		return
	if event.is_action_pressed("release_mouse") or event.is_action_pressed("interact"):
		close()
	get_viewport().set_input_as_handled()
