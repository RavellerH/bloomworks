extends SceneTree
## Headless test for the weather's calendar.
## Run: godot --headless --path . -s res://tests/test_weather.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var w: Node = root.get_node("Weather")
	var town: Node = root.get_node("Town")
	var festival: Node = root.get_node("Festival")
	town.debug_clock_frozen = true
	for n in 6:
		_check(w.kind_of(n) in ["clear", "breeze"], "the first day is fair")
	var seen := {}
	for n in range(6, 600):
		var kind: String = w.kind_of(n)
		_check(kind == w.kind_of(n), "a day keeps its weather")
		seen[kind] = seen.get(kind, 0) + 1
		if festival.is_day(n / 6 + 1) and n % 6 >= 3:
			_check(kind == "clear", "festival evenings are dry")
		if kind == "mist":
			_check(n % 6 == 1, "mist comes in the morning")
	_check(seen.size() == w.KINDS.size(), "every kind comes round, not just %s" % [seen])
	_check(seen.rain > 15 and seen.rain < 65, "rain once in a while, not %d times in 594" % seen.rain)

	var wet := -1
	for n in range(6, 600):
		if n % 6 == 2 and w.kind_of(n) == "rain" and w.kind_of(n + 1) in ["clear", "clouds"]:
			wet = n
			break
	town.minutes = wet * w.SPELL + w.SPELL - 1.0
	_check(is_equal_approx(w.amount("rain"), 1.0) and w.rainbow() == 0.0, "raining, and no rainbow yet")
	town.minutes += 1.0
	_check(w.amount("rain") > 0.95, "the change starts gently")
	town.minutes += w.TURN
	_check(w.amount("rain") < 0.05 and w.rainbow() > 0.9, "a rainbow after the rain")
	town.minutes += w.TURN * 4.0
	_check(w.rainbow() == 0.0, "which goes again")

	if _failures.is_empty():
		print("PASS test_weather")
	else:
		for failure in _failures:
			print("FAIL ", failure)
	quit()
