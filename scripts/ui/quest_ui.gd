extends CanvasLayer
## Moira's journal (J), an open book with three bookmarks: the story and her pages, the requests
## (the guild board opens it here), and the townsfolk.

const BOOK := Vector2(1240, 740)
const PAGE := Vector2(524, 640)
const LEFT := Vector2(55, 50)
const RIGHT := Vector2(661, 50)
const LEATHER := Color("5b3f78")
const PAPER := Color("fbf0d9")
const SEPIA := Color("6b4a3e")
const ROSE := Color("e0668f")
const TABS := [["Story", Color("f0a3bb")], ["Requests", Color("c9b6ff")], ["People", Color("a9dcc3")], ["Creatures", Color("a9c8f0")], ["Scrapbook", Color("f3cf8e")], ["Things", Color("f2b48f")], ["Firsts", Color("e8a0a0")]]
## What is drawn under each of Moira's pages.
const SKETCHES := {"journal_found": "mountain", "page_1": "gate", "page_2": "forge", "page_3": "tree", "page_4": "lighthouse", "page_5": "cups", "letter_found": "egg"}

var player: Node
var build: Node
var _panel: Control
var _book: Control
var _left: VBoxContainer
var _right: VBoxContainer
var _marks: Array[Button] = []
var _open := false
var _tab := 0
var _page := "journal_found"
var _who := ""
var _counts := ""
var _kind := "hushcap"
var _thing := ""              # what the page about things is open at
var _seek := ""
var hands: HandMagic
var moments: Moments
var _moment := ""             # which seal lies open
var _turn: PageTurn
var _half: Control            # what there is of the book while its cover is still coming open
var _paper: Control
var _shade: ColorRect
var _moving: Tween
var _leaf_no := 0            # which leaf of the scrapbook
var _kept := ""              # what lies open on its right: "photo|file", "letter|n" or "flower|item"


func _ready() -> void:
	layer = 3
	_panel = Control.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.visible = false
	add_child(_panel)
	var shade := ColorRect.new()
	shade.color = Color(0.2, 0.12, 0.25, 0.6)
	_shade = shade
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(shade)
	_book = Control.new()
	_book.size = BOOK
	_book.pivot_offset = BOOK / 2.0
	_panel.add_child(_book)
	for i in TABS.size():
		_marks.append(_bookmark(i))
	var paper := Control.new()
	paper.size = BOOK
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.draw.connect(_draw_book.bind(paper))
	_paper = paper
	_half = Control.new()
	_half.clip_contents = true
	_half.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book.add_child(_half)
	_half.add_child(paper)
	_uncover(0.0)
	_left = _column(LEFT)
	_right = _column(RIGHT)
	var close_button := Button.new()
	close_button.text = "Close  (J)"
	close_button.position = Vector2(BOOK.x - 124, BOOK.y + 8)
	close_button.pressed.connect(close)
	_book.add_child(close_button)
	_turn = PageTurn.new()
	_turn.cover = LEATHER
	_book.add_child(_turn)
	_turn.landed.connect(_on_landed)
	UiKit.look_up = look_up
	Quests.changed.connect(func(): if _open: _fill())
	Chapter.changed.connect(func(): if _open: _fill())
	Gloomlings.changed.connect(func(): if _open and _tab == 3: _fill())
	Fishing.changed.connect(func(): if _open and _tab == 3: _fill())


## Opens it to make something by magic: at what somebody wants, if she can.
func making() -> void:
	for id: String in Quests.wanted_items():
		if HandMagic.can(id):
			_thing = id
			break
	open(5)


## Opens the book at one thing: what it is, what goes into it, and where that grows.
func look_up(item: String) -> void:
	_thing = item
	if _open:
		turn_to(5)


func _column(at: Vector2) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.position = at
	c.size = PAGE
	c.add_theme_constant_override("separation", 10)
	_book.add_child(c)
	return c


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quest_log"):
		if _open:
			close()
		else:
			open(_tab)
		get_viewport().set_input_as_handled()
	elif _open and event.is_action_pressed("release_mouse"):
		close()
		get_viewport().set_input_as_handled()


func open(tab := 1) -> void:
	if _open or build.menu_open or player.controls_locked:
		return
	_open = true
	_panel.visible = true
	build.menu_open = true
	player.controls_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var room := _panel.get_viewport_rect().size
	_book.position = (room - BOOK) / 2.0 + Vector2(44, 0)
	_book.scale = Vector2.ONE * minf(1.0, minf(room.x / (BOOK.x + 200.0), room.y / (BOOK.y + 90.0)))
	_tab = tab
	for b in _marks:
		b.queue_redraw()
	_fill()
	_come_open()


