class_name SchoolLesson
extends Node3D
## The lesson on the dais of the potions classroom. The recipe on the board is Basil's, and it has everything in
## it but the order. The cauldron says what it wants next to whoever listens; the first Storm Lamp comes out of it.

signal said(text: String)

const DESK := Vector3(6.9, 0.93, -4.70)
const POT := Vector3(8.9, 0.16, -4.85)
const JARS := ["moonpetal", "glass_jar", "stormglass", "moon_dew"]
const GLASSES := 2           # strokes of Stormglass that go in, out of her own bag
## In order: [what goes in, what the pot is like before, what it does after, its colour then].
const STEPS := [
	["stormglass", "It's dark, and it's dull, and it crackles when you lean in, hoping. It wants something to crackle WITH", "It jumps. There's thunder, about the size of a cough", Color("8fb4ff")],
	["moon_dew", "It's spitting. It's much too hot, and it knows it, and it's embarrassed", "It sighs, and lets its shoulders down", Color("a8ecff")],
	["moonpetal", "It's calm now, but it's gone rather quiet. It smells like a room that nobody opens the window in", "It hums. It's a tune. You nearly know it", Color("d8b8ff")],
	["glass_jar", "It's glowing, and it's climbing up the side to look over. It would like to be put in something, and carried about", "It pours itself", Color("fff0b0")],
]
const BOARD := ["On the Board, in Chalk", "STORM LAMP (IT CANNOT BE PUT OUT!!!)\n\nYou will need:\n\n   one jar\n   one moonpetal\n   about a cup of moon dew\n   two stormglass\n\nPut everything in. NOT all at once. NOT like Tuesday.\n\nI've forgotten the order. It isn't my fault. Somebody was talking.\n\n— Basil\n\nUnderneath, in a very neat hand:\n\n“Then perhaps I should ask the pot, Basil. — C.”"]

var _jars := {}
var _brew: MeshInstance3D
var _glow: OmniLight3D


static func step() -> int:
	for i in STEPS.size():
		if not StoryState.has_flag("lesson:%d" % i):
			return i
	return STEPS.size()


static func ready_for() -> bool:
	return Glasshouse.done() and step() < STEPS.size()


func _ready() -> void:
	for i in JARS.size():
		var id: String = JARS[i]
		var at := DESK + Vector3(-0.42 + 0.28 * i, 0, 0.06)
		var jar := _jar(Factory.ITEMS[id].color)
		jar.position = at
		add_child(jar)
		_jars[id] = jar
	_brew = Palette.cyl(0.33, 0.33, 0.02, Color("4a4a72"), POT + Vector3(0, 0.695, 0), true)
	add_child(_brew)
	_glow = OmniLight3D.new()
	_glow.position = POT + Vector3(0, 1.1, 0)
	_glow.omni_range = 3.0
	_glow.light_energy = 0.9
	add_child(_glow)
	_colour()


func _jar(tint: Color) -> Node3D:
	var root := Node3D.new()
	root.add_child(Palette.cyl(0.075, 0.085, 0.17, tint, Vector3(0, 0.09, 0), true))
	root.add_child(Palette.cyl(0.06, 0.06, 0.035, Color("b98552"), Vector3(0, 0.19, 0)))
	return root


func _colour() -> void:
	var i := step()
	var tint: Color = Color("4a4a72") if i == 0 else STEPS[i - 1][3]
	_brew.material_override = Palette.toon(tint, 1.0, true)
	_glow.light_color = tint


func hint(what: String) -> String:
	if what == "brew":
		return "E  Listen to the pot" if ready_for() else "It's bubbling to itself"
	var id := what.get_slice(":", 1)
	return "E  Put in the %s" % Factory.ITEMS[id].name if ready_for() else Factory.ITEMS[id].name


func use(what: String) -> void:
	if not ready_for():
		said.emit("Somebody will want that for a lesson" if step() < STEPS.size() else "The pot has said all that it wanted to")
		return
	var i := step()
	if what == "brew":
		Sound.at("bubble", global_position + POT, -5.0, 0.1)
		said.emit(STEPS[i][1])
		return
	var id := what.get_slice(":", 1)
	if id != STEPS[i][0]:
		Sound.at("bubble", global_position + POT, -2.0, 0.3)
		said.emit("It goes grey, and says “blup”, and hands it back. Not that. Not yet")
		return
	if id == "stormglass" and not Factory.bag_missing({"stormglass": GLASSES}).is_empty():
		said.emit("There's none in the jar. It would have to be your own: %d Stormglass from the glasshouse, in your bag" % GLASSES)
		return
	if id == "stormglass":
		Factory.spend({"stormglass": GLASSES})
	StoryState.set_flag("lesson:%d" % i)
	_colour()
	Sound.at("glass", global_position + POT, -5.0, 0.1)
	said.emit(STEPS[i][2])
	if step() == STEPS.size():
		Factory.add_items("storm_lamp", 1)
		StoryState.set_flag("storm_lamp")
		await get_tree().create_timer(2.4).timeout
		Sound.play("reward", -7.0)
		said.emit("A Storm Lamp, that nothing can put out. Garrick, up at the old mine, would know what it's for")
