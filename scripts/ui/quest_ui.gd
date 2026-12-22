extends CanvasLayer
## Quest board and journal (J, or interact with the guild request board).
## Lists active contracts with live bag progress and lets you accept board requests.

signal page_requested(page: Array)

const INK := Color("5a3d5c")
const OK_COLOR := Color("3f7a4a")
const SHORT_COLOR := Color("b0475e")
const GOLD := Color("b8860b")

var _panel: PanelContainer
var _list: VBoxContainer
var _open := false


func _ready() -> void:
	layer = 3
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.10, 0.08, 0.16, 0.72)
	_panel.add_theme_stylebox_override("panel", bg)
	add_child(_panel)

	var centre := CenterContainer.new()
	_panel.add_child(centre)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(780, 640)
	card.add_theme_stylebox_override("panel", UiKit.panel(24.0, 20))
	centre.add_child(card)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)

	box.add_child(UiKit.heading("Journal and requests", 27))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)

	_panel.visible = false
	Quests.changed.connect(func(): if _open: _fill())
	Factory.storage_changed.connect(func(_t): if _open: _fill())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quest_log"):
		if _open:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
	elif _open and event.is_action_pressed("release_mouse"):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	_open = true
	_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_fill()


func close() -> void:
	_open = false
	_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _fill() -> void:
	for c in _list.get_children():
		c.queue_free()

	var pages := Chapter.pages()
	if not pages.is_empty():
		_list.add_child(UiKit.heading("Moira's journal  (%d of 5 pages found)" % (pages.size() - 1), 20, UiKit.GOLD_DEEP))
		for page: Array in pages:
			var read := Button.new()
			read.text = page[0]
			read.alignment = HORIZONTAL_ALIGNMENT_LEFT
			read.add_theme_font_size_override("font_size", 16)
			read.pressed.connect(func():
				close()
				page_requested.emit(page))
			_list.add_child(read)
	var active := Quests.active()
	_list.add_child(UiKit.heading("Active", 20, UiKit.GOLD_DEEP))
	if active.is_empty():
		_list.add_child(_label("  (nothing yet — accept a request below)", 17, SHORT_COLOR))
	for id in active:
		_list.add_child(_quest_row(id, true))

	var offers := Quests.board_offers()
	_list.add_child(UiKit.heading("Requests", 20, UiKit.GOLD_DEEP))
	if offers.is_empty():
		_list.add_child(_label("  (the board is empty for now)", 17, INK))
	for id in offers:
		_list.add_child(_quest_row(id, false))

	var done := []
	for id in Quests.QUESTS:
		if Quests.is_completed(id):
			done.append(id)
	if not done.is_empty():
		_list.add_child(UiKit.heading("Completed", 20, UiKit.GOLD_DEEP))
		for id in done:
			_list.add_child(_label("  %s — %s" % [Quests.quest(id).title, Quests.npc_name(Quests.quest(id).giver)], 16, OK_COLOR))


func _quest_row(id: String, active: bool) -> PanelContainer:
	var q: Dictionary = Quests.quest(id)
	var row := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = UiKit.TILE
	style.set_corner_radius_all(10)
	style.set_content_margin_all(10)
	row.add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	row.add_child(box)

	var head := HBoxContainer.new()
	box.add_child(head)
	var title := _label("%s   ·   %s" % [q.title, Quests.npc_name(q.giver)], 18, INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", UiKit.heading_font())
	head.add_child(title)
	var tag := "repeatable" if Quests.is_repeatable(id) else str(q.type).replace("_", " ")
	var kind := _label(tag, 14, GOLD)
	kind.autowrap_mode = TextServer.AUTOWRAP_OFF
	head.add_child(kind)

	box.add_child(_label(q.summary, 15, INK))
	var need := Quests.progress_text(id)
	if active:
		if Quests.can_deliver(id):
			box.add_child(_label("Ready: talk to %s  (%s)" % [Quests.npc_name(q.giver), need], 16, OK_COLOR))
		else:
			box.add_child(_label("Needed: %s" % need, 16, SHORT_COLOR))
	else:
		var btn := Button.new()
		btn.text = "Accept  ·  needs %s" % need
		btn.add_theme_font_size_override("font_size", 16)
		btn.pressed.connect(func():
			Quests.accept(id)
			_fill())
		box.add_child(btn)
	return row


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
