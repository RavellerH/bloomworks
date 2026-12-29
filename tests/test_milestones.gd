extends SceneTree
## Milestones: what the Storehouse takes, what it leaves, and what's kept in a save.

var _bad := 0


func _init() -> void:
	await process_frame
	var M = root.get_node("Milestones")
	var S = root.get_node("StoryState")
	var F = root.get_node("Factory")
	M.from_save({})
	S.flags.erase("pim_delivery_done")
	_is(M.now() == "" and M.bring("sweet_elixir", 5) == 0, "nothing is asked before Pim's first delivery")
	S.set_flag("pim_delivery_done")
	_is(M.now() == "plaza", "the plaza opens after it")
	_is(M.bring("plank", 5) == 0, "what isn't asked for isn't taken")
	_is(M.bring("sweet_elixir", 5) == 5 and M.wants("sweet_elixir") == 7, "a part of a load is kept")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(M.to_save()))
	M.from_save({})
	M.from_save(kept)
	_is(M.wants("sweet_elixir") == 7, "and is still there after loading")
	var ends := []
	M.finished.connect(func(id: String, n: int) -> void: ends.append([id, n]))
	_is(M.bring("sweet_elixir", 50) == 7 and M.at("plaza") == 1, "no more than is needed")
	F.totals["plank"] = 25
	_is(M.bring_from_bag() == 25 and F.totals["plank"] == 0 and M.wants("plank") == 15, "from the bag, as far as it goes")
	for k in range(1, 5):
		for item: String in M.load_of("plaza").cost:
			M.bring(item, 999)
	_is(ends.size() == 5 and ends[-1] == ["plaza", 5] and M.now() == "", "five loads, five endings, once each")
	for id: String in M.ALL:
		for one: Dictionary in M.ALL[id].levels:
			for item: String in one.cost:
				_is(F.ITEMS.has(item) and F.RECIPES.values().any(func(r: Dictionary) -> bool: return r.out.has(item)), "%s can be made" % item)
	print("test_milestones: %s" % ("PASS" if _bad == 0 else "%d FAILED" % _bad))
	quit(_bad)


func _is(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
		print("FAIL  ", what)