## Up it comes, shut, and the cover goes over.
func _come_open() -> void:
	if _moving:
		_moving.kill()
	_panel.modulate.a = 1.0
	_turn.stop()
	_uncover(0.0)
	_left.modulate.a = 1.0
	_right.modulate.a = 1.0
	for b in _marks:
		b.modulate.a = 1.0
	if _still():
		return
	var there := _book.position
	_uncover(1.0)
	_left.modulate.a = 0.0
	for b in _marks:
		b.modulate.a = 0.0
	_book.position = there + Vector2(-BOOK.x * 0.25 * _book.scale.x, 120)
	_panel.modulate.a = 0.0
	_moving = create_tween().set_parallel()
	_moving.tween_property(_panel, "modulate:a", 1.0, 0.18)
	_moving.tween_property(_book, "position:y", there.y, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_moving.tween_property(_book, "position:x", there.x, 0.62).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_turn.turn(null, 1.0, 0.68)
	Sound.play("page", -10.0)
	_ink(_right, 0.42)


## With no window there's nobody to see the paper move.
func _still() -> bool:
	return DisplayServer.get_name() == "headless"


## 1: only the right half of the book is there, the left is still under the table. 0: all of it.
func _uncover(shut: float) -> void:
	var from := lerpf(-40.0, BOOK.x / 2.0, shut)
	_half.position = Vector2(from, -40)
	_half.size = Vector2(BOOK.x + 40.0 - from, BOOK.y + 120.0)
	_paper.position = -_half.position


func _on_landed() -> void:
	_uncover(0.0)
	for i in _marks.size():
		if _marks[i].modulate.a < 1.0:
			var to := _marks[i].position.x
			_marks[i].position.x = -40.0
			var tw := _marks[i].create_tween().set_parallel()
			tw.tween_property(_marks[i], "modulate:a", 1.0, 0.16).set_delay(i * 0.03)
			tw.tween_property(_marks[i], "position:x", -112.0, 0.30).set_delay(i * 0.03).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for side: Control in [_left, _right]:
		if side.modulate.a < 1.0:
			side.create_tween().tween_property(side, "modulate:a", 1.0, 0.2)
			_ink(side, 0.0)


## What is written by hand writes itself in.
func _ink(side: Control, wait: float) -> void:
	if _still():
		return
	for l: Label in side.find_children("*", "Label", true, false):
		if l.has_meta("hand"):
			l.visible_ratio = 0.0
			l.create_tween().tween_property(l, "visible_ratio", 1.0, clampf(l.text.length() / 240.0, 0.2, 1.3)).set_delay(wait)
			wait += 0.10


## Goes from one opening of the book to another: `change` puts the new one there.
func _leaf_over(way: float, change: Callable) -> void:
	if _still() or _turn.turning():
		change.call()
		return
	var pixels := get_viewport().get_final_transform() * _book.get_global_transform_with_canvas()
	var area := Rect2i((pixels * Rect2(Vector2.ZERO, BOOK)).abs())
	var seen := get_viewport().get_texture().get_image()
	var picture := Image.create_empty(area.size.x, area.size.y, false, seen.get_format())
	picture.blit_rect(seen, area, Vector2i.ZERO)
	change.call()
	_turn.turn(ImageTexture.create_from_image(picture), way)
	Sound.play("page" if way > 0.0 else "page_back", -9.0)
	var to: Control = _left if way > 0.0 else _right
	to.modulate.a = 0.0
	_ink(_right if way > 0.0 else _left, 0.12)


func close() -> void:
	if not _open:
		return
	_open = false
	_turn.stop()
	if _moving:
		_moving.kill()
	if _still():
		_panel.visible = false
	else:
		_moving = create_tween().set_parallel()
		_moving.tween_property(_panel, "modulate:a", 0.0, 0.16)
		_moving.tween_property(_book, "position:y", _book.position.y + 70.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_moving.chain().tween_callback(_panel.hide)
		Sound.play("page_back", -12.0)
	build.menu_open = false
	player.controls_locked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func turn_to(tab: int) -> void:
	if tab == _tab:
		_fill()
		return
	_leaf_over(1.0 if tab > _tab else -1.0, func():
		_tab = tab
		for b in _marks:
			b.queue_redraw()
		_fill())


func _process(_delta: float) -> void:
	if _open and _tab == 1 and _bag_counts() != _counts:
		_fill()


func _bag_counts() -> String:
	return "|".join(Quests.QUESTS.keys().map(func(id): return Quests.progress_text(id)))


func _fill() -> void:
	for side in [_left, _right]:
		for c in side.get_children():
			side.remove_child(c)
			c.queue_free()
	match _tab:
		0: _fill_story()
		1: _fill_requests()
		2: _fill_people()
		3: _fill_creatures()
		4: _fill_scrapbook()
		5: _fill_things()
		6: _fill_firsts()


func _title(side: VBoxContainer, text: String, note := "") -> void:
	var t := UiKit.heading(text, 29, SEPIA)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side.add_child(t)
	if note != "":
		var n := UiKit.label(note, 15, UiKit.INK_SOFT)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		side.add_child(n)
	var line := Control.new()
	line.custom_minimum_size.y = 14
	line.draw.connect(func():
		var c := line.size / 2.0
		for s: float in [-1.0, 1.0]:
			line.draw_line(c + Vector2(s * 14, 0), c + Vector2(s * 170, 0), UiKit.GOLD, 1.5, true)
		UiKit.star(line, c, 7.0, UiKit.GOLD))
	side.add_child(line)


func _words(text: String, size := 16, color := UiKit.INK) -> Label:
	var l := UiKit.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _spring(side: Container) -> void:
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(gap)


# ---- Firsts ----

func _fill_firsts() -> void:
	_title(_left, "Firsts", "They keep themselves. There's nothing to hurry for")
	_left.add_child(_so_far())
	var shown := Moments.ALL.keys().filter(func(id: String) -> bool: return Moments.has(id) or Moments.ALL[id][4] != "")
	if _moment == "" or not (_moment in shown or _moment == "all" or _moment.begins_with("old:")):
		var got := StoryState.moments.keys()
		_moment = got[-1] if not got.is_empty() else shown[0]
	if moments and not moments.fresh.is_empty():
		_moment = moments.fresh[-1]
	var list := _scroll(_left)
	var wait := 0.75
	for g in Moments.GROUPS.size():
		list.add_child(UiKit.heading(Moments.GROUPS[g][0], 19, SEPIA))
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 4)
		row.add_theme_constant_override("v_separation", 4)
		list.add_child(row)
		for id: String in shown:
			if Moments.ALL[id][0] != g:
				continue
			var b := _pick(id, 68.0)
			var seal := Moments.seal(id, 60.0)
			seal.position = Vector2(4, 4)
			b.add_child(seal)
			row.add_child(b)
			if moments and id in moments.fresh and not _still():
				seal.modulate.a = 0.0
				b.create_tween().tween_callback(Moments.press.bind(seal)).set_delay(wait)
				wait += 0.28
	list.add_child(UiKit.heading("Very old things", 19, SEPIA))
	var shelf := HFlowContainer.new()
	shelf.add_theme_constant_override("h_separation", 4)
	shelf.add_theme_constant_override("v_separation", 4)
	list.add_child(shelf)
	for thing: String in OldThings.ALL:
		var b := _pick("old:" + thing, 68.0)
		var got := OldThings.got(thing)
		var icon := UiKit.picture(UiKit._icon("old_" + thing), 54.0)
		icon.position = Vector2(7, 7)
		icon.modulate = Color.WHITE if got else Color(0.25, 0.18, 0.24, 0.0)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(icon)
		b.draw.connect(func():
			if not got:
				b.draw_circle(Vector2(34, 34), 13.0, Color(0.96, 0.80, 0.55, 0.20), true, -1.0, true)
				b.draw_circle(Vector2(34, 34), 4.0, Color(0.93, 0.72, 0.42, 0.55), true, -1.0, true))
		shelf.add_child(b)
	if moments:
		moments.fresh.clear()
	_fill_moment()


## A place on the left that opens what it is about on the right.
func _pick(id: String, size: float) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(size, size)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.draw.connect(func():
		if id == _moment or b.is_hovered():
			b.draw_circle(b.size / 2.0, size * 0.49, Color(UiKit.GOLD, 0.34 if id == _moment else 0.16), true, -1.0, true))
	b.pressed.connect(_look_at.bind(id))
	return b


func _look_at(id: String) -> void:
	_moment = id
	for other in _left.find_children("*", "Button", true, false):
		other.queue_redraw()
	for c in _right.get_children():
		_right.remove_child(c)
		c.queue_free()
	_fill_moment()
	_ink(_right, 0.0)


## How much of everything there is to find she has found.
func _so_far() -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 34)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var much := Moments.percent()
	b.draw.connect(func():
		var bar := Rect2(14, 11, b.size.x - 100, 12)
		b.draw_style_box(UiKit.box(Color(SEPIA, 0.16), Color(UiKit.GOLD, 0.9 if b.is_hovered() or _moment == "all" else 0.5), 6, 1, 0.0), bar)
		if much > 0:
			b.draw_style_box(UiKit.box(UiKit.GOLD, UiKit.GOLD_DEEP, 6, 1, 0.0), Rect2(bar.position, Vector2(maxf(bar.size.x * much / 100.0, 12.0), bar.size.y)))
		b.draw_string(UiKit.heading_font(), Vector2(b.size.x - 74, 24), "%d%%" % much, HORIZONTAL_ALIGNMENT_LEFT, 70, 21, SEPIA))
	b.pressed.connect(_look_at.bind("all"))
	return b


func _fill_all() -> void:
	_title(_right, "What there is to find", "%d%% of it so far" % Moments.percent())
	for row: Array in Moments.found():
		var line := HBoxContainer.new()
		line.custom_minimum_size.y = 40
		_right.add_child(line)
		line.add_child(_words(row[0], 18))
		var many := UiKit.label("%d of %d" % [row[1], row[2]], 18, UiKit.GOLD_DEEP if row[1] >= row[2] else UiKit.INK_SOFT)
		line.add_child(many)
	_right.add_child(_hand("Nobody's waiting for the rest of it. It'll lie there until I happen to come by.", 25, HORIZONTAL_ALIGNMENT_CENTER))


func _fill_old(id: String) -> void:
	var about: Array = OldThings.ALL[id]
	var got := OldThings.got(id)
	var whole := OldThings.whole(about[0])
	if not got:
		_title(_right, "Something very old", Biomes.LIST[about[2]].name)
		_right.add_child(_hand("There's a bit of light left somewhere over there. Hardly any. One would have to be nearly on top of it, or be there after dark.", 27, HORIZONTAL_ALIGNMENT_CENTER))
		return
	var picture := UiKit.picture(UiKit._icon("old_" + id), 120.0 if whole else 190.0)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_right.add_child(picture)
	_title(_right, about[1], Biomes.LIST[about[2]].name)
	_right.add_child(_hand(about[3], 22 if whole else 27, HORIZONTAL_ALIGNMENT_CENTER))
	if whole:
		_right.add_child(UiKit.heading(OldThings.WHO[about[0]].name, 20, UiKit.GOLD_DEEP))
		_right.add_child(_hand(OldThings.WHO[about[0]].note, 20))
	else:
		_right.add_child(_hand("It was somebody's.", 27, HORIZONTAL_ALIGNMENT_CENTER))


func _fill_moment() -> void:
	if _moment == "all":
		_fill_all()
		return
	if _moment.begins_with("old:"):
		_fill_old(_moment.trim_prefix("old:"))
		return
	var about: Array = Moments.ALL[_moment]
	var got := Moments.has(_moment)
	var gap := Control.new()
	gap.custom_minimum_size.y = 34
	_right.add_child(gap)
	var seal := Moments.seal(_moment, 210.0)
	seal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_right.add_child(seal)
	if got:
		_title(_right, about[1], "Day %d" % Moments.day_of(_moment) if Moments.day_of(_moment) > 0 else "Some while ago")
	else:
		_title(_right, "Not yet")
	_right.add_child(_hand(about[3] if got else about[4], 28, HORIZONTAL_ALIGNMENT_CENTER))


# ---- Things ----

const FAR_THINGS := ["stormglass", "copperbloom", "moonsilver", "echo_crystal", "hearthgem"]


## Whether she could know about it yet: what the story keeps back has no name here until she has held it.
func _known(item: String) -> bool:
	return Factory.totals.has(item) or not (item in FAR_THINGS or Factory.ITEMS[item].kind in ["key", "keepsake"])


