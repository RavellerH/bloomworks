class_name Guide
extends Node3D
## A new player's first steps, from walking to the first Moon Potion and the broom. It watches what
## is really there, so steps can be done early, out of order or somewhere else, and it shows the
## next piece as a green shape where it would fit. The HUD shows the words; Backspace puts it away.

const STEPS := ["walk", "gather", "gatherer", "ribbon", "cauldron", "chest", "brew", "take", "fly"]
const WORDS := {
	"meadow": "Your grandmother's workshop stood in the meadow. Pick some of the pale Moonpetals there, and we'll see",
	"walk": "Welcome to your grandmother's workshop. Have a look round",
	"gather": "Point the dot at the pale flowers and pick some Moonpetals",
	"gatherer": "Now let a Sprout Gatherer do the picking. Set it down on the green shape",
	"ribbon": "Petals need somewhere to go. Lead them along with ribbons",
	"cauldron": "Put a cauldron at the end. It works out the rest by itself",
	"chest": "Two more ribbons, and a chest to catch what comes out",
	"brew": "Petals in, potions out. Watch it work for a moment",
	"take": "Your first Moon Potion! Open the chest and take it",
	"fly": "That's all there is to it. Your broom is ready when you are",
}
const PICK := 3
const GREEN := Color("7dffb2")

var player: CharacterBody3D
var build: Node
var main: Node
var welcome: Welcome       # her first day, before any of this
var _first := false        # the first day is what is showing
var step := ""
var _start := Vector3.INF
var _look := 0.0
var _picked := 0
var _where := Vector3.INF
var _shown := ""
var _shapes: Node3D
var _arrow: Node3D
var _wait := 0.0


func _ready() -> void:
	_shapes = Node3D.new()
	add_child(_shapes)
	_arrow = Node3D.new()
	add_child(_arrow)
	_arrow.add_child(Palette.cyl(0.30, 0.0, 0.5, Color("ffd873"), Vector3.ZERO, true))
	_arrow.add_child(Palette.cyl(0.11, 0.11, 0.4, Color("ffd873"), Vector3(0, 0.42, 0), true))
	_arrow.visible = false
	build.gathered.connect(func(_id: String): _picked += 1)


func on() -> bool:
	return step != ""


## The keys for this step, as [key, words] pairs.
func keys() -> Array:
	if _first:
		return welcome.keys()
	match step:
		"walk":
			return [["W A S D", "Walk"], ["Mouse", "Look"]]
		"gather":
			return [["E", "Pick  (%d of %d)" % [mini(_picked, PICK), PICK]]]
		"gatherer":
			return [_tool("gatherer"), ["LMB", "Set it down"]]
		"ribbon":
			return [_tool("ribbon"), ["LMB", "Set it down"], ["R", "Turn it"]]
		"cauldron":
			return [_tool("cauldron"), ["LMB", "Set it down"]]
		"chest":
			return [_tool("ribbon"), _tool("chest"), ["LMB", "Set it down"]]
		"take":
			return [["Q", "Empty your hands"], ["E", "Open the chest"]]
		"fly":
			return [["F", "Broom"], ["Space", "Up"], ["Ctrl", "Down"]]
	return []


func _tool(id: String) -> Array:
	var i: int = build.hotbar.find(id)
	return [str(i + 1) if i >= 0 else "Tab", Factory.MACHINES[id].name]


func words() -> String:
	if _first:
		return welcome.words()
	return WORDS.get("meadow" if step == "gather" and StoryState.has_flag("welcome") else step, "")


func title() -> String:
	if _first:
		return welcome.title()
	if StoryState.has_flag("welcome"):   # she has walked and flown already
		return "The workshop  ·  %d of %d" % [STEPS.find(step), STEPS.size() - 2]
	return "First steps  ·  %d of %d" % [STEPS.find(step) + 1, STEPS.size()]


func target() -> Vector3:
	return _where


func skip() -> void:
	StoryState.set_flag("guide_done")
	_show("", [])


func _unhandled_input(event: InputEvent) -> void:
	if on() and event.is_action_pressed("skip_guide"):
		skip()
		build.say("Tips put away. H shows the keys, any time")


func _process(delta: float) -> void:
	if _arrow.visible:
		_arrow.position.y = _where.y + 2.5 + sin(Time.get_ticks_msec() * 0.004) * 0.2
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.15
	if not main.playing or main._scene.playing() or Cloudmere.up(player.global_position) or build.cloud.on() or StoryState.has_flag("guide_done"):
		if on():
			_show("", [])
		return
	_first = welcome.step() != "" and best_line().is_empty()
	if _first:
		_show(welcome.step(), [], welcome.target())
		return
	if StoryState.has_flag("pim_delivery_done"):
		skip()
		return
	_watch()


