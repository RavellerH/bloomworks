extends SceneTree
## Headless test for wild flowers and bouquets: patches, picking, meanings, what everybody longs to hear, save.
## Run: godot --headless --path . -s res://tests/test_flowers.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var flowers: Node = root.get_node("Flowers")
	var factory: Node = root.get_node("Factory")
	var town: Node = root.get_node("Town")
	var hearts: Node = root.get_node("Hearts")
	town.debug_clock_frozen = true
	town.minutes = 600.0
	for flower: String in flowers.LANGUAGE:
		var wild: bool = flowers.LANGUAGE[flower][0] != ""
		_check(factory.ITEMS.has(flower) and (factory.ITEMS[flower].kind == "flower") == wild, "%s is real" % flower)
		var n: int = flowers.spots().keys().filter(func(p): return flowers.flower_of(p) == flower).size()
		_check((n >= 4) == wild, "%s: enough patches (%d)" % [flower, n])
		_check(not wild or (ResourceLoader.exists("res://assets/sites/flower_%s.glb" % flower) and ResourceLoader.exists("res://assets/ui/icons/item_%s.png" % flower)), "%s can be seen" % flower)
	for patch: String in flowers.spots():
		_check(flowers.spots()[patch].y > Island.SEA_LEVEL, "%s grows on dry land" % patch)
	for flower: String in flowers.NEAR_HOME:
		_check(flowers.spots().has("%s:%d" % [flower, flowers.PATCHES]), "%s grows near home, too" % flower)
	for id in town.NPCS:
		_check(flowers.LONGED_FOR.has(id) and flowers.LANGUAGE.has(flowers.LONGED_FOR[id][0]), "%s longs to hear something" % id)

	var patch: String = flowers.spots().keys()[0]
	_check(flowers.pick(patch) and not flowers.pick(patch) and factory.totals[flowers.flower_of(patch)] == 3, "picked once a day")
	town.minutes += 1440.0
	_check(flowers.in_bloom(patch), "back the next morning")
	factory.totals = {"rose": 4, "sunflower": 2, "poppy": 1}
	_check(flowers.message(["rose", "rose", "poppy"]) == "You're dear to me. Thank you. For all of it.", "says each thing once")
	_check(flowers.give("pim", ["rose", "poppy"]) == "" and flowers.give("pim", ["poppy", "poppy", "rose"]) == "", "three flowers that she has")
	_check(flowers.give("pim", ["sunflower", "rose", "poppy"]) == flowers.LONGED_FOR.pim[1] and town.friendship.pim >= 3 and factory.totals.rose == 3, "what Pim needed to be told")
	_check(flowers.give("pim", ["rose", "rose", "rose"]) == "", "one gift a day")
	_check(flowers.give("orin", ["rose", "rose", "rose"]) in flowers.ROSES.candidate, "a rose for Orin")
	hearts.stages = {"orin": "courting"}
	factory.totals = {"rose": 3, "sunflower": 3}
	town.minutes += 1440.0
	_check(flowers.give("orin", ["rose", "rose", "rose"]) in flowers.ROSES.sweetheart, "a rose for a sweetheart")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(flowers.to_save()))
	flowers.from_save({})
	_check(flowers.picked.is_empty() and flowers.bouquets == 0, "an old save has none")
	flowers.from_save(kept)
	_check(flowers.bouquets == 3 and flowers.picked.has(patch), "kept in a save")
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