func _fill_things() -> void:
	var wanted := Quests.wanted_items()
	if _thing == "":
		_thing = wanted[0] if not wanted.is_empty() else "moonpetal"
	_title(_left, "Things", "Click one to see where it comes from")
	var field := LineEdit.new()
	field.placeholder_text = "Look for a thing, or a place"
	field.text = _seek
	field.clear_button_enabled = true
	_left.add_child(field)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_left.add_child(scroll)
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pages.add_theme_constant_override("separation", 8)
	scroll.add_child(pages)
	var fill := func():
		for c in pages.get_children():
			c.queue_free()
		var groups := {"Wanted now": [], "Gathered": [], "Made": [], "Bought and found": []}
		for id: String in Factory.ITEMS:
			if not _known(id) or (_seek != "" and not _seek.to_lower() in (Factory.ITEMS[id].name + " " + UiKit.how_to_get(id)).to_lower()):
				continue
			groups["Wanted now" if id in wanted else "Made" if Factory.recipe_for(id) != "" else "Bought and found" if Factory.ITEMS[id].kind in ["treat", "keepsake"] or id == "moon_pearl" else "Gathered"].append(id)
		for name: String in groups:
			if groups[name].is_empty():
				continue
			pages.add_child(UiKit.heading(name, 19, SEPIA))
			var grid := HFlowContainer.new()
			grid.add_theme_constant_override("h_separation", 6)
			grid.add_theme_constant_override("v_separation", 6)
			pages.add_child(grid)
			for id: String in groups[name]:
				var have := int(Factory.totals.get(id, 0))
				var tile := UiKit.item_tile(id, str(have) if have > 0 else "", 54.0)
				tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				if id == _thing:
					tile.add_theme_stylebox_override("panel", UiKit.box(UiKit.HONEY, UiKit.GOLD, 9, 2, 3.0))
				grid.add_child(tile)
	fill.call()
	field.text_changed.connect(func(text: String):
		_seek = text
		fill.call())
	_fill_thing()


func _fill_thing() -> void:
	var item: Dictionary = Factory.ITEMS[_thing]
	var have := int(Factory.totals.get(_thing, 0))
	_title(_right, item.name, "%d in your bag" % have if have > 0 else "None in your bag")
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	_right.add_child(top)
	top.add_child(UiKit.picture(UiKit.item_icon(_thing), 92.0))
	var about := VBoxContainer.new()
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	about.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(about)
	about.add_child(_words(UiKit.how_to_get(_thing), 17))
	if UiKit.sold_at(_thing) != "" and item.kind != "treat":
		about.add_child(_words("Or buy it: %s" % UiKit.sold_at(_thing), 15, UiKit.GOLD_DEEP))
	var fetch: Array[String] = Quests.raw_of(_thing).filter(func(id: String) -> bool: return id in Factory.source_nodes.values())
	if not fetch.is_empty():
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 8)
		row.add_theme_constant_override("v_separation", 6)
		_right.add_child(row)
		for id in fetch:
			var b := Button.new()
			b.text = "Show me the way" if id == _thing else "Show me the way to %s" % Factory.ITEMS[id].name
			b.pressed.connect(func():
				Quests.looking_for = id
				close())
			row.add_child(b)
	if Factory.recipe_for(_thing) != "":
		var magic := HBoxContainer.new()
		magic.add_theme_constant_override("separation", 8)
		_right.add_child(magic)
		var no := HandMagic.why_not(_thing)
		if no != "":
			magic.add_child(_words(no, 15, UiKit.INK_SOFT))
		else:
			var each := int(Factory.RECIPES[Factory.recipe_for(_thing)]["out"][_thing])
			for times: int in [1, HandMagic.MOST]:
				var b := Button.new()
				b.text = "Make %s by magic" % ("it" if each == 1 else str(each)) if times == 1 else "Make %d" % (each * times)
				b.disabled = not HandMagic.can(_thing, times) or hands.busy()
				b.pressed.connect(func():
					close()
					hands.begin(_thing, times))
				magic.add_child(b)
			if not HandMagic.can(_thing):
				magic.add_child(_words("There isn't enough in your bag yet", 15, UiKit.INK_SOFT))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_right.add_child(scroll)
	var rest := VBoxContainer.new()
	rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rest.add_theme_constant_override("separation", 5)
	scroll.add_child(rest)
	if Factory.recipe_for(_thing) != "":
		rest.add_child(UiKit.heading("What goes into it", 19, SEPIA))
		_grow(rest, _thing, 1, 0, [])
	for id: String in Factory.RECIPES:      # and the other ways there are of making it
		if Factory.RECIPES[id]["out"].has(_thing) and id != Factory.recipe_for(_thing) and Factory.recipe_for(_thing) != "":
			rest.add_child(_words("Or:  %s,  in %s" % [FactoryView.inputs_text(Factory.RECIPES[id]["in"]), UiKit.a_machine(Factory.RECIPES[id].machine)], 15, UiKit.INK_SOFT))
	var uses := HFlowContainer.new()
	for id: String in Factory.RECIPES:
		var recipe: Dictionary = Factory.RECIPES[id]
		var out: String = recipe["out"].keys()[0]
		if recipe["in"].has(_thing) and _known(out) and not uses.get_children().any(func(c: Node) -> bool: return c.get_meta("item") == out):
			var tile := UiKit.item_tile(out, "", 46.0)
			tile.set_meta("item", out)
			uses.add_child(tile)
	if uses.get_child_count() > 0:
		rest.add_child(UiKit.heading("What it's good for", 19, SEPIA))
		rest.add_child(uses)
	else:
		uses.free()


## One thing and, under it, whatever it is made from, all the way down to what grows.
func _grow(into: Container, item: String, count: int, deep: int, above: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	into.add_child(row)
	var gap := Control.new()
	gap.custom_minimum_size.x = deep * 30
	row.add_child(gap)
	var have := int(Factory.totals.get(item, 0))
	row.add_child(UiKit.item_tile(item, "%d/%d" % [have, count], 44.0, have < count))
	var how := Factory.recipe_for(item)
	var where: String = "in %s" % UiKit.a_machine(Factory.RECIPES[how].machine) if how != "" else UiKit.how_to_get(item).trim_prefix(Factory.ITEMS[item].name + " ")
	var words := _words("%s,  %s" % [Factory.ITEMS[item].name, where], 15, UiKit.INK if deep == 0 or have < count else UiKit.INK_SOFT)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	if how == "" or deep > 4 or item in above:
		return
	var batches := ceili(float(count) / int(Factory.RECIPES[how]["out"][item]))
	for id: String in Factory.RECIPES[how]["in"]:
		_grow(into, id, int(Factory.RECIPES[how]["in"][id]) * batches, deep + 1, above + [item])


# ---- Story ----

func _fill_story() -> void:
	var chapter := Chapter.chapter()
	var told := Chapter.current().is_empty() and StoryState.has_flag("chapter_8")
	if told:
		_title(_left, "Other stories in Moonwell", "Hers is told. These are for whenever you like")
	else:
		_title(_left, Chapter.title(), Chapter.CHAPTERS[chapter].name)
	if not StoryState.has_flag("pim_delivery_done"):
		_step(Quests.next_objective().trim_prefix("Objective: "), false)
	elif not told:
		for step: Dictionary in Chapter.STEPS.filter(func(s): return s.get("chapter", 0) == chapter):
			if StoryState.has_flag(step.done):
				_step(step.goal, true)
			else:
				_step(Chapter.goal(), false)
				break
	for id: String in StoryLines.MEETINGS if not told else {}:
		if not Stories.waiting(id).is_empty():
			_step(Stories.waiting(id).goal, false)
	if told:
		_others()
	else:
		_spring(_left)
	if StoryState.has_flag("diary_1"):
		var blue := HBoxContainer.new()
		blue.alignment = BoxContainer.ALIGNMENT_CENTER
		blue.add_theme_constant_override("separation", 8)
		_left.add_child(blue)
		for i in range(1, 8):
			blue.add_child(_leaf("diary_%d" % i, str(i), Color("cfe0ff")))
		var notebook := UiKit.label("%d of 7 pages of the blue notebook" % Finds.count("diary_page", true), 14, UiKit.INK_SOFT)
		notebook.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_left.add_child(notebook)
	if not StoryState.has_flag("journal_found") and not _page.begins_with("diary"):
		_page = "me"
	if _page == "me":
		_right.add_child(_hand("What I'm wondering", 34, HORIZONTAL_ALIGNMENT_CENTER))
		var paper := ScrollContainer.new()
		paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
		paper.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_right.add_child(paper)
		var sheet := VBoxContainer.new()
		sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sheet.add_theme_constant_override("separation", 8)
		paper.add_child(sheet)
		var open: Array = [Wonders.CHAPTERS[chapter]] if Wonders.question() != "" else []
		for id: String in Quests.active():
			if Quests.QUESTS[id].has("clues") and Wonders.QUESTS.has(id):
				open.insert(0 if id == Quests.followed else open.size(), Wonders.QUESTS[id])
		if StoryState.has_flag("calling:first"):
			open.append(Wonders.CALLING)
		for wonder: Dictionary in open:      # what she's wondering first, and what she's sure of after
			_wonder(sheet, wonder)
		sheet.add_child(_hand("For certain", 27))
		sheet.add_child(_hand(StoryState.address("\n\n".join(Before.notes())), 21))
		if not Chapter.current().is_empty():
			sheet.add_child(_hand("I still don't know", 27))
			sheet.add_child(_hand(Chapter.OPEN[chapter][0], 21))
			sheet.add_child(_hand("Who might", 27))
			sheet.add_child(_hand(Chapter.OPEN[chapter][1], 21))
	if StoryState.has_flag("journal_found"):
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 12)
		_left.add_child(row)
		row.add_child(_leaf("me", "✎"))
		for i in 6:
			row.add_child(_leaf("journal_found" if i == 0 else "page_%d" % i, "M" if i == 0 else str(i)))
		row.add_child(_leaf("letter_found", "♥"))
		var found := range(1, 6).filter(func(i): return StoryState.has_flag("page_%d" % i)).size()
		var count := UiKit.label("%d of 5 pages found" % found, 14, UiKit.INK_SOFT)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_left.add_child(count)
	if _page == "me":
		return
	var page: Array = Chapter.PAGES[_page].map(StoryState.address)
	_right.add_child(_hand(page[0], 36, HORIZONTAL_ALIGNMENT_CENTER))
	_right.add_child(_hand(page[1], 23))
	_right.add_child(GivingPlan.pencil(_page, 124.0))
	var sketch := Control.new()
	sketch.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sketch.draw.connect(_draw_sketch.bind(sketch, SKETCHES.get(_page, "")))
	_right.add_child(sketch)


