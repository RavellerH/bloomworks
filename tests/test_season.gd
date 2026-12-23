extends SceneTree
## Headless test for the seasons: each ends with its festival, they come round in turn, everything they
## need is there, and people mention the change once each time.
## Run: godot --headless --path . -s res://tests/test_season.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var town: Node = root.get_node("Town")
	var festival: Node = root.get_node("Festival")
	var season: GDScript = load("res://scripts/town/season.gd")
	var view: GDScript = load("res://scripts/town/season_view.gd")
	town.debug_clock_frozen = true
	for day in range(7, 60):
		if festival.is_day(day):
			_check(season.on_day(day) == festival.kind_on(day), "day %d is in the season of its festival" % day)
			_check(season.on_day(day + 1) != season.on_day(day), "and the next one begins the morning after")
	for kind: String in season.ALL:
		_check(ResourceLoader.exists("res://assets/sites/%s.glb" % view.DOOR[kind]) and ResourceLoader.exists("res://assets/sites/season_wreath_%s.glb" % kind), "%s: something to put out" % kind)
		for hat: String in season.ALL[kind].hats:
			_check(hat == "" or ResourceLoader.exists("res://assets/characters/hats/%s.glb" % hat), "%s: %s" % [kind, hat])
		for id: String in season.SAYS[kind]:
			_check(town.NPCS.has(id), "%s: %s lives here" % [kind, id])
	town.minutes = 13 * 1440.0 + 600.0
	_check(season.now() == "harvest" and season.word("bramble") != "" and season.word("bramble") == "", "said once")
	town.minutes = 33 * 1440.0 + 600.0
	_check(season.now() == "harvest" and season.word("bramble") != "", "and again when it comes round")

	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
