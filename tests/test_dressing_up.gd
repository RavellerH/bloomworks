extends SceneTree
## Headless test for what clothes are for: Odile's wishes (asked, answered by any change of clothes, with
## something kind to say about each colour and cut) and the places that dance when she turns round.
## Run: godot --headless --path . -s res://tests/test_dressing_up.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var town: Node = root.get_node("Town")
	var factory: Node = root.get_node("Factory")
	var wishes: GDScript = load("res://scripts/town/wishes.gd")
	var wardrobe: GDScript = load("res://scripts/player/wardrobe.gd")
	var stages: GDScript = load("res://scripts/world/stages.gd")
	town.debug_clock_frozen = true
	town.minutes = 10.0 * 60.0
	var colours := {}
	var cuts := {}
	for i in wardrobe.LOOKS.size():
		var look: Dictionary = wardrobe.ready_made(i)
		colours[wishes.colour_of(look)] = true
		cuts[wishes.cut_of(look)] = true
		for turn in 12:
			var words: String = wishes.sees(look, turn)
			_check(words.length() > 60 and words.length() < 330, "look %d, turn %d: %d letters" % [i, turn, words.length()])
	_check(colours.size() == wishes.COLOURS.size(), "every colour can be seen: %s" % [colours.keys()])
	_check(cuts.size() == wishes.CUTS.size(), "and every cut: %s" % [cuts.keys()])

	var plain: Dictionary = wardrobe.ready_made(0)
	var other: Dictionary = wardrobe.ready_made(5)
	_check(wishes.next("odile", plain).is_empty(), "not to a stranger")
	town.friendship.odile = 3
	_check(wishes.next("pim", plain).is_empty(), "only Odile asks")
	_check(wishes.next("odile", plain).say == wishes.ALL[0][0] and wishes.open_now() == wishes.ALL[0][1], "she asks")
	_check(wishes.next("odile", plain).is_empty(), "and waits")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(town.to_save()))
	town.from_save({})
	_check(wishes.open_now() == "", "a new game has no wish")
	town.from_save(saved)
	_check(wishes.open_now() != "" and wishes.next("odile", plain).is_empty(), "a save remembers it, and what she had on")
	var seen: Dictionary = wishes.next("odile", other)
	_check(seen.has("gives") and int(factory.totals[seen.gives.keys()[0]]) > 0 and wishes.open_now() == "", "anything else will do, and there's cloth for it")
	_check(wishes.next("odile", other).is_empty(), "not again at once")
	town.minutes += 1440.0 * wishes.EVERY
	_check(wishes.next("odile", other).say == wishes.ALL[1][0], "another in a few days")

	for id: String in stages.ALL:
		var at: Vector2 = stages.ALL[id][1]
		_check(stages.at(Vector3(at.x, 0, at.y)) == id and stages.SIZE.has(stages.ALL[id][3]), "%s is a place of its own" % id)
		_check(id == "lake" or Island.height(at.x, at.y) > -3.0, "%s is on the island" % id)
	_check(stages.at(Vector3(0, 0, 0)) == "", "the workshop isn't one")

	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