## The stories that aren't Moira's: the ones begun, the people to go and talk to, and what the rest wait for.
func _others() -> void:
	var list := _scroll(_left)
	var begun := Quests.active().filter(func(id: String) -> bool: return Quests.QUESTS[id].type != "main" and not Quests.is_repeatable(id))
	if not begun.is_empty():
		list.add_child(UiKit.heading("Begun", 18, UiKit.GOLD_DEEP))
	for id: String in begun:
		var ready := Quests.can_deliver(id)
		var way := func():
			Quests.followed = id
			close()
		_story_row(list, Quests.QUESTS[id].giver, Quests.QUESTS[id].title, "%s is waiting to hear" % Onward.first_name(Quests.QUESTS[id].giver) if ready else Quests.progress_text(id), way)
	var open := Onward.ready()
	if not open.is_empty():
		list.add_child(UiKit.heading("Somebody to talk to", 18, UiKit.GOLD_DEEP))
	for story in open:
		var way := func():
			Quests.followed = ""
			Onward.picked = story.id
			close()
		_story_row(list, story.who, story.say, "Now %s" % Town.whereabouts(story.who), way)
	_not_yet(list)


func _not_yet(list: VBoxContainer) -> void:
	var rest := Onward.later()
	if rest.is_empty():
		return
	list.add_child(UiKit.heading("Not yet", 18, UiKit.GOLD_DEEP))
	for story in rest:
		_story_row(list, story.who, "", story.say)


func _story_row(list: VBoxContainer, who: String, head: String, words: String, way := Callable()) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	list.add_child(row)
	row.add_child(_face(who, 46.0 if way.is_valid() else 34.0))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	if head != "":
		text.add_child(_words(head, 17))
	text.add_child(_words(words, 14, UiKit.INK_SOFT))
	if way.is_valid():
		var show := Button.new()
		show.text = "Show me"
		show.add_theme_font_size_override("font_size", 13)
		show.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		show.pressed.connect(way)
		row.add_child(show)


func _wonder(into: VBoxContainer, wonder: Dictionary) -> void:
	into.add_child(_hand(wonder.ask, 27))
	var thoughts := Wonders.thoughts(wonder)
	for i in thoughts.size():
		var line := _hand("–  " + StoryState.address(thoughts[i]), 21)
		line.modulate.a = 1.0 if i == thoughts.size() - 1 else 0.72      # the last one is what it hangs on now
		into.add_child(line)
	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	into.add_child(gap)


