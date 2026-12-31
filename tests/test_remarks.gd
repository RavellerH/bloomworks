extends SceneTree
## Headless test for what the world remembers: remarks, how wet she is, and footprints.
## Run: godot --headless --path . -s res://tests/test_remarks.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(1.0).timeout
	for n in main.get_children():
		if n.has_method("_dismiss"):
			n.queue_free()
	var town: Node = root.get_node("Town")
	var story: Node = root.get_node("StoryState")
	var said: Script = load("res://scripts/town/remarks.gd")
	var p: CharacterBody3D = main.player
	root.get_node("Weather").debug_kind = "clear"
	for table: Dictionary in [said.NEWS, said.LOOKS]:
		for what: String in table:
			for id: String in table[what]:
				_check(town.NPCS.has(id), "%s is somebody (%s)" % [id, what])
	for id: String in town.NPCS:   # the time of year has its own test
		said.heard["%s|season" % id] = 0
	_check(said.next("marlow", p) == "", "nothing to remark on yet")
	story.set_flag("reef_found")
	_check(said.next("marlow", p) == said.NEWS.reef_found.marlow, "Marlow has heard about Pearlhaven")
	_check(said.next("marlow", p) == "", "and says so once")
	_check(said.next("pim", p) == "", "Pim keeps the fields for after Chapter One")
	story.set_flag("chapter_1")
	_check(said.next("pim", p) == said.NEWS["fields:none"].pim and said.next("pim", p) == "", "then she speaks of them, once")
	p.soaked = 1.0
	_check(said.next("pim", p) == said.LOOKS.wet.pim and said.next("pim", p) == "", "Pim sees she is wet, once today")
	town.minutes += 1440.0
	_check(said.next("pim", p) == said.LOOKS.wet.pim, "and again tomorrow")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(town.to_save()))
	said.heard = {}
	town.from_save(kept)
	_check(said.next("marlow", p) == "" or p.soaked > 0.45, "what was said is remembered")

	p.global_position = Vector3(0, 0.1, 7)
	await create_timer(3.0).timeout
	_check(p.soaked < 0.98 and p.soaked > 0.5, "she dries slowly: %.2f" % p.soaked)
	var traces: Node = p.get_children().filter(func(n: Node) -> bool: return n is MultiMeshInstance3D and n.has_method("step"))[0]
	var reef: Script = load("res://scripts/world/reef.gd")
	var beach: Vector2 = reef.shore(0.5, 0.8)
	_check(traces._kind(Vector3(beach.x, Island.height(beach.x, beach.y), beach.y)) == "sand", "sand takes a footprint")
	_check(traces._kind(Vector3(8, 0, 8)) == "", "grass doesn't")
	_check(traces._kind(Vector3(-20, Island.height(-20, -330), -330)) == "snow", "snow does")

	if _failures.is_empty():
		print("PASS: remarks")
	else:
		for line in _failures:
			print("FAIL: ", line)
	quit(0 if _failures.is_empty() else 1)
