extends SceneTree
## Headless test for the town: schedules, places, routes, talking, friendship and save/load.
## Run: godot --headless --path . -s res://tests/test_town.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var town: Node = root.get_node("Town")

	# Every NPC's schedule names real places, and every place resolves.
	for id in town.NPCS:
		for entry in town.NPCS[id].schedule:
			var p: String = entry[1]
			var kind := p.get_slice(":", 0)
			_check(kind in ["front", "inside", "stall", "seat", "plaza", "garden"], "%s: unknown place %s" % [id, p])
			if kind in ["front", "inside"]:
				_check(town.BUILDINGS.has(p.get_slice(":", 1)), "%s: unknown building in %s" % [id, p])
			_check(entry[2] in ["idle", "talk", "sit", "kneel"], "%s: unknown activity %s" % [id, entry[2]])
		_check(town.BUILDINGS.has(town.NPCS[id].home), "%s: home exists" % id)

	# Clock and schedule lookup.
	town.minutes = 12.5 * 60.0
	_check(town.scheduled("pim") == ["seat:0", "sit"], "pim lunches at the café")
	town.minutes = 23.0 * 60.0
	_check(town.scheduled("pim")[0] == "inside:house1", "pim is home at night")
	_check(town.day() == 1 and town.clock_text() == "Day 1  23:00", "clock text")

	# Doors sit on the building edge; the front is outside, the route goes through the door.
	var front: Vector3 = town.place("front:cafe")[0]
	var inside: Vector3 = town.place("inside:cafe")[0]
	_check(front.z > inside.z, "café front is south of its middle")
	var route: Array[Vector3] = town.route("inside:house1", "front:cafe")
	_check(route.size() == 3 and route[-1].is_equal_approx(front), "route leaves home through the door")

	# Talking: friendship grows once per day, lines cycle, fashion folk notice outfits.
	town.minutes = 9.0 * 60.0
	var hello: String = town.talk("odile", "Moonlit Witch")
	_check(hello.contains("Odile"), "first talk introduces")
	_check(town.talk("odile", "Moonlit Witch").contains("Moonlit Witch"), "tailor notices the outfit")
	_check(town.friendship.odile == 1, "one point per day")
	town.minutes += 24.0 * 60.0
	town.talk("odile", "Herbalist")
	_check(town.friendship.odile == 2, "next day adds a point")

	# Save/load through JSON.
	var json := JSON.stringify(town.to_save())
	town.from_save({})
	_check(town.friendship.is_empty(), "from_save clears")
	town.from_save(JSON.parse_string(json))
	_check(town.friendship.odile == 2 and town.friendship.odile is int, "friendship survives as int")
	_check(town.day() == 2, "day survives")

	if _failures.is_empty():
		print("PASS")
		quit(0)
	else:
		for f in _failures:
			print("FAIL: ", f)
		quit(1)