func _hand(text: String, size: int, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := _words(text, size, SEPIA)
	l.add_theme_font_override("font", UiKit.hand_font())
	l.add_theme_constant_override("line_spacing", -3)
	l.horizontal_alignment = align
	l.set_meta("hand", true)
	return l


func _step(text: String, done: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var mark := Control.new()
	mark.custom_minimum_size = Vector2(24, 24)
	mark.draw.connect(func():
		if done:
			mark.draw_polyline(PackedVector2Array([Vector2(5, 13), Vector2(10, 18), Vector2(20, 6)]), UiKit.OK, 2.6, true)
		else:
			UiKit.star(mark, Vector2(12, 12), 11.0, ROSE))
	row.add_child(mark)
	row.add_child(_words(text, 15 if done else 17, UiKit.INK_SOFT if done else UiKit.INK))
	_left.add_child(row)


## One sheet in the row of Moira's pages: a torn blank until it is found.
func _leaf(flag: String, mark: String, paper := Color("fffaf0")) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(54, 70)
	var found := flag == "me" or (StoryState.has_flag(flag) and Chapter.PAGES.has(flag))
	b.disabled = not found
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.draw.connect(func():
		var lift := Vector2(0, -4) if flag == _page else Vector2.ZERO
		var shape := PackedVector2Array([Vector2(2, 4), Vector2(12, 2), Vector2(24, 5), Vector2(38, 2), Vector2(52, 4), Vector2(50, 36), Vector2(52, 68), Vector2(2, 68), Vector2(4, 34)])
		for i in shape.size():
			shape[i] += lift
		b.draw_colored_polygon(shape, (UiKit.HONEY if flag == _page else paper) if found else Color(SEPIA, 0.12))
		shape.append(shape[0])
		b.draw_polyline(shape, UiKit.GOLD if found else Color(SEPIA, 0.35), 1.5, true)
		b.draw_string(UiKit.hand_font(), Vector2(2, 45) + lift, mark, HORIZONTAL_ALIGNMENT_CENTER, 50, 30, SEPIA if found else Color(SEPIA, 0.35)))
	b.pressed.connect(func():
		_page = flag
		_fill()
		_ink(_right, 0.0))
	return b


func _draw_sketch(on: Control, kind: String) -> void:
	var ink := Color(SEPIA, 0.75)
	var c := Vector2(on.size.x / 2.0, on.size.y - 12.0)
	var k := clampf(on.size.y / 120.0, 0.4, 1.1)
	var line := func(points: Array, width := 1.8) -> void:
		var out := PackedVector2Array()
		for p: Vector2 in points:
			out.append(c + p * k)
		on.draw_polyline(out, ink, width, true)
	if kind == "mountain":
		line.call([Vector2(-150, 0), Vector2(-96, -52), Vector2(-80, -44), Vector2(-28, -102), Vector2(-8, -82), Vector2(6, -90), Vector2(52, -40), Vector2(70, -56), Vector2(140, 0)], 2.4)
		line.call([Vector2(-50, -78), Vector2(-38, -70), Vector2(-28, -80), Vector2(-16, -68), Vector2(-4, -78)])
		for i in 7:
			line.call([Vector2(-20 + i * 9, -66 + i * 7), Vector2(-34 + i * 11, -44 + i * 6)], 1.1)
		for x: float in [-104.0, -92.0, -80.0]:
			line.call([Vector2(x, -10), Vector2(x + 5, -18), Vector2(x - 3, -27), Vector2(x + 4, -36)], 1.4)
		for x: float in [-112.0, -92.0, -72.0]:
			on.draw_arc(c + Vector2(x, -4) * k, 5.0 * k, 0.0, TAU, 16, ink, 1.6, true)
	elif kind == "gate":
		for r: float in [46.0, 36.0]:
			on.draw_arc(c + Vector2(0, -50) * k, r * k, PI, TAU, 32, ink, 2.0, true)
			line.call([Vector2(-r, -50), Vector2(-r, 0)], 2.0)
			line.call([Vector2(r, -50), Vector2(r, 0)], 2.0)
		on.draw_arc(c + Vector2(0, -44) * k, 15.0 * k, 0.7, 5.5, 24, ink, 2.0, true)
		on.draw_arc(c + Vector2(7, -48) * k, 12.0 * k, 1.2, 5.0, 24, ink, 1.6, true)
		for i in 5:
			line.call([Vector2(-60 - i * 8, -4 - i * 2), Vector2(-52 - i * 8, 0)], 1.2)
			line.call([Vector2(56 + i * 8, 0), Vector2(62 + i * 8, -5 + i)], 1.2)
	elif kind == "forge":
		line.call([Vector2(-62, 0), Vector2(-58, -40), Vector2(-40, -66), Vector2(-14, -78), Vector2(14, -78), Vector2(40, -66), Vector2(58, -40), Vector2(62, 0), Vector2(-62, 0)], 2.4)
		line.call([Vector2(14, -78), Vector2(16, -104), Vector2(32, -104), Vector2(32, -70)], 2.0)
		on.draw_arc(c + Vector2(0, -26) * k, 20.0 * k, PI, TAU, 24, ink, 2.0, true)
		line.call([Vector2(-20, -26), Vector2(-20, 0)], 2.0)
		line.call([Vector2(20, -26), Vector2(20, 0)], 2.0)
		line.call([Vector2(-8, 0), Vector2(-10, -14), Vector2(-2, -10), Vector2(0, -28), Vector2(6, -12), Vector2(10, -16), Vector2(8, 0)], 1.4)
		for x: float in [-116.0, -88.0, 88.0, 116.0]:
			line.call([Vector2(x - 8, -26), Vector2(x - 5, -40), Vector2(x + 5, -40), Vector2(x + 8, -26), Vector2(x - 8, -26)], 1.6)
			line.call([Vector2(x, -40), Vector2(x, -52)], 1.2)
			line.call([Vector2(x - 3, -4), Vector2(x + 2, -10), Vector2(x - 2, -17)], 1.2)
	elif kind == "tree":
		line.call([Vector2(-34, 0), Vector2(-14, -14), Vector2(-11, -44), Vector2(-26, -62)], 2.2)
		line.call([Vector2(34, 0), Vector2(14, -14), Vector2(11, -44), Vector2(26, -62)], 2.2)
		line.call([Vector2(-10, -46), Vector2(0, -60), Vector2(10, -46)], 1.6)
		for puff: Array in [[-44, -70, 18], [-20, -90, 21], [14, -92, 21], [42, -72, 18], [0, -72, 14]]:
			on.draw_arc(c + Vector2(puff[0], puff[1]) * k, puff[2] * k, PI * 0.85, TAU * 1.08, 20, ink, 2.0, true)
		on.draw_arc(c + Vector2(0, -12) * k, 7.0 * k, PI, TAU, 14, ink, 1.8, true)
		line.call([Vector2(-7, -12), Vector2(-7, 0)], 1.8)
		line.call([Vector2(7, -12), Vector2(7, 0)], 1.8)
		line.call([Vector2(-34, 0), Vector2(-70, 4), Vector2(-104, -2), Vector2(-140, 3)], 1.6)
		line.call([Vector2(88, 0), Vector2(84, -34), Vector2(94, -42), Vector2(104, -34), Vector2(101, 0), Vector2(88, 0)], 2.0)
		on.draw_arc(c + Vector2(94, -27) * k, 4.0 * k, 0.0, TAU, 14, ink, 1.6, true)
	elif kind == "lighthouse":
		line.call([Vector2(-16, 0), Vector2(-9, -66), Vector2(9, -66), Vector2(16, 0)], 2.4)
		for y: float in [-16.0, -34.0, -51.0]:
			var w := 16.0 + y * 0.106
			line.call([Vector2(-w, y), Vector2(w, y)], 1.6)
		line.call([Vector2(-14, -66), Vector2(14, -66)], 2.2)
		line.call([Vector2(-7, -66), Vector2(-7, -80), Vector2(0, -90), Vector2(7, -80), Vector2(7, -66)], 2.0)
		for s: float in [-1.0, 1.0]:
			line.call([Vector2(s * 10, -76), Vector2(s * 70, -92)], 1.2)
			line.call([Vector2(s * 10, -73), Vector2(s * 74, -70)], 1.2)
		UiKit.star(on, c + Vector2(-96, -84) * k, 9.0 * k, ink)
		for i in 9:
			on.draw_arc(c + Vector2(48 + (i % 3) * 14, -22 + (i / 3) * 10) * k, 3.2 * k, 0.0, TAU, 12, ink, 1.4, true)
		line.call([Vector2(-150, 2), Vector2(-120, -3), Vector2(-90, 3), Vector2(-60, -2), Vector2(-24, 2)], 1.4)
	elif kind == "egg":
		var shell := []
		for i in 33:
			var a := TAU * i / 32.0
			shell.append(Vector2(sin(a) * (27.0 - 5.0 * cos(a)), -46.0 - cos(a) * 36.0))
		line.call(shell, 2.4)
		for spot: Array in [[-10, -62, 4], [9, -52, 5], [-6, -36, 5], [11, -30, 3], [2, -70, 3]]:
			on.draw_arc(c + Vector2(spot[0], spot[1]) * k, spot[2] * k, 0.0, TAU, 14, ink, 1.4, true)
		for i in 9:
			line.call([Vector2(-52 + i * 5, -14 + i), Vector2(-20 + i * 7, -2 - i % 3), Vector2(18 + i * 4, -12 + i % 4)], 1.2)
		line.call([Vector2(74, 0), Vector2(96, -46), Vector2(118, 0), Vector2(74, 0)], 2.0)
		line.call([Vector2(96, -46), Vector2(92, 0)], 1.2)
		for s: float in [-1.0, 0.0, 1.0]:
			line.call([Vector2(s * 16 - 4, -92), Vector2(s * 22 - 6, -104)], 1.6)
	elif kind == "cups":
		for cup: Array in [[-84.0, 30.0, 62.0, 0.5], [0.0, 18.0, 36.0, 0.0], [84.0, 30.0, 62.0, 0.5]]:
			var w: float = cup[1]
			var h: float = cup[2]
			line.call([Vector2(cup[0] - w, -h), Vector2(cup[0] - w * 0.72, 0), Vector2(cup[0] + w * 0.72, 0), Vector2(cup[0] + w, -h)], 2.2)
			var rim := []
			for i in 25:
				rim.append(Vector2(cup[0] + cos(TAU * i / 24.0) * w, -h + sin(TAU * i / 24.0) * w * 0.2))
			line.call(rim, 1.8)
			if cup[3] > 0.0:
				line.call([Vector2(cup[0] - w * 0.84, -h * 0.5), Vector2(cup[0] - w * 0.3, -h * 0.5 + 3), Vector2(cup[0] + w * 0.3, -h * 0.5 - 2), Vector2(cup[0] + w * 0.84, -h * 0.5)], 1.4)
		line.call([Vector2(-44, -76), Vector2(-20, -92), Vector2(20, -92), Vector2(44, -76)], 1.4)
	elif kind == "dragon":
		line.call([Vector2(-150, -4), Vector2(-120, -22), Vector2(-88, -46), Vector2(-44, -64), Vector2(2, -66), Vector2(44, -52), Vector2(74, -40)], 2.4)
		for i in 9:
			var x := -92.0 + i * 15.0
			var y := -44.0 - 21.0 * sin((i + 0.6) / 9.0 * PI)
			line.call([Vector2(x, y), Vector2(x - 7, y * 0.6), Vector2(x - 5, y * 0.25), Vector2(x + 2, -2)], 1.4)
		line.call([Vector2(74, -40), Vector2(84, -54), Vector2(100, -52), Vector2(128, -34), Vector2(126, -26), Vector2(98, -26), Vector2(80, -30), Vector2(74, -40)], 2.2)
		line.call([Vector2(86, -54), Vector2(74, -68), Vector2(66, -70)], 1.8)
		on.draw_arc(c + Vector2(98, -42) * k, 2.6 * k, 0.0, TAU, 12, ink, 1.6, true)
		UiKit.star(on, c + Vector2(-26, -30) * k, 8.0 * k, Color("d9a441"))
	# A moonpetal pressed between the leaves, held by a strip of paper tape.
	on.draw_set_transform(Vector2(on.size.x - 58.0, on.size.y - 46.0), -0.35)
	on.draw_texture_rect(UiKit.item_icon("moonpetal"), Rect2(-46, -46, 92, 92), false, Color(0.94, 0.84, 0.86, 0.85))
	on.draw_rect(Rect2(-26, 12, 52, 13), Color(1.0, 0.93, 0.72, 0.8))
	on.draw_set_transform(Vector2.ZERO)


# ---- Requests ----

func _fill_requests() -> void:
	_counts = _bag_counts()
	_title(_left, "In hand")
	var mine := _scroll(_left)
	var active := Quests.active()
	if active.is_empty():
		mine.add_child(_words("Nothing promised to anyone. Pick a request from the board.", 16, UiKit.INK_SOFT))
	for id in active:
		mine.add_child(_note(id, true))
	var done := Quests.QUESTS.keys().filter(func(id): return Quests.is_completed(id))
	if not done.is_empty():
		mine.add_child(UiKit.heading("Finished", 18, UiKit.GOLD_DEEP))
		for id in done:
			mine.add_child(_words("✓  %s, for %s" % [Quests.quest(id).title, Quests.npc_name(Quests.quest(id).giver)], 15, UiKit.OK))
	_title(_right, "The guild board")
	var board := _scroll(_right)
	var offers := Quests.board_offers()
	if offers.is_empty():
		board.add_child(_words("The board is empty for now.", 16, UiKit.INK_SOFT))
	for id in offers:
		board.add_child(_note(id, false))
	_not_yet(board)


func _scroll(side: VBoxContainer) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(s)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	s.add_child(list)
	return list


## A request as a pinned note: who asks, what for, and what the bag already holds of it.
func _note(id: String, active: bool) -> PanelContainer:
	var q: Dictionary = Quests.quest(id)
	var ready := active and Quests.can_deliver(id)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.box(Color("fffaf0"), UiKit.OK if ready else Color("e3cfa6"), 10, 2 if ready else 1, 10.0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	row.add_child(_face(q.giver, 78.0))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 3)
	row.add_child(text)
	var head := HBoxContainer.new()
	text.add_child(head)
	var title := UiKit.heading(q.title, 19)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UiKit.label("repeatable" if Quests.is_repeatable(id) else String(q.type).replace("_", " "), 13, UiKit.GOLD_DEEP))
	text.add_child(_words(q.summary, 14))
	if Wonders.about(id) != "":
		var known := Wonders.thoughts(Wonders.QUESTS.get(id, Wonders.CHAPTERS[0]))
		text.add_child(_hand(Wonders.about(id) if known.is_empty() or not active else StoryState.address(known[-1]), 20))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	text.add_child(foot)
	var parts: Dictionary = Quests.need_of(id) if active else q.get("parts", q.need)
	for item: String in parts:
		var have := int(Factory.totals.get(item, 0))
		foot.add_child(UiKit.item_tile(item, "%d/%d" % [have, parts[item]], 48.0, have < int(parts[item])))
	if active:
		var where := _words(("Go and see %s, %s" if q.need.is_empty() else "Take it to %s, %s") % [Quests.npc_name(q.giver).get_slice(" ", 0), Town.whereabouts(q.giver)] if ready else (Quests.clue(id) if q.has("clues") or q.has("parts") else "Still gathering"), 14, UiKit.OK if ready else UiKit.INK_SOFT)
		where.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		foot.add_child(where)
		if Quests.followed != id:
			var way := Button.new()
			way.text = "Show me the way" if ready else "Keep in view"
			way.add_theme_font_size_override("font_size", 13)
			way.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			way.pressed.connect(func():
				Quests.followed = id
				close())
			foot.add_child(way)
	else:
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(gap)
		var accept := Button.new()
		accept.text = "Accept"
		accept.custom_minimum_size.x = 104
		accept.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		accept.pressed.connect(func(): Quests.accept(id))
		foot.add_child(accept)
	return card


# ---- People ----

func _met(id: String) -> bool:
	return Town.friendship.get(id, 0) > 0


func _face(id: String, size: float) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.box(UiKit.LILAC_SOFT, UiKit.GOLD, 12, 2, 2.0))
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(UiKit.picture(load("res://assets/ui/faces/%s.png" % id), size))
	return frame


