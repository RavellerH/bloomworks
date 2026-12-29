extends SceneTree
## What the game says about where things come from: always the plain way, near home, and true.
## Run: godot --headless --path . -s res://tests/test_things.gd

var _failures: Array[String] = []


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(0.6).timeout
	var factory: Node = root.get_node("Factory")
	var quests: Node = root.get_node("Quests")
	var kit: Script = load("res://scripts/ui/ui_kit.gd")
	var recipes: Dictionary = factory.RECIPES
	for item: String in factory.ITEMS:
		var says: String = kit.how_to_get(item)
		var how: String = factory.recipe_for(item)
		_check(how == "" or "alternate" not in recipes[how].tags, "%s is made the plain way" % item)
		_check(says.find("made, not found") < 0 or how != "", "%s: %s" % [item, says])
		_check(says.find("workshop meadow") < 0 or factory.grows(item), "%s doesn't grow in the meadow: %s" % [item, says])
		_check(not (factory.grows(item) and says.find("is made") >= 0), "%s grows, and is said to be made" % item)
	for made: Array in [["moon_glass", "quartz"], ["plank", "wood"], ["clay_brick", "clay"], ["glass_jar", "quartz"]]:
		_check(Array(quests.raw_of(made[0])) == [made[1]], "%s begins with %s" % made)
		var near := INF
		for cell: Vector2i in factory.source_nodes:
			if factory.source_nodes[cell] == made[1]:
				near = minf(near, factory.cell_to_world(cell).length())
		_check(near < 60.0, "and there is %s by the workshop" % made[1])
	_check(kit.sold_at("glass_jar") != "" and kit.how_to_get("honey_cake").find("for sale") > 0, "what's sold is said to be")
	main.free()
	await process_frame
	var left := {}
	for id in Node.get_orphan_node_ids():
		var node := instance_from_id(id)
		if node is VisualInstance3D:
			left[node.get_class() + " " + node.name] = left.get(node.get_class() + " " + node.name, 0) + 1
	_check(left.is_empty(), "nothing drawn is left over when the game is put away, or it crashes as it closes: %s" % left)
	if _failures.is_empty():
		print("PASS")
		quit(0)
	else:
		for f in _failures:
			print("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
