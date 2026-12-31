extends SceneTree
## Headless test for fields of her own: laying one out, what it gives by hand and to a gatherer with a ribbon and a
## chest, sowing something else, taking it away and undoing that, what it costs, and saving.
## Run: godot --headless --path . -s res://tests/test_fields.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	for i in 30:
		await process_frame
	var F: Node = root.get_node("Factory")
	var town: Node = root.get_node("Town")
	var fields: Script = load("res://scripts/build/fields.gd")
	var build: Node = main.build
	var charm: Node = build._field
	F.creative = true
	build.set_tool("field")
	_check(build.tool == "field" and build.name_of("field") == "Field", "it's a tool")
	for crop: String in fields.CROPS:
		_check(F.ITEMS.has(crop) and ResourceLoader.exists("res://assets/ui/icons/item_%s.png" % crop) and (fields.CROPS[crop].has("pen") or ResourceLoader.exists("res://assets/sites/%s.glb" % crop)), "%s is a thing" % crop)
	_check(ResourceLoader.exists("res://assets/ui/icons/field.png"), "with a picture in the menu")

	_check(fields.between(Vector2i(3, 3), Vector2i(3, 3)).size == Vector2i(2, 2) and fields.between(Vector2i(0, 0), Vector2i(-40, 5)) == Rect2i(-7, 0, 8, 6), "neither too small nor too large")
	for w in range(2, 9):
		for d in range(2, 9):
			for side in 4:
				var r := Rect2i(4, 5, w, d)
				var those: Array = fields.points(r, side)
				_check(those.size() >= 1 and those.size() <= 4, "one to four baskets")
				for k in those.size():
					_check(not r.has_point(those[k]) and r.has_point(those[k] - fields.SIDES[side]) and those.count(those[k]) == 1, "each just outside, and in a square of its own")

	var r := Rect2i()
	for x in range(-24, 24):
		for z in range(-10, 24):
			if r.size == Vector2i.ZERO and fields.trouble(Rect2i(x, z, 10, 9), 1) == "" and fields.trouble(Rect2i(x, z, 6, 4), 1) == "":
				r = Rect2i(x, z, 6, 4)
	_check(r.size != Vector2i.ZERO, "there's room by the workshop")
	var id: int = charm.lay(r, 1)
	var there: Array = fields.points_of(fields.all[id])
	_check(fields.all.size() == 1 and there.size() == 2 and there.all(func(c: Vector2i) -> bool: return F.source_at(c) == "wheat"), "a field of wheat with two baskets")
	_check(fields.view._nodes.size() == 1 and fields.view._nodes[id].has_node("Crop") and fields.view._nodes[id].has_node("Basket1"), "to be seen")
	_check(fields.trouble(r, 1) != "" and not F.can_place("chest", r.position) and not F.can_place("ribbon", r.position + Vector2i.ONE), "nothing else goes in it")
	_check(load("res://scripts/build/shaping.gd").why_not(Vector2(r.position + Vector2i.ONE) * 2.0) != "", "and nobody digs in it")

	F.totals["wheat"] = 0
	var had: int = fields.ripe(fields.all[id], 0)
	_check(had == fields.FULL / 2 and fields.pick(id, 0) == had and F.totals.wheat == had and fields.pick(id, 0) == 0, "what's in the basket, once")
	town.minutes += fields.EVERY * 3.0 + 1.0
	_check(fields.ripe(fields.all[id], 0) == 3, "it fills by itself")
	town.minutes += 5000.0
	_check(fields.ripe(fields.all[id], 0) == fields.FULL, "and then it waits")
	build.set_tool("")
	build.aimed_cell = there[0]
	build.aimed_object = ""
	main.player.global_position = F.cell_to_world(there[0]) + Vector3(1.5, 0.5, 0)
	_check(build._aim_hint().begins_with("E  Take 12 Wheat"), "it says so: " + build._aim_hint())
	build.aim_point = F.cell_to_world(there[0])
	build._interact()
	_check(F.totals.wheat == had + fields.FULL, "E takes it")
	_check(build._aim_hint().begins_with("The basket is empty"), "and says when there's nothing")

	_check(F.place("gatherer", there[1], 1) and F.place("ribbon", there[1] + Vector2i(1, 0), 1) and F.place("chest", there[1] + Vector2i(2, 0), 1), "a gatherer, a ribbon and a chest")
	for i in 400:
		F.step(0.1)
	_check(int(F.machines[there[1] + Vector2i(2, 0)].contents.get("wheat", 0)) >= 10, "wheat in the chest by itself")
	_check(fields.pick(id, 1) == 0, "it isn't there twice")

	charm.way = fields.CROPS.keys().find("pumpkin")
	charm.sow(id)
	_check(F.source_at(there[0]) == "pumpkin" and F.machines.has(there[1]), "pumpkins instead, and the gatherer stays")
	build.edits.undo()
	_check(F.source_at(there[0]) == "wheat", "or not")
	charm.take_away(id)
	_check(fields.all.is_empty() and F.source_at(there[0]) == "" and not F.machines.has(there[1]) and fields.view._nodes.is_empty(), "taken away, and the gatherer with it")
	build.edits.undo()
	_check(fields.all.size() == 1 and F.source_at(there[1]) == "wheat" and F.machines.has(there[1]), "and both back")

	var kept: Array = JSON.parse_string(JSON.stringify(fields.to_save()))
	fields.from_save([])
	_check(fields.all.is_empty() and F.source_at(there[0]) == "", "another game hasn't got it")
	fields.from_save(kept)
	id = fields.all.keys()[0]
	_check(fields.all.size() == 1 and fields.points_of(fields.all[id]) == there and F.source_at(there[1]) == "wheat", "saved and loaded")
	fields.put(id, {})

	charm.way = fields.CROPS.keys().find("egg")
	id = charm.lay(r, 1)
	var pen: Node = fields.view._nodes[id].get_node("Crop").get_child(0)
	_check(F.source_at(there[0]) == "egg" and pen._hens.size() == 9, "a pen: six hens and three chicks")
	town.minutes = floorf(town.minutes / 1440.0) * 1440.0 + 12.0 * 60.0
	main.player.global_position = Vector3(pen._area.get_center().x, 0.5, pen._area.get_center().y)
	var went := 0.0
	var was: Array = pen._hens.map(func(h: Dictionary) -> Vector2: return h.at)
	for i in 1500:
		var her := Vector2(main.player.global_position.x, main.player.global_position.z)
		for h: Dictionary in pen._hens:
			pen._live(h, 0.05, false, her, true)
			_check(pen._area.grow(0.01).has_point(h.at), "they stay inside")
			var q: Vector2 = pen._coop.affine_inverse() * h.at
			_check(not (absf(q.x) < 1.6 and absf(q.y) < 1.15), "and don't walk through the coop")
	for k in was.size():
		went += was[k].distance_to(pen._hens[k].at)
	_check(went > 1.0, "they get about")
	for i in 1500:
		for h: Dictionary in pen._hens:
			pen._live(h, 0.05, true, Vector2(500, 500), false)
	_check(pen._hens.all(func(h: Dictionary) -> bool: return h.in), "in at night: %d" % pen._hens.filter(func(h: Dictionary) -> bool: return h.in).size())
	for i in 400:
		for h: Dictionary in pen._hens:
			pen._live(h, 0.05, false, Vector2(500, 500), false)
	_check(pen._hens.all(func(h: Dictionary) -> bool: return not h.in), "and out in the morning")
	fields.put(id, {})
	charm.way = 0
	for who: String in ["milk", "goat_milk", "wool"]:
		charm.way = fields.CROPS.keys().find(who)
		var big := Rect2i()
		for x in range(-40, 60, 2):
			for z in range(-20, 60, 2):
				if big.size == Vector2i.ZERO and fields.trouble(Rect2i(x, z, 6, 6), 1) == "":
					big = Rect2i(x, z, 6, 6)
		id = charm.lay(big, 1)
		var herd: Node = fields.view._nodes[id].get_node("Crop").get_child(0)
		_check(herd._hens.size() >= 3 and herd._bodies.size() == herd._hens.size(), "a herd: %s" % who)
		var start: Array = herd._hens.map(func(h: Dictionary) -> Vector2: return h.at)
		var most := 0.0
		for i in 4000:
			for k in herd._hens.size():
				herd._graze(k, 0.05, i > 3000, Vector2(500, 500), false)
				var h: Dictionary = herd._hens[k]
				most = maxf(most, h.at.distance_to(start[k]))
				_check(herd._area.grow(0.01).has_point(h.at), "%s stay inside" % who)
				var q: Vector2 = herd._coop.affine_inverse() * h.at
				_check(not (absf(q.x) < 2.0 and q.y < 1.4), "%s don't walk into the shed" % who)
		_check(most > 1.0, "%s get about: %.1f" % [who, most])
		herd._draw()
		main.player.global_position = herd._place_beside(0)
		herd._draw()
		_check(herd.hint(0).begins_with("E  Stroke %s" % herd.name_of(0)), "close enough: %s" % herd.hint(0))
		herd.use(0)
		_check(main.player.controls_locked and herd._stroked == 0, "a hand on %s" % herd.name_of(0))
		for i in 130:
			herd._under_her_hand(0.05) if herd._stroked >= 0 else null
		_check(not main.player.controls_locked and main.player._spell.work.is_empty(), "and off again")
		main.player.global_position = herd._place_beside(1) + Vector3(5, 0, 0)
		_check(herd.hint(1).begins_with("E  Call"), "called from further off")
		herd.use(1)
		var came_with: String = herd.name_of(1)
		herd.rename(1)
		var paper: Node = root.get_child(-1)
		_check(main.player.controls_locked, "a paper to write on")
		paper._keep(" Buttercup ")
		_check(herd.name_of(1) == "Buttercup" and not main.player.controls_locked and herd.name_of(0) != "Buttercup", "called what she likes")
		var saved: Dictionary = JSON.parse_string(JSON.stringify(fields.all[id]))
		fields.put(id, saved)
		herd = fields.view._nodes[id].get_node("Crop").get_child(0)
		_check(herd.name_of(1) == "Buttercup", "and still, when it's loaded")
		herd.call_it("", 1)
		_check(herd.name_of(1) == came_with, "or the name it came with")
		fields.put(id, {})
	charm.way = 0
	id = charm.lay(Rect2i(r.position, Vector2i(2, 4)), 1)
	charm.way = fields.CROPS.keys().find("egg")
	charm.sow(id)
	_check(fields.all[id].crop == "wheat", "no room for a coop in two squares")
	fields.put(id, {})

	var kitchen := {"moon_mill": [{"wheat": 6}, "flour", 6], "moon_churn": [{"milk": 4, "goat_milk": 4}, "butter", 2], "hearth_oven": [{"flour": 4, "egg": 2}, "bread", 2]}
	for type: String in kitchen:
		var works: Node = load("res://scripts/factory/factory_sim.gd").new()
		works.place(type, Vector2i.ZERO, 0, 0.0, true, true)
		works.place("chest", Vector2i(0, -1), 0)
		_check(works.squares_of(Vector2i.ZERO).size() == 4 and load("res://scripts/factory/factory_view.gd").grows(type), "%s stands on four squares" % type)
		var left: Dictionary = kitchen[type][0].duplicate()
		for i in 1600:
			for item: String in left:
				if left[item] > 0 and works.accept(Vector2i.ZERO, item, Vector2i(i % 2, 2)):
					left[item] -= 1
			works.step(0.05)
		var came: int = works.machines[Vector2i(0, -1)].contents.get(kitchen[type][1], 0)
		_check(came == kitchen[type][2], "%s: %d %s, not %d" % [type, kitchen[type][2], kitchen[type][1], came])
		if type == "moon_churn":
			_check(works.machines[Vector2i(0, -1)].contents.get("cheese", 0) == 2, "and cheese of goat milk")
		works.free()

	F.creative = false
	F.totals.wood = 3
	F.totals.moonpetal = 50
	_check(charm._short(fields.cost(r)) != "" and charm.lay(r, 1) == -1 and fields.all.is_empty() and F.totals.wood == 3 and F.totals.moonpetal == 50, "it wants timber")
	F.totals.wood = 20
	charm.way = 0
	id = charm.lay(r, 1)
	_check(id >= 0 and F.totals.wood == 10 and F.totals.moonpetal == 44, "paid for once")
	charm.take_away(id)
	_check(F.totals.wood == 20 and F.totals.moonpetal == 50, "and paid back")
	F.creative = true

	for f in _failures:
		print("FAIL: ", f)
	print("test_fields: ", "PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