func _fill_people() -> void:
	var known := Town.NPCS.keys().filter(_met)
	_title(_left, "Townsfolk", "%d of %d met" % [known.size(), Town.NPCS.size()])
	if _who == "" and not known.is_empty():
		_who = known[0]
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	_left.add_child(grid)
	for id: String in Town.NPCS:
		grid.add_child(_person(id))
	if _who == "":
		_title(_right, "No one yet")
		_right.add_child(_words("Walk into town and say hello. People you meet are written down here.", 16, UiKit.INK_SOFT))
		return
	var npc: Dictionary = Town.NPCS[_who]
	var points := int(Town.friendship.get(_who, 0))
	var bond: String = {"courting": "  ·  your sweetheart", "married": "  ·  your spouse"}.get(Hearts.stage(_who), "")
	_title(_right, npc.name, npc.role + bond)
	var top := CenterContainer.new()
	top.add_child(_face(_who, 168.0))
	_right.add_child(top)
	_centred("♥".repeat(points) + "♡".repeat(Town.MAX_FRIENDSHIP - points), 25, ROSE)
	if npc.get("caravan", false) and not Caravan.here():
		_centred("On the road with the Lantern Caravan. Back on day %d." % Caravan.next_day(), 16, UiKit.INK)
		return
	_centred("Now %s" % Town.whereabouts(_who), 17, UiKit.INK)
	if not Stories.waiting(_who).is_empty():
		_centred(Stories.waiting(_who).goal, 15, ROSE)
	if _who == "odile" and Wishes.open_now() != "":
		_centred("Would like to see you as “%s”" % Wishes.open_now(), 15, ROSE)
	var marker := Quests.npc_marker(_who)
	if marker != "":
		_centred("Has something to say to you" if marker == "!" else "Has something to ask you", 15, ROSE)
	var given: Array = Hearts.known.get(_who, [])
	if not given.is_empty():
		var gifts := HBoxContainer.new()
		gifts.alignment = BoxContainer.ALIGNMENT_CENTER
		gifts.add_theme_constant_override("separation", 5)
		_right.add_child(gifts)
		given = given.duplicate()
		var order := ["loved", "liked", "fine", "unwanted"]
		given.sort_custom(func(a, b): return order.find(Hearts.taste(_who, a)) < order.find(Hearts.taste(_who, b)))
		for item: String in given.slice(0, 9):
			var tile := UiKit.item_tile(item, "♥", 46.0)
			var mark: Label = tile.get_child(1)
			mark.add_theme_color_override("font_color", GiftPanel.MARKS[Hearts.taste(_who, item)])
			mark.add_theme_font_size_override("font_size", 17)
			tile.tooltip_text = Factory.ITEMS[item].name + " · " + GiftPanel.WORDS[Hearts.taste(_who, item)]
			gifts.add_child(tile)
	_right.add_child(UiKit.heading("A usual day", 18, UiKit.GOLD_DEEP))
	var day := GridContainer.new()
	day.columns = 2
	day.add_theme_constant_override("h_separation", 20)
	day.add_theme_constant_override("v_separation", 0)
	_right.add_child(day)
	for entry: Array in npc.schedule:
		day.add_child(UiKit.label("%02d:00" % entry[0], 14, UiKit.GOLD_DEEP))
		day.add_child(UiKit.label(Town.place_name("yours:0" if Hearts.stage(_who) == "married" and entry[1].begins_with("inside:") else entry[1]), 14))


	if bond != "":
		_spring(_right)
		var part := Button.new()
		part.text = "Go back to being friends"
		part.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		part.add_theme_font_size_override("font_size", 13)
		part.pressed.connect(func():
			if part.text.begins_with("Go"):
				part.text = "Are you sure? Press again"
			else:
				Hearts.part(_who)
				_fill())
		_right.add_child(part)


func _centred(text: String, size: int, color: Color) -> void:
	var l := _words(text, size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_right.add_child(l)


# ---- Scrapbook ----

const TO_A_PAGE := 6


func _fill_scrapbook() -> void:
	var photos: Array = Memories.photos.duplicate()
	photos.reverse()
	var leaves := maxi(ceili(photos.size() / float(TO_A_PAGE)), 1)
	_leaf_no = clampi(_leaf_no, 0, leaves - 1)
	_title(_left, "Scrapbook", "%d picture%s" % [photos.size(), "" if photos.size() == 1 else "s"] if not photos.is_empty() else "K takes a photograph")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 10)
	_left.add_child(grid)
	for photo: Dictionary in photos.slice(_leaf_no * TO_A_PAGE, (_leaf_no + 1) * TO_A_PAGE):
		grid.add_child(_print(photo))
	_spring(_left)
	if leaves > 1:
		var turn := HBoxContainer.new()
		turn.alignment = BoxContainer.ALIGNMENT_CENTER
		turn.add_theme_constant_override("separation", 14)
		_left.add_child(turn)
		for step: int in [-1, 1]:
			var b := Button.new()
			b.text = "Newer" if step < 0 else "Older"
			b.disabled = _leaf_no + step < 0 or _leaf_no + step >= leaves
			b.add_theme_font_size_override("font_size", 14)
			b.pressed.connect(func():
				_leaf_over(step, func():
					_leaf_no += step
					_fill()))
			turn.add_child(b)
			if step < 0:
				turn.add_child(UiKit.label("%d of %d" % [_leaf_no + 1, leaves], 14, UiKit.INK_SOFT))
	var tucked := HFlowContainer.new()
	tucked.alignment = FlowContainer.ALIGNMENT_CENTER
	tucked.add_theme_constant_override("h_separation", 6)
	tucked.add_theme_constant_override("v_separation", 6)
	_left.add_child(tucked)
	for flower: String in Memories.pressed:
		tucked.add_child(_tuck("flower|" + flower, UiKit.item_icon(flower), Factory.ITEMS[flower].name))
	tucked.add_child(_tuck("arrival|", UiKit.tool_icon("decor_mailbox"), "The letter with the key in it"))
	for i in Letters.read:
		tucked.add_child(_tuck("letter|%d" % i, UiKit.tool_icon("decor_mailbox"), Letters.FROM_ZAHRA[i][0]))
	if _kept == "" and not photos.is_empty():
		_kept = "photo|" + photos[0].file
	var what := _kept.get_slice("|", 0)
	var which := _kept.get_slice("|", 1)
	if what == "arrival":
		var first: Array = load("res://scripts/main.gd").ARRIVAL.map(StoryState.address)
		_right.add_child(_hand(first[0], 34, HORIZONTAL_ALIGNMENT_CENTER))
		_scroll(_right).add_child(_hand(first[1], 20))
		return
	if what == "letter":
		_right.add_child(_hand(Letters.FROM_ZAHRA[which.to_int()][0], 34, HORIZONTAL_ALIGNMENT_CENTER))
		_scroll(_right).add_child(_hand(Letters.FROM_ZAHRA[which.to_int()][1], 22))
		return
	if what == "flower":
		_fill_flower(which)
		return
	var open: Array = photos.filter(func(p: Dictionary) -> bool: return p.file == which)
	if open.is_empty():
		_title(_right, "Nothing yet")
		_right.add_child(_hand("Some evenings keep themselves. For the rest, there's a camera.", 26, HORIZONTAL_ALIGNMENT_CENTER))
		return
	var photo: Dictionary = open[0]
	var big := UiKit.picture(Memories.picture(photo.file), 100.0)
	big.custom_minimum_size = Vector2(PAGE.x, 330)
	_right.add_child(big)
	var words := LineEdit.new()
	words.text = photo.words
	words.placeholder_text = "Write something under it"
	words.max_length = 60
	words.alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_theme_font_override("font", UiKit.hand_font())
	words.add_theme_font_size_override("font_size", 27)
	words.text_changed.connect(func(text: String): photo.words = text)
	words.text_submitted.connect(func(_text: String): _fill())
	_right.add_child(words)
	_centred("Day %d  ·  %s" % [photo.day, photo.where], 15, UiKit.INK_SOFT)
	_spring(_right)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 12)
	_right.add_child(foot)
	var folder := Button.new()
	folder.text = "Open the folder"
	folder.add_theme_font_size_override("font_size", 13)
	folder.pressed.connect(func(): OS.shell_open(ProjectSettings.globalize_path(Memories.DIR)))
	foot.add_child(folder)
	var out := Button.new()
	out.text = "Take it out"
	out.add_theme_font_size_override("font_size", 13)
	out.pressed.connect(func():
		if out.text.begins_with("Take"):
			out.text = "For good? Press again"
		else:
			_kept = ""
			Memories.remove(photo.file)
			_fill())
	foot.add_child(out)


