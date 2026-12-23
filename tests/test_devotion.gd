extends SceneTree
## Headless test for the attentions of a sweetheart and for tea: words for each of the men, a morning in
## the workshop every third day, things that are really there, and lines for every guest.
## Run: godot --headless --path . -s res://tests/test_devotion.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var town: Node = root.get_node("Town")
	var hearts: Node = root.get_node("Hearts")
	var factory: Node = root.get_node("Factory")
	var he: GDScript = load("res://scripts/story/devotion.gd")
	var tea: GDScript = load("res://scripts/story/tea_party.gd")
	town.debug_clock_frozen = true
	for id: String in hearts.CANDIDATES:
		_check(he.HE.has(id), "%s has his ways" % id)
		for what: String in ["umbrella", "along", "night", "cold", "help"]:
			_check(str(he.HE[id].get(what, "")) != "", "%s: words for %s" % [id, what])
		for item: String in he.HE[id].brings:
			_check(factory.ITEMS.has(item), "%s brings %s" % [id, item])
	for id: String in town.NPCS:
		_check(tea.SAYS.has(id) and tea.SAYS[id].size() == 2, "%s has something to say over tea" % id)

	town.minutes = 2 * 1440.0 + 10.0 * 60.0
	_check(not he.helping("garrick") and he.help_line("garrick").is_empty(), "not before they are courting")
	hearts.stages = {"garrick": "courting"}
	_check(town.day() == 3 and town.scheduled("garrick")[0] == "yours:work" and town.place_name("yours:work") != "", "a morning in the workshop")
	var line: Array = he.help_line("garrick")
	_check(line.size() == 2 and int(factory.totals.stone) == 24 and he.help_line("garrick").is_empty(), "with something ready, once")
	town.minutes += 1440.0
	_check(town.scheduled("garrick")[0] != "yours:work", "not every day")
	_check(tea.friends().is_empty(), "nobody to ask yet")
	town.friendship = {"pim": 3, "odile": 2, "zahra": 9}
	_check(tea.friends().has("pim") and not tea.friends().has("odile"), "friends come to tea")

	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
