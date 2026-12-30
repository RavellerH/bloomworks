class_name CardTable
extends CanvasLayer
## A hand of cards on the plaza: eight of them face down, four pairs. The two of them turn cards over by turns and find
## the pairs together, so nobody loses. With each pair the other one tells her something.

const PAIRS := ["moonpetal", "honey", "blossom", "glass_lens", "moon_potion", "glowing_lantern", "sugar_crystal", "wind_charm", "sweet_elixir", "moon_dye"]
const CARD := Vector2(104, 146)
## What they say over it, hand by hand: one with each pair.
const TALK := {
	"marlow": [
		["A pair already. I'd say that I let you, but I didn't.", "I sold a pack of these once with a queen missing. I went back the next day and gave him a queen.", "I used to eat my supper up there by myself. I told people that I liked the view.", "It's better down here. There's no view at all, only people. Again?"],
		["Ha! You've got a good memory. Don't use it on what I charged you for that hat stand.", "Barnaby plays this so slowly that I've grown a beard. Twice.", "Somebody asked me today when I'd be moving on. I'd forgotten that I ever said I would.", "I told him, 'Not this week.' I've been saying it for six years."],
	],
	"juniper": [
		["Oh, look, they match! I'm always so pleased for them.", "I've got earth on that one. Sorry. That's how I know which one it is.", "I don't often sit down. The garden's always got one more thing.", "It'll still be there tomorrow. The one more thing. That's nice, really."],
		["You find them so fast! I was looking at the picture.", "My mother played this with seed packets. If you got a pair, you had to go and plant it.", "That's how we came to have eleven kinds of bean.", "I still can't look at a bean. Don't tell them."],
	],
	"bramble": [
		["There. My eyes are bad, but I know where I put things.", "Isolde cheats at this. She has done since she was seven. I've never told her that I know.", "I played it with my husband every night, that last winter. He let me win. I let him think I hadn't noticed.", "You don't let me win. Good. Deal again."],
		["That's two. You sit up straight when you're winning, did you know?", "Pim used to fall asleep under this sort of table. You'd find her by the crumbs.", "She thinks that I come down here for the cards.", "I come to look at her table. I'd have given my right arm for that table, at her age."],
	],
	"thessaly": [
		["A pair. I ought to write it down. I shan't. I'm having an evening off.", "There are four books in my shop about card games. All four say that you shouldn't talk.", "I've read about a great many evenings like this one. I was usually indoors at the time.", "They left out how cold one's hands get. I like it that they left something out."],
		["You have an excellent memory. You also have a book of mine that was due in spring. I only mention it.", "Orin once asked me whether I was ever lonely, with so many books. I said, 'No.' It was quite a long 'No'.", "I shut the shop ten minutes early tonight. Nobody has ever known me to do that.", "It was very easy. One turns the key."],
	],
}

var player: CharacterBody3D
var pairs := 0
var hers := true
var _who := ""
var _npc: Node3D
var _shade: ColorRect
var _name: Label
var _says: Label
var _foot: Label
var _grid: GridContainer
var _deck: Array[String] = []
var _open: Array[int] = []
var _done: Array[int] = []
var _seen := {}                  # card -> its picture, as far as anybody's turned it over
var _busy := false
var _game := 0


func _ready() -> void:
	layer = 3
	_shade = ColorRect.new()
	_shade.color = Color(0.16, 0.08, 0.20, 0.22)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.visible = false
	add_child(_shade)
	var low := MarginContainer.new()
	low.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	low.add_theme_constant_override("margin_bottom", 34)
	_shade.add_child(low)
	var page := PanelContainer.new()
	page.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	page.size_flags_vertical = Control.SIZE_SHRINK_END
	page.add_theme_stylebox_override("panel", UiKit.box(Color("4a4a8c"), UiKit.GOLD, 20, 4, 20.0))
	low.add_child(page)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	page.add_child(box)
	_name = UiKit.heading("", 22, Color("ffe9b8"))
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_name)
	_says = UiKit.label("", 18, Color("fff8ea"))
	_says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_says.custom_minimum_size = Vector2(900, 54)
	box.add_child(_says)
	_grid = GridContainer.new()
	_grid.columns = 8
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_grid.add_theme_constant_override("h_separation", 10)
	box.add_child(_grid)
	_foot = UiKit.label("", 15, Color("d9d2f4"))
	_foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_foot)
	for i in 8:
		var card := Button.new()
		card.custom_minimum_size = CARD
		card.focus_mode = Control.FOCUS_NONE
		card.pressed.connect(turn.bind(i))
		card.draw.connect(_draw_card.bind(card, i))
		for state in ["normal", "hover", "pressed", "disabled"]:
			card.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		card.mouse_entered.connect(card.queue_redraw)
		card.mouse_exited.connect(card.queue_redraw)
		_grid.add_child(card)


func is_open() -> bool:
	return _shade.visible


func open(who: String, npc: Node3D) -> void:
	_who = who
	_npc = npc
	_shade.visible = true
	player.controls_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	deal()