## A print stuck to the page, a little crooked, with a strip of paper tape.
func _print(photo: Dictionary) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(218, 150)
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var picture := Memories.picture(photo.file)
	var lean := (hash(photo.file) % 100 - 50) * 0.0011
	var words: String = photo.words if photo.words != "" else photo.where
	b.draw.connect(func():
		b.draw_set_transform(b.size / 2.0, lean)
		var card := Rect2(-b.size / 2.0 + Vector2(5, 7), b.size - Vector2(10, 9))
		b.draw_rect(Rect2(card.position + Vector2(2, 4), card.size), Color(0.3, 0.15, 0.2, 0.22))
		b.draw_rect(card, Color("fffdf6") if _kept != "photo|" + photo.file else UiKit.HONEY)
		var hole := Rect2(card.position + Vector2(7, 7), card.size - Vector2(14, 32))
		if picture:
			var s := picture.get_size()
			var k := minf(s.x / hole.size.x, s.y / hole.size.y)
			b.draw_texture_rect_region(picture, hole, Rect2((s - hole.size * k) / 2.0, hole.size * k))
		else:
			b.draw_rect(hole, Color("d8cfc0"))
		b.draw_string(UiKit.hand_font(), Vector2(card.position.x + 8, card.end.y - 8), words, HORIZONTAL_ALIGNMENT_CENTER, card.size.x - 16, 18, SEPIA)
		b.draw_rect(Rect2(-26, card.position.y - 7, 52, 15), Color(TABS[hash(photo.file) % 5][1], 0.75)))
	b.pressed.connect(func():
		_kept = "photo|" + photo.file
		_fill())
	return b


func _tuck(id: String, icon: Texture2D, text: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(44, 44)
	b.tooltip_text = text
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, UiKit.box(UiKit.HONEY if id == _kept else Color("fffaf0"), UiKit.GOLD, 9, 2, 3.0))
	var picture := UiKit.picture(icon, 34.0)
	picture.position = Vector2(5, 5)
	b.add_child(picture)
	b.pressed.connect(func():
		_kept = id
		_fill())
	return b


func _fill_flower(flower: String) -> void:
	_right.add_child(_hand(Factory.ITEMS[flower].name, 36, HORIZONTAL_ALIGNMENT_CENTER))
	var big := CenterContainer.new()
	big.custom_minimum_size.y = 230
	big.add_child(UiKit.picture(UiKit.item_icon(flower), 220.0))
	_right.add_child(big)
	var about: Array = Flowers.LANGUAGE[flower]
	_right.add_child(_hand("“%s”" % about[2], 29, HORIZONTAL_ALIGNMENT_CENTER))
	_right.add_child(_hand(about[3], 23))
	_centred("Grows wild in %s" % Biomes.LIST[about[0]].name if about[0] != "" else "From your own workshop", 15, UiKit.INK_SOFT)
	_spring(_right)
	_centred("Three flowers make a bouquet: talk to somebody, and give a gift (G)", 14, UiKit.INK_SOFT)


