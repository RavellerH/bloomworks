class_name Graces
extends CanvasLayer
## What she can do just because she feels like it (G): curtsy, turn round so that her skirt flies out,
## blow a kiss. Whoever is near answers in their own way. Also how she holds herself when she stands about.

signal did(id: String)

const NEAR := 6.0
const FREE := 7.0            # seconds before the same person answers again
## what -> [its name, what it's called in Manners.GESTURES, a sound].
const ALL := {
	"curtsy": ["Curtsy", "curtsy", "cloth"], "twirl": ["Twirl", "twirl", "cloth"], "wave": ["Wave", "wave", ""], "kiss": ["Blow a kiss", "kiss", "kiss"], "giggle": ["Giggle", "giggle", "voice_laugh"],
	"hair": ["Tuck her hair back", "hair", ""], "skirt": ["Smooth her skirt", "skirt", "cloth"], "hat": ["Touch her hat", "hat", ""], "heart": ["Hand on heart", "heart", ""], "stretch": ["Stretch", "stretch", "voice_sigh"],
}
const STANDS := {"easy": "At ease", "clasped": "Hands folded", "hem": "Skirt in hand", "one_hip": "Hand on hip", "shy": "Shyly", "behind": "Hands behind her"}
## What people do about it: the men, everybody else, what pops up, and words for it.
const ANSWERS := {
	"curtsy": ["bow", "bow", "", ["Charmed", "What lovely manners", "And to you!"]], "twirl": ["clap", "clap", "♪", ["Oh, beautiful!", "Again, again!", "Look at that skirt go!"]],
	"wave": ["wave", "wave", "", ["Hello, you!", "There she is!", "Hello, hello!"]], "kiss": ["neck", "giggle", "!", ["Oh! For me?", "I'll keep that", "You've made my day"]],
	"giggle": ["shrug", "giggle", "♪", ["What? What is it?", "Now you've started me off"]], "heart": ["nod", "heart", "♥", ["You dear thing", "Likewise"]],
}

var player: CharacterBody3D
var build: Node
var _panel: PanelContainer
var _rows: VBoxContainer
var _answered := {}          # id -> when, in seconds


func _ready() -> void:
	layer = 5
	visible = false
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiKit.panel(16.0, 18))
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_bottom = -110
	add_child(_panel)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 8)
	_panel.add_child(_rows)


func open() -> void:
	if visible or player.controls_locked or build.menu_open or player.flying or player.swimming or player.resting != "":
		return
	visible = true
	player.controls_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_fill()


func close() -> void:
	visible = false
	player.controls_locked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _fill() -> void:
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_rows.add_child(grid)
	var i := 0
	for id: String in ALL:
		i += 1
		grid.add_child(_button("%d  %s" % [i % 10, ALL[id][0]], false, func():
			close()
			do(id)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.add_child(UiKit.label("She stands", 14, UiKit.INK_SOFT))
	for id: String in STANDS:
		row.add_child(_button(STANDS[id], player.manner == id, func():
			player.manner = id
			_fill()))
	_rows.add_child(row)
	var here := Stages.at(player.global_position)
	if here != "":
		var note := UiKit.label("%s would like to see you turn round" % Stages.ALL[here][0], 14, UiKit.INK_SOFT)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_rows.add_child(note)


func _button(text: String, on: bool, pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 15)
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, UiKit.box(UiKit.HONEY if on else (UiKit.CREAM if state == "hover" else UiKit.TILE), UiKit.GOLD if on or state == "hover" else Color("e3cfa6"), 10, 2, 8.0))
	b.pressed.connect(pressed)
	return b


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		if event.is_action_pressed("graces"):
			open()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("graces") or event.is_action_pressed("release_mouse"):
		close()
	elif event is InputEventKey and event.pressed and not event.echo:
		var n: int = event.physical_keycode - KEY_0
		if n >= 0 and n <= 9:
			close()
			do(ALL.keys()[posmod(n - 1, 10)])
	if event is InputEventKey:
		get_viewport().set_input_as_handled()


func do(id: String) -> void:
	player.grace(ALL[id][1])
	did.emit(id)
	if ALL[id][2] != "":
		Sound.at(ALL[id][2], player.global_position + Vector3(0, 1, 0), -9.0, 0.05)
	if id == "kiss":
		_hearts()
	if ANSWERS.has(id):
		get_tree().create_timer(0.9).timeout.connect(_answer.bind(id))


func _answer(id: String) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var how: Array = ANSWERS[id]
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if npc.global_position.distance_to(player.global_position) > NEAR or not npc.is_visible_in_tree() or npc.busy() or now - float(_answered.get(npc.id, -99.0)) < FREE:
			continue
		_answered[npc.id] = now
		var dear: bool = Hearts.partner() == npc.id
		npc.answer(player.global_position, "heart" if dear and id == "kiss" else how[0 if Manners.MEN.has(npc.id) else 1], "♥" if dear else how[2], how[3].pick_random())
		var key: String = npc.id + "|grace"
		if int(Remarks.heard.get(key, 0)) != Town.day():
			Remarks.heard[key] = Town.day()
			Town.warm(npc.id, 1)


## Three little hearts off the palm of her hand.
func _hearts() -> void:
	var ahead: Vector3 = -player._model.global_basis.z
	for i in 3:
		var heart := Label3D.new()
		heart.text = "♥"
		heart.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		heart.font_size = 72
		heart.pixel_size = 0.0022 + 0.0006 * i
		heart.modulate = [Color("ff6f9c"), Color("ff9cc6"), Color("ffc4dc")][i]
		heart.outline_size = 0
		player.get_parent().add_child(heart)
		var from := player.global_position + Vector3(0, 1.32, 0) + ahead * 0.35
		heart.global_position = from
		heart.scale = Vector3.ONE * 0.01
		var tw := heart.create_tween()
		tw.tween_interval(0.45 + 0.18 * i)
		tw.tween_property(heart, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(heart, "global_position", from + ahead * (1.5 + 0.5 * i) + Vector3((i - 1) * 0.18, 0.45 + 0.2 * i, 0), 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(heart, "modulate:a", 0.0, 0.6).set_delay(0.9)
		tw.tween_callback(heart.queue_free)
