class_name Knacks
extends CanvasLayer
## What there is to do, shown at the moment that it would come in handy: one key, a few words, and gone as soon
## as she has done it. One at a time, never over anything else, and never more than three times. Whatever she
## finds out by herself counts as well. All of them, with a star by the ones she knows, are under H (Hud).

const FIRST := 1.2             # how long it has to be a good moment for it
const STAYS := 13.0
const BETWEEN := 26.0          # from one to the next
const AGAIN := 240.0           # before the same one comes back
const TIMES := 3
const FIRST_DAY := ["row", "turn", "away", "run", "broom", "bag", "journal", "catalog", "down"]      # nobody gets to the second chapter without them
## In the order that they matter: [name, key, words, what does it ("" for something looked at in _did)].
const ALL := [
	["row", "Hold LMB", "and draw a whole row at once", ""],
	["turn", "R", "Turn it round", "rotate_build"],
	["loose", "Hold Alt", "Put it exactly where you point, off the grid", ""],
	["size", "Ctrl + wheel", "Make it a little larger or smaller", ""],
	["more", "T", "One more like this: the same colour, the same size", ""],
	["sides", "Ribbons", "can go in at the back and at the sides. Use one for each ingredient", ""],
	["store", "The Town Storehouse", "is outside the gate, beside the road. Bring it what the town needs, by hand or by ribbon", ""],
	["pile", "Chests", "can stand on one another. Point at one with another in your hand", ""],
	["signs", "Signs", "over a machine say that it has stopped. Point at the machine, and it tells you why", ""],
	["material", "T", "Build it out of something else", "cycle_material"],
	["slant", "R", "Twice, and the wall goes slantwise. At a corner of a house it cuts the corner off", ""],
	["away", "Q", "Put it away, and have your hands free", ""],
	["run", "Shift", "Run", "sprint"],
	["broom", "F", "It's a long way. Your broom is quicker", ""],
	["glide", "W A S D", "Float down wherever you like. Ctrl is quicker", ""],
	["bag", "I", "See what's in your bag", "toggle_bag"],
	["journal", "J", "Your journal, and what you've been wondering", "quest_log"],
	["catalog", "Tab", "Everything that you can build", "build_menu"],
	["house", "Tab", "The House charm puts up a whole house: drag it out on the ground", ""],
	["room", "Tab", "Ready-made Rooms furnishes a room at once: a kitchen, a bedroom, or one that you have kept", ""],
	["roof", "T", "Make this whole roof steeper or flatter", ""],
	["window", "Tab", "Dormer Window and Skylight put windows into the slope of a roof", ""],
	["pull", "Tab", "Click a house with the House charm, and you can pull it larger, move it or take it away", ""],
	["draw", "Tab", "Paths and Fences: draw on the ground, and one comes up along the line", ""],
	["garden", "Tab", "The Garden Brush draws flower beds, ponds, bare earth and ivy", ""],
	["field", "Tab", "The Field charm lays out a field: wheat, cabbages, moonroots, pumpkins, or a pen for hens, cows, goats or cloud sheep", ""],
	["cook", "E", "At a Wood Stove or a Bread Oven of your own you can cook with what grows in your fields", ""],
	["tower", "Tab", "The Round Tower charm: hold and pull outward, and you can climb up inside it", ""],
	["down", "RMB", "Take it down again. You get everything back", ""],
	["undo", "Z", "Undo it, as if you never had", "undo"],
	["paint", "P", "Paint it any colour you like", "paint_tool"],
	["copy", "X", "Copy a piece of your workshop, to put down again", "copy_tool"],
	["map", "N", "The whole island, on one sheet", "toggle_world_map"],
	["make", "Hold Alt", "You could make that by hand", ""],
	["finder", "Hold U", "Lean toward what you need, and see where it grows", ""],
	["wheel", "Hold Alt", "Small spells. One is a light to go by", "spell_wheel"],
	["graces", "G", "Wave, or curtsy, or twirl", "graces"],
	["wardrobe", "C", "Put on something else", "wardrobe"],
	["photo", "K", "Keep this evening. Take a photograph", "photo"],
]
## What each line of the keys (Hud.HELP) has to do with.
const KEYS := {"Shift": "run", "F": "broom", "Tab": "catalog", "R": "turn", "Q": "away", "LMB": "row", "RMB": "down", "P": "paint", "X": "copy", "Z  Y": "undo", "I": "bag", "J": "journal", "N": "map", "C": "wardrobe", "K": "photo", "G": "graces", "Alt": "wheel", "U": "finder"}