func deal() -> void:
	_game += 1
	_name.text = "Cards with %s" % Town.NPCS[_who].name.get_slice(" ", 0)
	_says.text = "Eight cards, four pairs. Turn two of them over. You find them together, so nobody can lose."
	var some := PAIRS.duplicate()
	some.shuffle()
	_deck.assign(some.slice(0, 4) + some.slice(0, 4))
	_deck.shuffle()
	_open.clear()
	_done.clear()
	_seen.clear()
	pairs = 0
	hers = true
	_busy = false
	Sound.play("page", -6.0)
	_say_foot()
	_redraw()


func close() -> void:
	_game += 1
	_shade.visible = false
	player.controls_locked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sound.play("page_back", -9.0)


func _input(event: InputEvent) -> void:
	if not _shade.visible or not event is InputEventKey:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
		close()
	elif event.pressed and not event.is_echo() and event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_8:
		turn(event.physical_keycode - KEY_1)
	elif event.pressed and event.physical_keycode == KEY_R and pairs == 4:
		deal()
	get_viewport().set_input_as_handled()


func _say_foot() -> void:
	_foot.text = "R  Another hand   ·   E  Get back to sitting" if pairs == 4 else "Your turn: click a card, or press 1 to 8   ·   E  Leave it" if hers else "%s is thinking   ·   E  Leave it" % Town.NPCS[_who].name.get_slice(" ", 0)


func turn(i: int) -> void:
	if hers and not _busy:
		_over(i)


func _over(i: int) -> void:
	if i in _open or i in _done or _open.size() >= 2 or pairs == 4:
		return
	_open.append(i)
	_seen[i] = _deck[i]
	Sound.play("page", -12.0, 1.3)
	_redraw()
	if _open.size() == 2:
		_busy = true
		_compare(_game)


func _compare(game: int) -> void:
	var same := _deck[_open[0]] == _deck[_open[1]]
	await get_tree().create_timer(0.45 if same else 1.25).timeout
	if game != _game:
		return
	if same:
		_done.append_array(_open)
		pairs += 1
		Sound.play("found", -10.0)
		_tell()
	_open.clear()
	_redraw()
	hers = not hers
	_say_foot()
	if pairs == 4:
		_end()
		return
	if hers:
		_busy = false
		return
	await get_tree().create_timer(3.4 if same else 1.0).timeout
	if game == _game:
		_theirs(game)


## The other one's turn: remembers what's been turned over most of the time, and says so with a card.
func _theirs(game: int) -> void:
	var left := range(8).filter(func(i: int) -> bool: return not i in _done)
	var one := -1
	var two := -1
	for a: int in left:
		for b: int in left:
			if a < b and _seen.has(a) and _seen.has(b) and _deck[a] == _deck[b] and randf() < 0.8:
				one = a
				two = b
	if one < 0:
		var fresh := left.filter(func(i: int) -> bool: return not _seen.has(i))
		one = fresh.pick_random() if not fresh.is_empty() else left.pick_random()
	_over(one)
	await get_tree().create_timer(0.8).timeout
	if game != _game:
		return
	if two < 0:
		var rest := left.filter(func(i: int) -> bool: return i != one)
		var known := rest.filter(func(i: int) -> bool: return _seen.has(i) and _deck[i] == _deck[one])
		two = known[0] if not known.is_empty() else rest.pick_random()
	_over(two)


func _tell() -> void:
	var hands: Array = TALK[_who]
	var n := int(Remarks.heard.get("cards:" + _who, 0))
	_says.text = "“%s”" % hands[n % hands.size()][pairs - 1]


func _end() -> void:
	var n := int(Remarks.heard.get("cards:" + _who, 0))
	Remarks.heard["cards:" + _who] = n + 1
	if int(Remarks.heard.get("cards_day:" + _who, 0)) != Town.day():
		Remarks.heard["cards_day:" + _who] = Town.day()
		Town.warm(_who, 1)


func _redraw() -> void:
	for card: Button in _grid.get_children():
		card.queue_redraw()


func _draw_card(card: Button, i: int) -> void:
	if i >= _deck.size():
		return
	var up := i in _open or i in _done
	var over := card.is_hovered() and not up and hers and not _busy
	var at := Rect2(Vector2(3, 3 if over else 8), CARD - Vector2(6, 12))
	card.draw_style_box(UiKit.box(Color("fff8ea") if up else Color("7d74c4") if over else Color("6b62b0"), UiKit.GOLD if i in _done or not up else Color("c9b6ff"), 12, 3), at)
	var mid := at.get_center()
	if up:
		card.draw_texture_rect(UiKit.item_icon(_deck[i]), Rect2(mid - Vector2(36, 36), Vector2(72, 72)), false)
	else:
		card.draw_arc(mid, 25.0, 0.0, TAU, 40, Color("ffe9b8"), 2.0, true)
		card.draw_circle(mid, 14.0, Color("ffe9b8"))
		card.draw_circle(mid + Vector2(6, -3), 12.0, Color("7d74c4") if over else Color("6b62b0"))
		card.draw_string(UiKit.body_font(), at.position + Vector2(9, 20), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("d9d2f4"))
