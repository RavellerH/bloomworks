extends SceneTree
## Headless test for the town's shops: every ware is real, prices never make money out of nothing,
## buying, selling, seeds coming up and save/load.
## Run: godot --headless --path . -s res://tests/test_shops.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func purse_check(s: Node, factory: Node) -> void:
	var before: int = s.coins
	_check(not s.buy(s.WELL, 0), "four wishes for a tree of stars")
	s.wishes = 6
	_check(s.buy(s.WELL, 0) and s.wishes == 2 and s.coins == before and s.has("decor:star_tree"), "wishes pay for it, not coins")


func _init() -> void:
	await process_frame
	var s: Node = root.get_node("Shops")
	var town: Node = root.get_node("Town")
	var factory: Node = root.get_node("Factory")
	var decor: Node = root.get_node("Decor")
	var secrets: Node = root.get_node("Secrets")
	var wardrobe: Script = load("res://scripts/player/wardrobe.gd")
	var rooms: Script = load("res://scripts/town/shop_interiors.gd")
	town.debug_clock_frozen = true

	for shop: String in s.LIST:
		var about: Dictionary = s.LIST[shop]
		_check(shop == s.WELL or town.NPCS.has(about.keeper) and (shop == s.PEDLAR or (town.COUNTERS.has(shop) and rooms.DESKS.has(shop) and about.away != "")), "%s has a keeper and a counter" % shop)
		for item: String in about.buys:
			_check(s.WORTH.has(item), "%s knows what %s is worth" % [shop, item])
		for offer: Array in about.sells:
			var id: String = offer[0].substr(offer[0].find(":") + 1)
			var real := false
			match offer[0].get_slice(":", 0):
				"item":
					real = factory.ITEMS.has(id)
					for other: String in s.LIST:
						if s.buys(other, id) and other != s.WELL:
							_check(s.price(other, id, true) * int(offer[2]) < int(offer[1]), "%s can't be bought at %s and sold at %s for more" % [id, shop, other])
				"decor":
					real = decor.ITEMS.has(id) and ResourceLoader.exists("res://assets/furniture/%s.glb" % id)
				"wear":
					real = wardrobe.SLOTS[id.get_slice(":", 0)][1].has(id.get_slice(":", 1))
				"look":
					real = id.to_int() < wardrobe.LOOKS.size()
				"dyes":
					real = wardrobe.RARE_DYES.has(id) and s.DYES.has(id)
				"serve":
					real = s.SERVICES.has(id)
				"map":
					real = true
			_check(real, "%s: %s is real" % [shop, offer[0]])
	for item: String in factory.ITEMS:
		_check(s.WORTH.has(item) or factory.ITEMS[item].kind in ["key", "keepsake"], "%s is worth something" % item)
	for id: String in decor.ITEMS.keys().slice(decor.ITEMS.keys().find("tea_set")):
		_check(s.seller("decor:" + id) != "" or s.EARNED.has("decor:" + id), "somebody sells or makes the %s" % id)
	_check(s.has("decor:table") and not s.has("decor:orrery"), "old furniture is free, the orrery isn't hers yet")

	town.minutes = 14.0 * 60.0
	_check(s.minding("odile") == "tailor" and s.minding("marlow") == s.PEDLAR and s.minding("juniper") == "", "who is minding what")
	town.minutes = 23.0 * 60.0
	_check(s.minding("odile") == "", "nobody at the tailor's at night")
	town.minutes = 14.0 * 60.0

	# Selling: full price for the first few each day, then half.
	s.coins = 0
	factory.totals["moon_potion"] = 50
	_check(s.sell("tailor", "moon_potion", 5) == 0 and factory.totals.moon_potion == 50, "the tailor has no use for potions")
	var full: int = s.price("apothecary", "moon_potion")
	_check(s.value("apothecary", "moon_potion", 30) == full * 20 + (full / 2) * 10, "a big sale is counted right")
	_check(s.sell("apothecary", "moon_potion", 30) == full * 20 + (full / 2) * 10 and s.coins == full * 20 + (full / 2) * 10, "and paid right")
	_check(factory.totals.moon_potion == 20 and s.fresh_left("apothecary", "moon_potion") == 0 and s.fresh_left("inn", "moon_potion") == 20, "the inn still pays in full")
	town.minutes += 1440.0
	_check(s.price("apothecary", "moon_potion") == full, "a new day, a new price")
	_check(s.sell(s.PEDLAR, "moon_potion", 99) == 20 * s.price(s.PEDLAR, "moon_potion", true) and int(factory.totals.get("moon_potion", 0)) == 0, "Marlow takes what there is")

	# Buying.
	var index := func(shop: String, ware: String) -> int:
		for i in s.LIST[shop].sells.size():
			if s.LIST[shop].sells[i][0] == ware:
				return i
		return -1
	s.coins = 159
	_check(not s.buy("lab", index.call("lab", "decor:orrery")) and s.coins == 159, "one coin short")
	s.coins = 500
	_check(s.buy("lab", index.call("lab", "decor:orrery")) and s.coins == 340 and s.has("decor:orrery"), "the orrery is hers")
	_check(not s.buy("lab", index.call("lab", "decor:orrery")) and s.coins == 340, "patterns are bought once")
	var cloth := int(factory.totals.get("cloud_cloth", 0))
	_check(s.buy("tailor", index.call("tailor", "item:cloud_cloth")) and factory.totals.cloud_cloth == cloth + 4, "cloth goes in the bag")
	_check(s.buy("cafe", 0) and s.light_footed(), "cocoa makes light feet")
	town.minutes += s.LIGHT_HOURS * 60.0 + 1.0
	_check(not s.light_footed(), "but not for ever")
	s.coins = 1000
	var maps: int = secrets.ALL.size()
	for i in maps:
		_check(s.buy("books", 0), "map %d" % (i + 1))
	_check(not s.buy("books", 0) and s.maps.size() == maps, "one map for each secret, then no more")

	# The well: a wish for enough thrown in, and wishes for what nobody sells.
	factory.totals["plank"] = 100
	_check(s.sell(s.WELL, "plank", 19) == 38 and s.wishes == 0 and s.thrown == 38, "not quite a wish")
	factory.place("wishing_well", Vector2i(5, 5), 0)
	_check(factory.accept(Vector2i(5, 5), "plank", Vector2i(5, 6)) and s.wishes == 1 and s.thrown == 0 and s.next_wish() > 40, "one more off a ribbon, and there it is")
	_check(not factory.accept(Vector2i(5, 5), "moon_ribbon", Vector2i(5, 6)), "it won't take a keepsake")
	purse_check(s, factory)

	# Seeds.
	var bed: int = decor.place("bed_lavender", Vector3.ZERO, 0.0)
	_check(decor.grown(bed) == 0.0, "just sown")
	town.minutes += 10.0 * 60.0
	_check(absf(decor.grown(bed) - 0.5) < 0.01, "half way up")
	decor.from_save(JSON.parse_string(JSON.stringify(decor.to_save())))
	_check(absf(decor.grown(bed) - 0.5) < 0.01, "and still half way after a save")

	var kept: Dictionary = JSON.parse_string(JSON.stringify(s.to_save()))
	var purse: int = s.coins
	s.from_save({})
	_check(s.coins == s.START_COINS and s.owned.is_empty() and s.maps.is_empty(), "an old save starts with a few coins")
	s.from_save(kept)
	_check(s.coins == purse and s.has("decor:orrery") and s.maps.size() == maps, "save/load keeps it all")

	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