func _watch() -> void:
	if _start == Vector3.INF:
		_start = player.global_position
		_look = player._yaw.rotation.y
		build.dir = 1
	if not StoryState.has_flag("guide_walked") and not StoryState.has_flag("welcome"):
		if player.global_position.distance_to(_start) < 3.0 or absf(angle_difference(player._yaw.rotation.y, _look)) < 0.25:
			_show("walk", [])
			return
		StoryState.set_flag("guide_walked")
	var line := best_line()
	if line.is_empty():
		if _picked < PICK:
			_show("gather", [], _patch())
		else:
			_show("gatherer", [["gatherer", _spot(), 1]])
		return
	if line.has("next") and not StoryState.has_flag("first_potion_brewed"):
		var kinds: Array = line.next.map(func(piece: Array): return piece[0])
		_show("chest" if "chest" in kinds else ("cauldron" if "cauldron" in kinds and kinds.size() == 1 else "ribbon"), line.next)
	elif not StoryState.has_flag("first_potion_brewed"):
		_show("brew", [], _over(line.pot))
	elif int(Factory.totals.get("moon_potion", 0)) == 0 and not StoryState.has_flag("guide_taken") and _chest_with_potion() != Vector3.INF:
		_show("take", [], _chest_with_potion())
	elif StoryState.has_flag("welcome"):
		skip()
		build.say("That's the workshop awake again. It will go on by itself while you're out")
	elif not player.flying:
		StoryState.set_flag("guide_taken")
		_show("fly", [])
	else:
		skip()
		build.say("Up you go. Moonwell is just to the north")


## The furthest along of the lines that start at a gatherer on Moonpetals: {} for none, else with
## `next`, the pieces still wanted as [machine, cell, direction], and `pot`, its cauldron.
static func best_line() -> Dictionary:
	var best := {}
	var most := -1
	for cell: Vector2i in Factory.machines:
		var def: Dictionary = Factory.MACHINES[Factory.machines[cell].type]
		if not def.has("gathers") or Factory.source_at(cell) != "moonpetal":
			continue
		var line := {}
		var first := _follow(cell)
		var score := mini(first.ribbons, 2)
		if _is(first.end, "cauldron"):
			line.pot = first.end
			var second := _follow(first.end)
			score = 3 + mini(second.ribbons, 2)
			if _keeps(second.end):
				score = 6
			else:
				line.next = _wanted(second, "chest")
		else:
			line.next = _wanted(first, "cauldron")
		if score > most:
			most = score
			best = line
	return best


## Whether a potion can be kept there.
static func _keeps(cell: Vector2i) -> bool:
	var def: Dictionary = Factory.MACHINES[Factory.machines[cell].type] if Factory.machines.has(cell) else {}
	return def.has("capacity") and not def.has("accepts_kind")


static func _is(cell: Vector2i, type: String) -> bool:
	return Factory.machines.has(cell) and Factory.machines[cell].type == type


## Where the ribbons out of a machine lead: how many there are, the cell they end at, and which way they point.
static func _follow(cell: Vector2i) -> Dictionary:
	var way: int = Factory.machines[cell].dir
	var at := cell + Factory.DIRS[way]
	var count := 0
	while count < 60 and Factory.machines.has(at) and Factory.MACHINES[Factory.machines[at].type].has("speed"):
		way = Factory.machines[at].dir
		at += Factory.DIRS[way]
		count += 1
	return {"ribbons": count, "end": at, "way": way}


static func _wanted(run: Dictionary, goal: String) -> Array:
	var out := []
	var at: Vector2i = run.end
	for i in maxi(2 - int(run.ribbons), 0):
		out.append(["ribbon", at, run.way])
		at += Factory.DIRS[run.way]
	if out.is_empty() or goal == "chest":
		out.append([goal, at, run.way])
	return out


## The Moonpetals nearest the workshop, and the cell at their edge with room beside it.
func _patch() -> Vector3:
	var cell := _spot()
	return Factory.cell_to_world(cell)


func _spot() -> Vector2i:
	var best := Vector2i.ZERO
	var near := INF
	for cell: Vector2i in Factory.source_nodes:
		if Factory.source_nodes[cell] != "moonpetal" or Factory.machines.has(cell) or Factory.source_nodes.has(cell + Vector2i.RIGHT):
			continue
		var d := Factory.cell_to_world(cell).distance_to(Vector3(0, 0, -7))
		if d < near:
			near = d
			best = cell
	return best


func _over(cell: Vector2i) -> Vector3:
	return Factory.cell_to_world(cell) + Vector3.UP * Factory.height_of(cell)


func _chest_with_potion() -> Vector3:
	for cell: Vector2i in Factory.machines:
		if int(Factory.machines[cell].get("contents", {}).get("moon_potion", 0)) > 0:
			return _over(cell)
	return Vector3.INF


func _show(which: String, pieces: Array, at := Vector3.INF) -> void:
	step = which
	_where = at if pieces.is_empty() else Factory.cell_to_world(pieces[0][1])
	_arrow.visible = _where != Vector3.INF
	if _arrow.visible:
		_arrow.position = _where + Vector3(0, 2.5, 0)
	var key := str(pieces)
	if key == _shown:
		return
	_shown = key
	for c in _shapes.get_children():
		c.queue_free()
	for piece: Array in pieces:
		var shape := FactoryView.build_machine_mesh(piece[0])
		shape.position = Factory.cell_to_world(piece[1]) + Vector3(0, 0.02, 0)
		shape.rotation.y = FactoryView.dir_to_yaw(piece[2])
		for part: MeshInstance3D in shape.find_children("*", "MeshInstance3D", true, false):
			part.material_override = Palette.toon(GREEN, 0.4)
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shapes.add_child(shape)
