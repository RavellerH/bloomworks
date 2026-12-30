class_name MilestonePanel
extends CanvasLayer
## The list on the Storehouse wall: what Moonwell could be again, the five steps of it, and what the next one wants.
## Milestones does the sums.

signal seen_again(id: String, level: int)

const SIZE := Vector2(820, 760)
const PAPER := Color("fbf1da")

var player: CharacterBody3D
var _shade: ColorRect
var _tabs: HBoxContainer
var _name: Label
var _why: Label
var _steps: VBoxContainer
var _needs: HBoxContainer
var _go: Button
var _picked := ""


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
	var page := PanelContainer.new()
	page.custom_minimum_size = SIZE
	page.add_theme_stylebox_override("panel", UiKit.box(PAPER, UiKit.GOLD, 18, 4, 26.0))
	centre.add_child(page)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	page.add_child(box)
	_tabs = HBoxContainer.new()
	_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_tabs)
	_name = UiKit.heading("", 34, Color("6b4a86"))
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_name)
	_why = UiKit.label("", 18, Color("6b4a3e"))
	_why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_why)
	_steps = VBoxContainer.new()
	_steps.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_steps.add_theme_constant_override("separation", 8)
	box.add_child(_steps)
	_needs = HBoxContainer.new()
	_needs.alignment = BoxContainer.ALIGNMENT_CENTER
	_needs.custom_minimum_size.y = 82
	_needs.add_theme_constant_override("separation", 12)
	box.add_child(_needs)
	_go = Button.new()
	_go.custom_minimum_size.y = 52
	_go.add_theme_font_size_override("font_size", 19)
	_go.pressed.connect(_hand_over)
	box.add_child(_go)
	var foot := UiKit.label("Ribbons can bring things too: lead one into a hatch in front of the Storehouse", 15, UiKit.INK_SOFT)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(foot)
	var shut := Button.new()
	shut.text = "Close  (E)"
	shut.custom_minimum_size = Vector2(170, 40)
	shut.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	shut.pressed.connect(close)
	box.add_child(shut)
	Milestones.changed.connect(func(): if _shade.visible: _fill())


func is_open() -> bool:
	return _shade.visible


func open() -> void:
	_picked = Milestones.now()
	if _picked == "":
		for id: String in Milestones.ALL:
			if Milestones.open(id):
				_picked = id
	if _picked == "":
		return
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


func _hand_over() -> void:
	var before := Milestones.at(_picked)
	if Milestones.now() != _picked:
		Milestones.choose(_picked)
		Sound.play("tap", -8.0)
		return
	if Milestones.bring_from_bag() > 0:
		Sound.play("coin", -6.0)
	if Milestones.at(_picked) > before:      # what comes of it is out there, not in here
		close()


func _fill() -> void:
	for c in _tabs.get_children() + _steps.get_children() + _needs.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	var opened: Array = Milestones.ALL.keys().filter(func(id: String) -> bool: return Milestones.open(id))
	_tabs.visible = opened.size() > 1
	for id: String in opened:
		var b := Button.new()
		b.text = Milestones.ALL[id].name
		b.disabled = id == _picked
		b.pressed.connect(func():
			_picked = id
			_fill())
		_tabs.add_child(b)
	var one: Dictionary = Milestones.ALL[_picked]
	var far := Milestones.at(_picked)
	_name.text = one.name
	_why.text = one.why if far < Milestones.TOP else one.done
	for i in Milestones.TOP:
		_steps.add_child(_step(one.levels[i], i, far))
	var mine := Milestones.now() == _picked
	var carries := false
	var cost: Dictionary = Milestones.load_of(_picked).get("cost", {})
	for item: String in cost:
		var come := int(Milestones.stock.get(_picked, {}).get(item, 0))
		var need := int(cost[item])
		var tile := VBoxContainer.new()
		tile.add_child(UiKit.item_tile(item, "%d/%d" % [come, need], 62.0, false))
		var bag := UiKit.label("You have %d" % int(Factory.totals.get(item, 0)) if come < need else "All here", 13, UiKit.INK_SOFT)
		bag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile.add_child(bag)
		_needs.add_child(tile)
		carries = carries or (come < need and int(Factory.totals.get(item, 0)) > 0)
	_go.visible = far < Milestones.TOP
	_go.disabled = mine and not carries
	_go.text = "Work on this one" if not mine else "Hand over what you have" if carries else "You have none of it with you"


func _step(step: Dictionary, i: int, far: int) -> Control:
	var done := i < far
	var coming := i == far
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.box(Color("fff3cf") if done else Color("fffaf0") if coming else Color("f3e8d2"), UiKit.GOLD if done or coming else Color("dccaa6"), 12, 2 if coming else 1, 10.0))
	var row := HBoxContainer.new()
	card.add_child(row)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	text.add_child(UiKit.heading("%d.  %s" % [i + 1, step.name], 19, UiKit.INK if done or coming else Color("a8977e")))
	if done or coming:
		text.add_child(UiKit.label(step.gets, 15, UiKit.INK_SOFT))
	if done:
		var again := Button.new()
		again.text = "See it again"
		again.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		again.pressed.connect(func():
			close()
			seen_again.emit(_picked, i + 1))
		row.add_child(again)
	var mark := Control.new()
	mark.custom_minimum_size = Vector2(28, 28)
	mark.draw.connect(func(): UiKit.star(mark, Vector2(14, 14), 11.0, UiKit.GOLD if done else Color("e3d4b4")))
	row.add_child(mark)
	return card
