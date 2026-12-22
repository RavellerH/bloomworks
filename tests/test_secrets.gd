extends SceneTree
## Headless test for the keepers' secrets: each can be opened, read once for its gifts, and kept in a save.
## Run: godot --headless --path . -s res://tests/test_secrets.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var secrets: Node = root.get_node("Secrets")
	var factory: Node = root.get_node("Factory")
	_check(secrets.ALL.size() == 5, "five secrets")
	for id: String in secrets.ALL:
		var it: Dictionary = secrets.ALL[id]
		_check(not is_inf(Island.height(it.at.x, it.at.y)) and Biomes.LIST.has(id), "%s is on the island, in a biome" % id)
		for item in it.gives:
			_check(factory.ITEMS.has(item), "%s gives %s" % [id, item])
		_check(secrets.take(id).is_empty(), "%s can't be read while it is shut" % id)
		secrets.solve(id)
		var page: Array = secrets.take(id)
		_check(page.size() == 3 and page[1].length() > 80 and not page[2].is_empty(), "%s has something in it" % id)
		_check(secrets.take(id)[2].is_empty(), "%s gives its gifts once" % id)
	_check(secrets.all_found() and int(factory.totals.get("astral_elixir", 0)) >= 3, "the last one has more behind it")
	var kept = JSON.parse_string(JSON.stringify(secrets.to_save()))
	secrets.from_save({})
	_check(secrets.taken.is_empty() and not secrets.all_found(), "a new game hides them again")
	secrets.from_save(kept)
	_check(secrets.all_found(), "found secrets stay found")
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