## A townsperson in the grid; only a shadow until the witch has met them.
func _person(id: String) -> Button:
	var met := _met(id)
	var b := Button.new()
	b.custom_minimum_size = Vector2(118, 126)
	b.disabled = not met
	var look := UiKit.box(UiKit.HONEY if id == _who else Color("fffaf0"), UiKit.GOLD if id == _who else Color("e3cfa6"), 12, 2, 4.0)
	b.add_theme_stylebox_override("normal", look)
	b.add_theme_stylebox_override("pressed", look)
	b.add_theme_stylebox_override("disabled", UiKit.box(Color(SEPIA, 0.07), Color(SEPIA, 0.15), 12, 1, 4.0))
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	column.add_theme_constant_override("separation", -2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(column)
	var face := UiKit.picture(load("res://assets/ui/faces/%s.png" % id), 78.0)
	if not met:
		face.modulate = Color(0.0, 0.0, 0.0, 0.3)
	column.add_child(face)
	for line: Array in [[Town.NPCS[id].name.get_slice(" ", 0) if met else "?", 15, UiKit.INK if met else UiKit.INK_SOFT], ["♥ %d" % Town.friendship.get(id, 0) if met else " ", 13, ROSE]]:
		var l := UiKit.label(line[0], line[1], line[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(l)
	b.pressed.connect(func():
		_who = id
		_fill())
	return b


# ---- The book itself ----

# ---- Creatures ----

func _fill_creatures() -> void:
	_title(_left, "Gloomlings", "Warmth that came loose when the island dimmed")
	for kind: String in Gloomlings.KINDS:
		var who: Array = Gloomlings.KINDS[kind].who.keys()
		var seen := who.any(func(id): return Gloomlings.met.has(id))
		var head := Button.new()
		head.text = Gloomlings.KINDS[kind].name if seen else "?"
		head.add_theme_font_size_override("font_size", 17)
		head.disabled = not seen
		for state in ["normal", "hover", "pressed"]:
			head.add_theme_stylebox_override(state, UiKit.box(UiKit.HONEY if kind == _kind and seen else UiKit.TILE, UiKit.GOLD, 11, 2, 5.0))
		head.pressed.connect(func():
			_kind = kind
			_fill())
		head.custom_minimum_size = Vector2(118, 40)
		head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		_left.add_child(row)
		row.add_child(head)
		for id: String in who:
			var cell := VBoxContainer.new()
			cell.add_theme_constant_override("separation", -4)
			var picture := UiKit.picture(UiKit._icon("gloom_" + id), 50.0 if who.size() > 1 else 64.0)
			picture.modulate = Color.WHITE if Gloomlings.is_friend(id) else (Color(0.42, 0.44, 0.66) if Gloomlings.met.has(id) else Color(0.25, 0.18, 0.24, 0.35))
			picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			cell.add_child(picture)
			if who.size() > 1:
				var name := UiKit.label(Gloomlings.name_of(id) if Gloomlings.is_friend(id) else "?", 13, UiKit.INK_SOFT)
				name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				cell.add_child(name)
			row.add_child(cell)
	_left.add_child(UiKit.heading("Fish", 19, SEPIA))
	var shelf := GridContainer.new()
	shelf.columns = 8
	shelf.add_theme_constant_override("h_separation", 4)
	shelf.add_theme_constant_override("v_separation", 4)
	_left.add_child(shelf)
	for id: String in Fishing.KINDS:
		var b := Button.new()
		b.icon = UiKit._icon("fish_" + id)
		b.expand_icon = true
		b.custom_minimum_size = Vector2(60, 46)
		b.modulate = Color.WHITE if Fishing.met.has(id) else Color(0.25, 0.18, 0.24, 0.45)
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, UiKit.box(UiKit.HONEY if _kind == id else UiKit.TILE, UiKit.GOLD, 11, 2, 4.0))
		b.pressed.connect(func():
			_kind = id
			_fill())
		shelf.add_child(b)
	if Fishing.KINDS.has(_kind):
		_fill_fish(_kind)
		return
	var about: Dictionary = Gloomlings.KINDS[_kind]
	if not about.who.keys().any(func(id): return Gloomlings.met.has(id)):
		_title(_right, "An empty page")
		_right.add_child(_hand(("Juniper says that things have been moving in Moonlight Grove, west past the lake. Small things. Go softly." if about.biome == "grove" else "Marlow says there used to be umbrellas in the lagoon at Pearlhaven, south-west over the sea. In the water, not on the beach. And something much bigger, out past them.") if Gloomlings.awake() else "Nothing has come out yet. Perhaps later on.", 26, HORIZONTAL_ALIGNMENT_CENTER))
		return
	_title(_right, about.name, Biomes.LIST[about.biome].name)
	_right.add_child(_hand(about.nature, 25))
	_right.add_child(UiKit.heading("How to soothe it", 19, UiKit.GOLD_DEEP))
	_right.add_child(_hand(about.how, 24))
	var mine: Array = about.who.keys().filter(func(id): return Gloomlings.is_friend(id))
	if not mine.is_empty():
		_right.add_child(UiKit.heading("Friends", 19, UiKit.GOLD_DEEP))
		if mine.size() == about.who.size():
			_right.add_child(_hand(about.after, 24))
		for id: String in mine if not _kind in [Gloomlings.BIG, Gloomlings.TIDE] else []:
			var place: String = Gloomlings.friends[id]
			_right.add_child(_words("%s  ·  %s" % [Gloomlings.name_of(id), {"wild": "in the grove" if about.biome == "grove" else "in the lagoon", "home": "at home by your bed", "with": "out with you"}.get(place, "lending a hand in the workshop")], 15, UiKit.INK_SOFT))


func _fill_fish(id: String) -> void:
	var about: Dictionary = Fishing.KINDS[id]
	if not Fishing.met.has(id):
		_title(_right, "An empty page")
		_right.add_child(_hand("%s, in %s. That's all that anybody will say.\n\n%s." % [about.when, Fishing.WATERS[about.water].name, Fishing.WATERS[about.water].where], 26, HORIZONTAL_ALIGNMENT_CENTER))
		return
	_title(_right, about.name, Fishing.WATERS[about.water].name.left(1).to_upper() + Fishing.WATERS[about.water].name.substr(1))
	var picture := UiKit.picture(UiKit._icon("fish_" + id), 190.0)
	picture.custom_minimum_size.y = 130
	_right.add_child(picture)
	_right.add_child(_hand(about.about, 25))
	_right.add_child(UiKit.heading("When to look", 19, UiKit.GOLD_DEEP))
	_right.add_child(_hand(about.when, 24))
	_right.add_child(UiKit.heading(Town.NPCS[about.says[0]].name, 19, UiKit.GOLD_DEEP))
	_right.add_child(_hand("“%s”" % about.says[1], 24))
	var mine: Array = Fishing.kept.filter(func(one: Array) -> bool: return one[0] == id).map(func(one: Array) -> String: return one[1])
	if not mine.is_empty():
		_right.add_child(_words("Lives with you:  " + ", ".join(mine), 15, UiKit.INK_SOFT))
	if Fishing.larder.has(id):
		_right.add_child(_words("In the basket, for the wood stove:  %d" % Fishing.larder[id], 15, UiKit.INK_SOFT))


func _bookmark(i: int) -> Button:
	var b := Button.new()
	b.text = TABS[i][0]
	b.position = Vector2(-112, 70 + i * 84)
	b.size = Vector2(150, 62)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", UiKit.heading_font())
	b.add_theme_font_size_override("font_size", 17)
	var pad := StyleBoxEmpty.new()
	pad.content_margin_left = 24
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, pad)
	var strip := Control.new()
	strip.show_behind_parent = true
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(strip)
	b.draw.connect(strip.queue_redraw)
	strip.draw.connect(func():
		var x := -14.0 if i == _tab else 0.0
		var tint: Color = TABS[i][1] if i == _tab or b.is_hovered() else Color(TABS[i][1]).lerp(PAPER, 0.35).darkened(0.08)
		var shape := PackedVector2Array([Vector2(x, 0), Vector2(150, 0), Vector2(150, 62), Vector2(x, 62), Vector2(x + 14, 31)])
		strip.draw_colored_polygon(shape, tint)
		shape.append(shape[0])
		strip.draw_polyline(shape, UiKit.GOLD, 2.0, true)
		if i == 6 and moments and not moments.fresh.is_empty():
			UiKit.star(strip, Vector2(118, 31), 9.0, UiKit.GOLD)
		strip.draw_line(Vector2(x + 12, 6), Vector2(150, 6), Color(1, 1, 1, 0.6), 1.5, true)
		strip.draw_line(Vector2(x + 12, 56), Vector2(150, 56), Color(1, 1, 1, 0.6), 1.5, true))
	b.pressed.connect(turn_to.bind(i))
	_book.add_child(b)
	return b


func _draw_book(on: Control) -> void:
	var cover := UiKit.box(LEATHER, LEATHER.darkened(0.3), 20, 3, 0.0)
	cover.shadow_color = Color(0.1, 0.04, 0.15, 0.45)
	cover.shadow_size = 22
	on.draw_style_box(cover, Rect2(Vector2.ZERO, BOOK))
	on.draw_style_box(UiKit.box(Color.TRANSPARENT, Color(UiKit.GOLD, 0.7), 14, 1, 0.0), Rect2(Vector2(8, 8), BOOK - Vector2(16, 16)))
	# Gold corner plates.
	for x: float in [0.0, 1.0]:
		for y: float in [0.0, 1.0]:
			var c := Vector2(x, y) * BOOK
			var d := Vector2(1.0 - 2.0 * x, 1.0 - 2.0 * y)
			var plate := PackedVector2Array([c - d * 5.0, c + Vector2(d.x * 66, -d.y * 5), c + Vector2(d.x * 48, d.y * 15), c + Vector2(d.x * 15, d.y * 48), c + Vector2(-d.x * 5, d.y * 66)])
			on.draw_colored_polygon(plate, UiKit.GOLD)
			plate.append(plate[0])
			on.draw_polyline(plate, UiKit.GOLD_DEEP, 1.5, true)
			on.draw_circle(c + d * 14.0, 4.0, UiKit.HONEY, true, -1.0, true)
	var middle := BOOK.x / 2.0
	for i in range(5, 0, -1):   # the edges of the leaves underneath
		var out := i * 2.2
		on.draw_style_box(UiKit.box(Color("ead9b8") if i % 2 else Color("f7ead0"), Color("cdb48a"), 8, 1, 0.0), Rect2(24 - out, 20 + out * 0.6, BOOK.x - 48 + out * 2.0, BOOK.y - 42 + out * 0.5))
	for side: float in [-1.0, 1.0]:
		var outer := middle + side * (middle - 24.0)
		var top := 18.0
		var foot := BOOK.y - 24.0
		var tones := [[outer, PAPER.darkened(0.05)], [outer - side * 60.0, PAPER], [middle + side * 90.0, PAPER], [middle + side * 26.0, PAPER.darkened(0.09)], [middle, PAPER.darkened(0.33)]]
		for i in tones.size() - 1:
			var a: Array = tones[i]
			var b: Array = tones[i + 1]
			on.draw_polygon(PackedVector2Array([Vector2(a[0], top), Vector2(b[0], top), Vector2(b[0], foot), Vector2(a[0], foot)]), PackedColorArray([a[1], b[1], b[1], a[1]]))
		var frame := Rect2(minf(outer, middle) + (14.0 if side < 0.0 else 24.0), top + 14.0, middle - 24.0 - 38.0, foot - top - 28.0)
		on.draw_rect(frame, Color(UiKit.GOLD, 0.75), false, 1.4)
		on.draw_rect(frame.grow(-5.0), Color(UiKit.GOLD, 0.35), false, 1.0)
		for corner: Vector2 in [frame.position, Vector2(frame.end.x, frame.position.y), frame.end, Vector2(frame.position.x, frame.end.y)]:
			on.draw_circle(corner, 9.0, PAPER, true, -1.0, true)
			UiKit.star(on, corner, 7.0, UiKit.GOLD)
	# A silk ribbon hanging from the spine.
	on.draw_colored_polygon(PackedVector2Array([Vector2(middle - 9, BOOK.y - 26), Vector2(middle + 9, BOOK.y - 26), Vector2(middle + 9, BOOK.y + 34), Vector2(middle, BOOK.y + 24), Vector2(middle - 9, BOOK.y + 34)]), ROSE)
