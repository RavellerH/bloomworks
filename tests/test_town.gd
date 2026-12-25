extends SceneTree
## Headless test for the town: schedules, places, routes, talking, friendship and save/load.
## Run: godot --headless --path . -s res://tests/test_town.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var town: Node = root.get_node("Town")

	# Every NPC's schedule names real places, and every place resolves.
	for id in town.NPCS:
		for entry in town.NPCS[id].schedule:
			var p: String = entry[1]
			var kind := p.get_slice(":", 0)
			_check(kind in ["front", "inside", "counter", "stall", "seat", "plaza", "garden", "spot"], "%s: unknown place %s" % [id, p])
			if kind in ["front", "inside", "counter"]:
				_check(town.BUILDINGS.has(p.get_slice(":", 1)), "%s: unknown building in %s" % [id, p])
			_check(entry[2] in ["idle", "talk", "sit", "kneel", "dance"], "%s: unknown activity %s" % [id, entry[2]])
		_check(town.NPCS[id].get("caravan", false) or town.BUILDINGS.has(town.NPCS[id].home) or town.away(town.NPCS[id].schedule[0][1]), "%s: home exists" % id)

		_check(town.NPCS[id].lines.size() >= 3 and root.get_node("Factory").ITEMS.has(town.NPCS[id].likes), "%s: lines and a real favourite" % id)
		_check(ResourceLoader.exists("res://assets/characters/npcs/%s.vrm" % town.NPCS[id].body), "%s: body exists" % id)
	for spot in town.SPOTS:
		var at: Vector3 = town.SPOTS[spot][0]
		_check(absf(Island.height(at.x, at.z) - at.y) < 0.6 or spot.begins_with("abbey") or spot.begins_with("high_"), "spot %s is on the ground" % spot)

	# Clock and schedule lookup.
	town.minutes = 12.5 * 60.0
	_check(town.scheduled("pim") == ["seat:0", "sit"], "pim lunches at the café")
	town.minutes = 23.0 * 60.0
	_check(town.scheduled("pim")[0] == "inside:house1", "pim is home at night")
	_check(town.day() == 1 and town.clock_text() == "Day 1  23:00", "clock text")

	# Doors sit on the building edge; the front is outside, the route goes through the door.
	var front: Vector3 = town.place("front:cafe")[0]
	var inside: Vector3 = town.place("inside:cafe")[0]
	var out: Vector3 = town.door("cafe")[1]
	_check((front - inside).dot(out) > 3.0, "café front is outside its door")
	for id in town.BUILDINGS:
		var tier: int = town.building_tier(id)
		var c: Vector3 = town.center(id)
		_check(Island.tier_distance(tier, c.x, c.z) < 0.0, "%s stands on its tier" % id)
		if tier < 2:
			_check(Island.tier_distance(tier + 1, c.x, c.z) > 4.0, "%s clear of the tier above" % id)
	for shop: String in town.COUNTERS:
		var b: Dictionary = town.BUILDINGS[shop]
		var behind: Vector3 = town.place("counter:" + shop)[0]
		_check(ResourceLoader.exists("res://assets/interiors/%s.glb" % shop) and load("res://scripts/town/shop_interiors.gd").ROOMS.has(shop), "%s is fitted out" % shop)
		_check(Rect2(Vector2(b.tile) * town.TILE, Vector2(b.size) * town.TILE).grow(-1.0).has_point(Vector2(behind.x, behind.z)), "%s's counter is inside it" % shop)
		_check(town.route("front:" + shop, "counter:" + shop).size() >= 4 and town.place_name("counter:" + shop) != "", "there is a way to the counter of %s" % shop)
	var climb: Array[Vector3] = town.route("front:store", "front:guild")
	_check(climb.size() >= 15 and absf(climb[-1].y - 6.0) < 0.3, "route climbs both grand stairs to the guild")
	var route: Array[Vector3] = town.route("inside:house1", "front:cafe")
	_check(route.size() == 3 and route[-1].is_equal_approx(front), "route leaves home through the door")

	# Talking: friendship grows once per day, lines cycle, fashion folk notice outfits.
	town.minutes = 9.0 * 60.0
	var hello: String = town.talk("odile", "Moonlit Witch")
	_check(hello.contains("Odile"), "first talk introduces")
	_check(town.talk("odile", "Moonlit Witch").contains("Moonlit Witch"), "tailor notices the outfit")
	_check(town.friendship.odile == 1, "one point per day")
	town.minutes += 24.0 * 60.0
	town.talk("odile", "Herbalist")
	_check(town.friendship.odile == 2, "next day adds a point")

	# The Lantern Caravan: days 2-3, 7-8...; barter pays and gives; an order stays open one more visit.
	var caravan: Node = root.get_node("Caravan")
	var factory: Node = root.get_node("Factory")
	town.minutes = 1440.0 + 6.0 * 60.0
	_check(not caravan.here() and caravan.next_day() == 2, "not here before 7:00 on day 2")
	town.minutes = 1440.0 + 9.0 * 60.0
	_check(caravan.here() and caravan.visit() == 0 and caravan.next_day() == 7, "camped on day 2")
	var deal: Dictionary = caravan.trades(0)[0]
	factory.totals = {}
	_check(not caravan.trade(0), "no goods, no trade")
	factory.totals = {deal.give: int(deal.n) * 5}
	for i in 5:
		caravan.trade(0)
	_check(factory.totals[deal.get] == deal.m * 3 and factory.totals[deal.give] == deal.n * 2, "three deals per trade")
	town.minutes = 2.0 * 1440.0 + 23.0 * 60.0
	_check(not caravan.here(), "gone after 22:00 on day 3")
	town.minutes = 6.0 * 1440.0 + 9.0 * 60.0
	_check(caravan.open_orders() == [0, 1], "last visit's order is still open")
	factory.totals = caravan.order(0).need.duplicate()
	_check(caravan.deliver(0) and caravan.open_orders() == [1] and town.friendship.zahra == 1, "order delivered")
	factory.totals = {"moon_potion": 6}
	_check(caravan.buy_map() and caravan.maps == ["springs"], "bought a map")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(caravan.to_save()))
	caravan.from_save({})
	_check(caravan.open_orders() == [0, 1] and caravan.maps.is_empty(), "caravan clears")
	caravan.from_save(kept)
	_check(caravan.open_orders() == [1] and caravan.deals_left(0, 0) == 0 and caravan.maps.size() == 1, "caravan survives a save")
	for v in 12:
		for t in caravan.trades(v):
			_check(factory.ITEMS.has(t.give) and factory.ITEMS.has(t.get) and t.n > 0, "trades name real items")
	for o in caravan.ORDERS:
		for item in o.need.keys() + o.gives.keys():
			_check(factory.ITEMS.has(item), "order item %s exists" % item)
	town.minutes = 1440.0 + 9.0 * 60.0

	# Save/load through JSON.
	var json := JSON.stringify(town.to_save())
	town.from_save({})
	_check(town.friendship.is_empty(), "from_save clears")
	town.from_save(JSON.parse_string(json))
	_check(town.friendship.odile == 2 and town.friendship.odile is int, "friendship survives as int")
	_check(town.day() == 2, "day survives")

	if _failures.is_empty():
		print("PASS")
		quit(0)
	else:
		for f in _failures:
			print("FAIL: ", f)
		quit(1)