var main: Node
var player: CharacterBody3D
var build: Node
var hud: Node
var musing: Musing
var up := ""                   # the one that is showing
var _done := false             # and she has just done it
var _left := 0.0
var _rest := 8.0
var _look := 0.0
var _ripe := {}                # name -> how long it has been a good moment
var _shown := {}               # name -> [how often, when]
var _held := 0.0               # how long the same tool has been in her hand
var _tool := ""
var _on_foot := 0.0
var _made := false
var _card: PanelContainer
var _cap: Label
var _words: Label
var _star: Control
var _pop := 0.0


static func knows(what: String) -> bool:
	return StoryState.has_flag("knack:" + what) or what in FIRST_DAY and StoryState.has_flag("chapter_2")


func _ready() -> void:
	layer = 4
	_card = PanelContainer.new()
	var s := UiKit.panel(9.0, 18)
	s.content_margin_left = 14
	s.content_margin_right = 20
	_card.add_theme_stylebox_override("panel", s)
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.offset_bottom = -118
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.modulate.a = 0.0
	add_child(_card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_card.add_child(row)
	_star = Control.new()
	_star.custom_minimum_size = Vector2(30, 30)
	_star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_star.draw.connect(func(): UiKit.star(_star, Vector2(15, 16), 14.0 * (1.0 + 0.5 * sin(_pop * PI)), UiKit.GOLD))
	row.add_child(_star)
	var cap := UiKit.key_cap("", 21)
	row.add_child(cap)
	_cap = cap.get_child(0)
	_words = UiKit.label("", 19)
	row.add_child(_words)
	main.find_child("HandMagic", true, false).made.connect(func(_item: String, _n: int): _made = true)


func showing() -> bool:
	return up != "" or _card.modulate.a > 0.05


func _unhandled_input(event: InputEvent) -> void:
	if up != "" and not _done and event.is_action_pressed("skip_guide"):
		learn(up)
		_left = 0.0


func _input(event: InputEvent) -> void:
	if not main.playing or not event.is_pressed() or event.is_echo():
		return
	for k: Array in ALL:
		if k[3] != "" and event.is_action_pressed(k[3]) and not knows(k[0]) and (k[0] != "turn" or build.tool != "") and (k[0] != "material" or build.is_piece(build.tool)):
			learn(k[0])


func learn(what: String) -> void:
	if knows(what):
		return
	StoryState.set_flag("knack:" + what)
	if up == what:
		_done = true
		_pop = 0.0
		_left = 1.5
		Sound.play("ding", -16.0)


func _process(delta: float) -> void:
	var walking: bool = not player.flying and Vector2(player.velocity.x, player.velocity.z).length() > 1.0
	_on_foot = _on_foot + delta if walking else maxf(_on_foot - delta, 0.0)
	_held = _held + delta if build.tool == _tool and _tool != "" else 0.0
	_tool = build.tool
	_star.visible = _done
	if _done:
		_pop = minf(_pop + delta * 2.2, 1.0)
		_star.queue_redraw()
	if up != "":
		_left -= delta
		if player.controls_locked or build.menu_open:
			_left = minf(_left, 0.3)
	_card.modulate.a = move_toward(_card.modulate.a, 1.0 if up != "" and _left > 0.35 else 0.0, delta * 3.2)
	if up != "" and _left <= 0.0 and _card.modulate.a <= 0.0:
		up = ""
		_done = false
		_rest = BETWEEN
	_rest -= delta
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.25
	for k: Array in ALL:
		if k[3] == "" and not knows(k[0]) and _did(k[0]):
			learn(k[0])
	if up != "" or _rest > 0.0 or not _alone():
		return
	for k: Array in ALL:
		if knows(k[0]) or not _wants(k[0]):
			_ripe.erase(k[0])
			continue
		_ripe[k[0]] = float(_ripe.get(k[0], 0.0)) + 0.25
		var before: Array = _shown.get(k[0], [0, -INF])
		var now := Time.get_ticks_msec() * 0.001
		if _ripe[k[0]] >= FIRST and before[0] < TIMES and now - before[1] > AGAIN:
			_shown[k[0]] = [before[0] + 1, now]
			_show(k)
			return


func _show(k: Array) -> void:
	up = k[0]
	_done = false
	_left = STAYS
	_cap.text = k[1]
	_words.text = k[2]
	_card.size = Vector2.ZERO
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	_card.offset_top -= 118
	_card.offset_bottom -= 118
	Sound.play("rustle", -20.0)


## Nothing else to look at, and nobody showing her anything already.
func _alone() -> bool:
	return Settings.values.tips and main.playing and StoryState.has_flag("guide_done") and not hud.guide.on() and not build.cloud.on() and not player.controls_locked and not build.menu_open \
		and build.message == "" and not main._scene.playing() and not musing.talks.camera.active() and not musing.speaking() and player.resting == "" and Nudges.asked == 0


func _far() -> float:
	return 0.0 if hud._way == Vector3.INF else hud._way.distance_to(player.global_position)


func _wants(what: String) -> bool:
	var tool: String = build.tool
	var piece: bool = build.is_piece(tool)
	var free: bool = tool == ""
	var out: bool = not (Sound.player and Sound._indoors(player.global_position)) and FarPlace.at(player.global_position) == null
	match what:
		"row":
			return tool in RibbonPath.BANDS or piece
		"turn":
			return Factory.MACHINES.has(tool) or build.is_decor(tool)
		"slant":
			return tool.begins_with("wall") and knows("house")
		"loose":
			return build.is_decor(tool) and knows("turn") and Decor.items.size() >= 8
		"size":
			return build.is_decor(tool) and knows("loose") and Decor.sizes(tool) != Vector2.ONE
		"more":
			return free and knows("turn") and build.aimed_object.begins_with("decor|") and Decor.items.size() >= 10
		"sides":
			return build.has_aim and _several(build.aimed_cell) and FlowArrows.ribbons_into(build.aimed_cell) < 2
		"pile":
			return Factory.MACHINES.get(tool, {}).has("stack") and Factory.machines.values().any(func(m: Dictionary) -> bool: return Factory.MACHINES[m.type].has("stack"))
		"signs":
			return free and out and _sign_near(30.0)
		"store":
			return free and out and Milestones.now() != "" and Milestones.level.is_empty() and Vector2(player.global_position.x, player.global_position.z).length() < 75.0
		"glide":
			return player.gliding
		"material":
			return piece and Structures.pieces.size() >= 3
		"away":
			return _held > 20.0
		"run":
			return free and _on_foot > 4.0 and _far() > 25.0
		"broom":
			return free and out and _on_foot > 6.0 and _far() > 90.0
		"bag":
			return free and Factory.totals.values().any(func(n: float) -> bool: return n > 0)
		"journal":
			return free and not Quests.accepted.is_empty()
		"catalog":
			return free and out and (player.global_position.distance_to(Welcome.plot()) < 26.0 or Vector2(player.global_position.x, player.global_position.z).length() < 40.0)
		"house":
			return free and out and knows("catalog") and Structures.pieces.size() >= 1 and player.global_position.distance_to(Welcome.plot()) < 40.0
		"pull":
			return free and knows("house") and build.aimed_object.begins_with("piece|") and HouseShape.any(build.aimed_object.trim_prefix("piece|"))
		"room":
			return free and knows("house") and Structures.pieces.size() >= 12 and Structures.pieces.has("tile|%d|%d|%d" % [floori(player.global_position.x / 4.0), roundi(player.global_position.y / 3.0), floori(player.global_position.z / 4.0)])
		"roof":
			return free and knows("house") and RoofCharm.sloping(build.aimed_object.trim_prefix("piece|"))
		"window":
			return free and knows("roof") and RoofCharm.sloping(build.aimed_object.trim_prefix("piece|"))
		"draw":
			return free and out and knows("house") and player.global_position.distance_to(Welcome.plot()) < 40.0
		"garden":
			return free and out and knows("draw") and player.global_position.distance_to(Welcome.plot()) < 40.0
		"field":
			return free and out and knows("catalog") and (Remarks.heard.has("pim|fields:none") or Factory.machines.values().any(func(m: Dictionary) -> bool: return Factory.MACHINES[m.type].has("gathers"))) and Fields.all.is_empty() and Vector2(player.global_position.x, player.global_position.z).length() < 70.0
		"cook":
			return free and Decor.items.values().any(func(it: Dictionary) -> bool: return it.type in HomeKitchen.STOVES and it.pos.distance_to(player.global_position) < 9.0) and HomeKitchen.MEALS.keys().any(func(id: String) -> bool: return HomeKitchen.can(id))
		"tower":
			return free and out and knows("garden") and player.global_position.distance_to(Welcome.plot()) < 40.0
		"down":
			return free and (build.aimed_object.begins_with("cell|") or build.aimed_object.begins_with("piece|")) and not build.edits._done.is_empty()
		"undo":
			return build.edits._done.size() >= 3
		"paint":
			return build.aimed_object.begins_with("piece|") and Structures.pieces.size() >= 6
		"copy":
			return free and Factory.machines.size() >= 14 and build.aimed_object.begins_with("cell|")
		"map":
			return free and _far() > 150.0
		"make":
			return free and Quests.looking_for != "" and Factory.recipe_for(Quests.looking_for) != "" and HandMagic.why_not(Quests.looking_for) == ""
		"finder":
			return free and out and Quests.looking_for == "" and _short_of_something()
		"wheel":
			return free and out and (Town.hour() >= 19.5 or Town.hour() < 5.0)
		"graces":
			return free and _somebody_near()
		"wardrobe":
			return free and player.global_position.distance_to(Town.door("tailor")[0]) < 9.0
		"photo":
			return free and out and knows("run") and Town.hour() > 17.6 and Town.hour() < 19.0
	return false


## What can be seen to have been done, rather than pressed.
func _did(what: String) -> bool:
	match what:
		"slant":
			return build.slant
		"loose":
			return build.loose
		"size":
			return build.is_decor(build.tool) and build.decor_size != 1.0
		"more":
			return build.again
		"row":
			return build._lay.size() > 1 or build._drag_ghosts.size() > 1
		"away":
			return _tool == "" and Input.is_action_pressed("tool_none")
		"sides":
			return build.has_aim and _several(build.aimed_cell) and FlowArrows.ribbons_into(build.aimed_cell) >= 2
		"pile":
			return build.has_aim and Factory.machines.has(build.aimed_cell) and Factory.pile(build.aimed_cell).size() > 1
		"signs":
			return build.has_aim and _view()._signs.has(build.aimed_cell) and _sign_near(12.0)
		"store":
			return get_tree().root.find_child("MilestonePanel", true, false).is_open()
		"broom":
			return player.flying
		"glide":
			return player.gliding and Vector2(player.velocity.x, player.velocity.z).length() > 3.0 and player._in_air > 2.5
		"down":
			return Input.is_action_pressed("remove") and build.tool == "" and not build.edits._done.is_empty()
		"make":
			return _made
	return false


## Something that the story or a request asks for has to be fetched from a walk away.
func _short_of_something() -> bool:
	return hud._way_name != "" and Factory.ITEMS.values().any(func(i: Dictionary) -> bool: return i.name == hud._way_name) and _far() > 45.0


func _view() -> FactoryView:
	return main.get_node("FactoryView")


func _sign_near(within: float) -> bool:
	return Settings.values.stuck_signs and _view()._signs.values().any(func(s: Node3D) -> bool: return s.global_position.distance_to(player.global_position) < within)


## Whether what stands there is making something out of more than one thing.
func _several(cell: Vector2i) -> bool:
	var m: Dictionary = Factory.machines.get(cell, {})
	return m.get("selected_recipe", "") != "" and Factory.RECIPES[m.selected_recipe]["in"].size() > 1


func _somebody_near() -> bool:
	return get_tree().get_nodes_in_group("npc").any(func(n: Node3D) -> bool: return n.visible and Town.met(n.id) and n.global_position.distance_to(player.global_position) < 5.0)
