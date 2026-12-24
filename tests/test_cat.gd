extends SceneTree
## Headless test for the witch's cat: it makes up its mind, keeps up, waits by water, notices what is hidden and is saved.
## Run: godot --headless --path . -s res://tests/test_cat.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.0).timeout
	var cat = main.build.cat
	var player = main.player
	var story: Node = root.get_node("StoryState")
	var finds: Node = root.get_node("Finds")
	var heard := []
	cat.said.connect(func(text: String): heard.append(text))
	_check(not cat.about(), "no cat before the first potion")
	story.set_flag("first_potion_brewed")
	_check(cat.about() and not cat.known, "a cat, and nobody's")
	for i in 3:
		cat.use()
	_check(cat.known and heard.size() >= 3, "three strokes and it decides")
	story.cat_name = "Miso"
	_check(cat.hint().ends_with(" Miso up") and story.address("{Cat}, and {cat}") == "Miso, and Miso", "it has a name")
	cat.wear({"coat": "e39a4e", "wears": "no such thing"})
	_check(cat.look.coat == "e39a4e" and cat.look.wears == "none", "unknown clothes are left off")
	player.flying = false
	player.controls_locked = true
	player.global_position = Vector3(30, Island.height(30, 40) + 0.2, 40)
	await create_timer(3.0).timeout
	_check(cat.at().distance_to(player.global_position) < 4.0, "it keeps up")
	player.set_flying(true)
	await create_timer(0.3).timeout
	_check(cat.at().distance_to(player.global_position) < 1.3, "it rides on the broom")
	player.set_flying(false)
	var spot: Vector3 = finds.spots()["starshard:fields:0"] if finds.spots().has("starshard:fields:0") else finds.spots().values()[0]
	player.global_position = spot + Vector3(12, 0.5, 0)
	await create_timer(1.0).timeout
	cat._sniff = 0.0
	cat._keen = 0.0
	cat._noticed = {}
	heard.clear()
	await create_timer(0.5).timeout
	_check(heard.any(func(t: String) -> bool: return t.begins_with("Miso has noticed")), "it notices what is hidden")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(cat.to_save()))
	cat.from_save({})
	_check(not cat.known and story.cat_name == "", "an old save has no cat")
	cat.from_save(kept)
	_check(cat.known and cat.look.coat == "e39a4e" and story.cat_name == "Miso", "a cat survives a save")
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
