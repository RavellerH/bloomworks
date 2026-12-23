class_name SaltGate
extends Node3D
## The doors of the Pearl Hall, at the head of the drowned town's square. Three growths of salt hold them
## shut, and before each stands a stone with a few lines cut in it. Every one of them is about a potion;
## poured out before the stone, the right one melts the salt, and any other is handed back.
## Stands in the hall's own space: the doors look along +Z.

signal said(text: String)
signal page(content: Array)

const MODELS := "res://assets/sites/%s.glb"
## [the potion it means, what is written on the stone].
const STONES := [
	["moon_potion", "Every witch's first, and most of them never forget it.\n\nOne flower. One night. One pot.\n\nBring me the evening you began."],
	["glowcap_salve", "I grow in rings and I'm not a dance.\nI shine and I'm not a star.\nRub me where it hurts.\n\nTwo of me went into the pot to make this one."],
	["dew_tonic", "Boil the moon until it sweats. Catch what runs down the glass.\n\nThat isn't it yet. It wants a little light from underground to keep it company.\n\nThen it's good for the morning after anything."]]
const PLACES := [Vector3(-2.7, 0, 7.4), Vector3(0, 0, 8.4), Vector3(2.7, 0, 7.4)]
const COLD := ["The Sea Cauldron", "It's as wide as a room, and cold right down to its feet.\n\nRound the rim somebody has cut one line, over and over, until it came back to where it began:\n\nall the colours at once and the sea will do the rest all the colours at once and the sea will do the rest all the colours at once and"]

var player: CharacterBody3D
var held := 0
var _crusts: Array[Node3D] = []
var _left: Array[float] = [1.0, 1.0, 1.0]
var _leaves: Array[Node3D] = []
var _bars: CollisionShape3D
var _wide := 0.0


func _ready() -> void:
	for i in STONES.size():
		var stone := _stand("salt_stone", PLACES[i], self)
		stone.rotation.y = -PLACES[i].x * 0.12
		_touch(stone, "salt:%d" % i, Vector3(0.9, 1.5, 0.6), Vector3(0, 0.75, 0))
		var crust := _stand("salt_crust", Vector3([-0.75, 0.05, 0.78][i], [0.75, 2.55, 1.0][i], 4.35), self)
		crust.rotation = Vector3(0.1 * i, 0.3 * i, [0.0, 1.9, 3.9][i])
		_crusts.append(crust)
	for s: float in [-1.0, 1.0]:
		var leaf := _stand("hall_leaf", Vector3(s * 1.18, 0.48, 3.98), self)
		leaf.scale.x = -s
		_leaves.append(leaf)
	var body := StaticBody3D.new()
	_bars = CollisionShape3D.new()
	_bars.shape = BoxShape3D.new()
	_bars.shape.size = Vector3(2.6, 4.2, 0.5)
	body.add_child(_bars)
	body.position = Vector3(0, 2.2, 4.0)
	add_child(body)
	for k in 14:   # the wall, but for the doorway
		var a := (k + 0.5) * TAU / 14.0
		if absf(angle_difference(a, PI / 2.0)) < 0.36:
			continue
		var wall := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(0.6, 6.2, 1.9)
		wall.add_child(shape)
		wall.position = Vector3(cos(a) * 4.15, 3.1, sin(a) * 4.15)
		wall.rotation.y = -a
		add_child(wall)
	var pot := _stand("sea_cauldron", Vector3(0, 0.48, -0.9), self)
	_touch(pot, "saltpot", Vector3(3.6, 2.0, 3.6), Vector3(0, 1.0, 0))
	for i in STONES.size():
		if melted(i):
			_left[i] = 0.0


func _stand(model: String, at: Vector3, on: Node3D) -> Node3D:
	var node := ShopInteriors.furnish((load(MODELS % model) as PackedScene).instantiate(), Transform3D(Basis(), at), 1, true)
	on.add_child(node)
	return node


func _touch(on: Node3D, what: String, size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 3
	body.set_meta("deep", what)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	on.add_child(body)


static func melted(i: int) -> bool:
	return StoryState.has_flag("salt_%d" % i)


static func open() -> bool:
	return melted(0) and melted(1) and melted(2)


## The potions in the bag, in the order the game knows them.
static func potions() -> Array:
	return Factory.ITEMS.keys().filter(func(id: String) -> bool: return Factory.ITEMS[id].kind == "potion" and int(Factory.totals.get(id, 0)) > 0)


func hint(what: String) -> String:
	if what == "saltpot":
		return "E  Look into it"
	var i := what.get_slice(":", 1).to_int()
	if melted(i) or not StoryState.has_flag("salt_read_%d" % i):
		return "E  Read the stone"
	var have := potions()
	if have.is_empty():
		return "E  Read the stone again"
	return "E  Pour out a %s" % Factory.ITEMS[have[held % have.size()]].name + ("   ·   R  Another potion" if have.size() > 1 else "") + "   ·   Shift+E  Read it again"


func use(what: String) -> void:
	if what == "saltpot":
		page.emit([COLD[0], COLD[1], {}])
		return
	var i := what.get_slice(":", 1).to_int()
	var have := potions()
	if melted(i) or have.is_empty() or Input.is_key_pressed(KEY_SHIFT) or not StoryState.has_flag("salt_read_%d" % i):
		StoryState.set_flag("salt_read_%d" % i)
		page.emit(["Cut in the stone", STONES[i][1], {}])
		return
	pour(i, have[held % have.size()])


func pour(i: int, potion: String) -> void:
	var at := to_global(PLACES[i] + Vector3(0, 1.2, 0))
	player.cast(at, "offer", Factory.ITEMS[potion].color)
	player._light._burst(at, Factory.ITEMS[potion].color, 20, 0.3, 1.2, Vector3(0, 0.5, 0), 0.09)
	Sound.at("bubble", at, -4.0, 0.1)
	if potion != STONES[i][0]:
		said.emit("The salt tastes it, thinks it over, and hands it back")
		return
	Factory.spend({potion: 1})
	StoryState.set_flag("salt_%d" % i)
	if not open():
		Sound.play("found", -9.0, 0.95)
		said.emit("One of the great crusts goes to nothing, all at once")
		return
	Sound.play("wish", -8.0)
	Sound.at("groan", to_global(Vector3(0, 2, 4)), 0.0, 0.02)
	said.emit("The last of the salt lets go. The doors of the Pearl Hall swing in")


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	for i in _crusts.size():
		_left[i] = move_toward(_left[i], 0.0 if melted(i) else 1.0, delta * 0.7)
		_crusts[i].visible = _left[i] > 0.01
		_crusts[i].scale = Vector3.ONE * maxf(_left[i], 0.01)
	_wide = lerpf(_wide, 1.0 if open() else 0.0, 1.0 - exp(-1.1 * delta))
	_leaves[0].rotation.y = _wide * 1.75
	_leaves[1].rotation.y = -_wide * 1.75
	_bars.disabled = _wide > 0.35
