extends SceneTree
## Headless test for the wand about the house: lamps go out and stay out in a save, watered plants get
## ahead once a day, and a room can be told to tidy itself.
## Run: godot --headless --path . -s res://tests/test_everyday.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


class Hand extends Node:
	var has_aim := true
	var tool := ""
	var player: Node3D
	var aim_point := Vector3.ZERO
	var aimed_object := ""
	var said := ""
	var casts := 0
	func _cast(_how: String, _glow := Color.WHITE) -> void: casts += 1
	func say(text: String) -> void: said = text


func _init() -> void:
	await process_frame
	var town: Node = root.get_node("Town")
	var decor: Node = root.get_node("Decor")
	var magic: GDScript = load("res://scripts/build/everyday_magic.gd")
	town.debug_clock_frozen = true
	town.minutes = 600.0
	var view: Node3D = load("res://scripts/build/decor_view.gd").new()
	root.add_child(view)
	var hand := Hand.new()
	hand.player = load("res://scripts/player/player.gd").new()
	root.add_child(hand.player)
	root.add_child(hand)
	var lamp: int = decor.place("floor_lamp", Vector3(1, 0, 0), 0.0)
	var plant: int = decor.place("bed_lavender", Vector3(2, 0, 0), 0.0)
	var bed: int = decor.place("bed", Vector3(0, 0, 2), 0.0)
	var chair: int = decor.place("chair", Vector3(0, 0, 4), 0.0)

	hand.aimed_object = "decor|%d" % lamp
	_check(magic.hint(hand) == "LMB  Put it out" and magic.cast(hand) and decor.items[lamp].out, "a lamp can be put out")
	_check(view._nodes[lamp].find_children("*", "OmniLight3D", true, false).all(func(l): return not l.visible), "and it is dark")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(decor.to_save()))
	decor.from_save(saved)
	_check(decor.items[lamp].get("out", false) and magic.hint(hand) == "LMB  Light it", "a save keeps it out")
	_check(magic.cast(hand) and not decor.items[lamp].out, "and it can be lit again")

	hand.aimed_object = "decor|%d" % plant
	var was: float = decor.grown(plant)
	_check(magic.cast(hand) and decor.grown(plant) > was + 0.2, "water helps it along")
	var now: float = decor.grown(plant)
	_check(magic.cast(hand) and is_equal_approx(decor.grown(plant), now), "once a day")

	var hopped := []
	decor.charmed.connect(func(id): hopped.append(id))
	hand.aimed_object = "decor|%d" % bed
	_check(magic.hint(hand) == "LMB  Tidy the room" and magic.cast(hand) and chair in hopped and bed in hopped, "the room straightens itself")
	hand.aimed_object = "decor|%d" % chair
	_check(magic.on(hand) == "" and not magic.cast(hand), "a chair is only a chair")

	hand.aimed_object = ""
	hand.aim_point = town.FLOWER_BEDS[0]
	hand.player.global_position = hand.aim_point
	town.friendship.juniper = 4
	var warm: float = town.warmth("juniper")
	_check(magic.cast(hand) and town.warmth("juniper") > warm, "Juniper is glad of it")
	warm = town.warmth("juniper")
	_check(magic.cast(hand) and is_equal_approx(town.warmth("juniper"), warm), "once a day, too")
	hand.tool = "ribbon"
	_check(not magic.cast(hand), "not with a tool out")

	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
