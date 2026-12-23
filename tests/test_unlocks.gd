extends SceneTree
## Headless test for playing step by step: at every point of the story what it asks for can be made with
## the machines that are open by then; and nothing is closed at her ease. The home plot keeps machines out.
## Run: godot --headless --path . -s res://tests/test_unlocks.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var factory: Node = root.get_node("Factory")
	var story: Node = root.get_node("StoryState")
	var chapter: Node = root.get_node("Chapter")
	var unlocks: Script = load("res://scripts/story/unlocks.gd")
	var seen := {}
	for tier: Array in unlocks.TIERS:
		for id: String in tier[2]:
			_check(factory.MACHINES.has(id) and not seen.has(id), "%s is real and opens once" % id)
			seen[id] = true
		_check(chapter.STEPS.any(func(s): return s.done == tier[0]), "%s happens" % tier[0])
	factory.creative = true
	_check(unlocks.waits_for("enchanting_altar") == "", "nothing is closed at her ease")
	factory.creative = false
	_check(unlocks.waits_for("enchanting_altar") != "" and unlocks.waits_for("cauldron") == "", "and step by step it is")
	var given := {"starmetal_ingot": 3}
	for step: Dictionary in chapter.STEPS:
		var made := _can_make(factory, unlocks)
		for item: String in step.get("need", {}):
			_check(made.has(item), "%s (%s) needs %s" % [step.done, step.goal, item])
		if step.has("build"):
			_check(unlocks.waits_for(step.build) == "", "%s needs a %s" % [step.done, step.build])
			for item: String in factory.MACHINES[step.build].cost:
				_check(made.has(item) or given.has(item), "a %s costs %s" % [step.build, item])
		story.set_flag(step.done)
	_check(factory.MACHINES.keys().all(func(id: String) -> bool: return unlocks.waits_for(id) == ""), "everything is open at the end")
	var home: Vector2 = load("res://scripts/world/island.gd").PEAK_SITES.home[0]
	var cell: Vector2i = factory.world_to_cell(Vector3(home.x, 0, home.y))
	_check(not factory.can_place("cauldron", cell) and factory.can_place("chest", cell), "a chest may stand at home, a cauldron may not")
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)


## Everything that can be had with the machines that are open: gathered, or made from what can.
func _can_make(factory: Node, unlocks: Script) -> Dictionary:
	var out := {}
	for id: String in factory.ITEMS.keys().slice(0, factory.ITEMS.keys().find("moon_potion")):   # what grows
		out[id] = true
	var more := true
	while more:
		more = false
		for r: Dictionary in factory.RECIPES.values():
			var open: bool = unlocks.waits_for(r.machine) == "" and factory.MACHINES[r.machine].cost.keys().all(func(i: String) -> bool: return out.has(i))
			if open and r["in"].keys().all(func(i: String) -> bool: return out.has(i)):
				for item: String in r.out.keys() + r.get("byproduct", {}).keys():
					if not out.has(item):
						out[item] = true
						more = true
	return out
