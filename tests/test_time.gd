extends SceneTree
## Headless test for the clock: an unhurried day, slower where she'd like to stay, a festival that ends when
## she leaves it, and a workshop that takes no notice of any of it.
## Run: godot --headless --path . -s res://tests/test_time.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var town: Node = root.get_node("Town")
	var festival: Node = root.get_node("Festival")
	var settings: Node = root.get_node("Settings")
	town.set_process(false)
	settings.values.day_span = settings.DEFAULTS.day_span
	var hour := func(at: float) -> float:      # real seconds that a game hour takes from there
		town.minutes = at
		town.pace = 1.0
		for i in 400:
			town._process(0.05)
		return 20.0 * 60.0 / (town.minutes - at)
	var usual: float = hour.call(1440.0 + 600.0)
	_check(absf(usual * 24.0 / 60.0 - 30.0) < 0.5, "a day takes half an hour (%.1f)" % (usual * 24.0 / 60.0))
	var her := CharacterBody3D.new()
	her.set_script(load("res://tests/stand_in.gd"))
	root.add_child(her)
	town.witch = her
	her.global_position = Vector3(400, 0, 400)
	_check(absf(hour.call(1440.0 + 600.0) - usual) < 1.0, "in the morning it goes as it goes")
	_check(hour.call(1440.0 + 17.6 * 60.0) > usual * 1.7, "a sunset waits for whoever stops to look")
	her.velocity = Vector3(4, 0, 0)
	_check(absf(hour.call(1440.0 + 17.6 * 60.0) - usual) < 1.0, "but not for whoever runs past")
	her.controls_locked = true
	_check(hour.call(1440.0 + 600.0) > usual * 2.2, "a talk doesn't use up the day")
	her.controls_locked = false
	var start: float = (festival.FIRST - 1) * 1440.0
	her.global_position = town.PLAZA
	_check(festival.is_day(festival.FIRST) and hour.call(start + 19.0 * 60.0) > usual * 2.2, "nor does a festival hurry her")
	var closes: float = start + float(festival.about().closes) * 60.0
	town.minutes = closes - 4.0
	for i in 3000:
		town._process(0.05)
	_check(town.held and festival.is_open() and town.minutes < closes, "it goes on while she's there")
	her.global_position = Vector3(400, 0, 400)
	for i in 400:
		town._process(0.05)
	_check(not town.held and not festival.is_open(), "and is over once she has gone")
	var sources := ""
	for f in DirAccess.get_files_at("res://scripts/factory"):
		if f.begins_with("factory_sim") and f.ends_with(".gd"):
			sources += FileAccess.get_file_as_string("res://scripts/factory/" + f)
	_check(sources != "" and not sources.contains("Town.pace") and not sources.contains("Town.minutes"), "the workshop keeps its own time")
	town.witch = null
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
