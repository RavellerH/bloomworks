extends SceneTree
## Passers-by: no two alike, and the same one always the same. Run: godot --headless --path . -s res://tests/test_passersby.gd


func _initialize() -> void:
	await process_frame
	var folk: GDScript = load("res://scripts/town/townsfolk.gd")
	var bad := 0
	var seen := {}
	var old := 0
	var children := 0
	var carried := {}
	var first := ""
	for i in 25:
		var it: Node3D = folk.new()
		it.seed_value = (i % 24 + 1) * 7919
		it.spots = [[Vector3.ZERO, Vector3.FORWARD, "idle"]]
		root.add_child(it)
		var looks := "%s %s %s %s %s" % [it._body.name, it.cut, it.hair.to_html(), it.old, it._model.scale]
		if i == 0:
			first = looks
		if i == 24:
			if looks != first:
				bad += 1
				print("FAIL the same person looks different: ", first, " / ", looks)
		else:
			seen[it._body.name + it.cut + it.hair.to_html()] = true
			old += int(it.old)
			children += int(it.child)
			carried[it.carries] = true
			if it.child and it.old:
				bad += 1
				print("FAIL an elderly child")
		var skin: Skin = it._skeleton.get_node("Hair001").skin
		for b in skin.get_bind_count():
			if it._skeleton.find_bone(skin.get_bind_name(b)) < 0:
				bad += 1
				print("FAIL hair held by nothing")
				break
		it.free()
	if seen.size() < 16:
		bad += 1
		print("FAIL only %d looks among 24" % seen.size())
	if old < 2 or old > 10:
		bad += 1
		print("FAIL %d elders among 24" % old)
	if children < 2 or children > 10:
		bad += 1
		print("FAIL %d children among 24" % children)
	if carried.size() < 4:
		bad += 1
		print("FAIL nobody has anything with them but ", carried.keys())
	print("%d children, with them: %s" % [children, carried.keys()])
	print("%d looks, %d elders among 24" % [seen.size(), old])
	print("PASS" if bad == 0 else "FAIL")
	quit(bad)
