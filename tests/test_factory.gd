extends SceneTree
## Headless sim test: gathers, belts, multi-input processors, alternates, by-product loops,
## mergers, costs/refunds, gathering rules and save/load round-trip.
## Run: godot --headless --path . -s res://tests/test_factory.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _new_sim():
	return load("res://scripts/factory/factory_sim.gd").new()


func _init() -> void:
	# --- classic chain: gatherer -> ribbons -> cauldron -> ribbons -> chest ---
	var sim = _new_sim()
	sim.source_nodes[Vector2i(0, 0)] = "moonpetal"
	_check(sim.place("gatherer", Vector2i(0, 0), 1), "place gatherer")
	for x in [1, 2]:
		sim.place("ribbon", Vector2i(x, 0), 1)
	sim.place("cauldron", Vector2i(3, 0), 1)
	for x in [4, 5]:
		sim.place("ribbon", Vector2i(x, 0), 1)
	sim.place("chest", Vector2i(6, 0), 0)
	_check(not sim.place("ribbon", Vector2i(0, 0), 0), "cell occupied")
	_check(not sim.place("gatherer", Vector2i(9, 9), 0), "gatherer needs a source node")

	for i in 60 * 30:  # 30 simulated seconds at 60 Hz
		sim.step(1.0 / 60.0)
	var potions: int = sim.stored("moon_potion")
	print("Moon potions after 30s: ", potions)
	_check(potions >= 5, "factory produces potions")

	# --- heights: ribbons can't climb a storey, a lift can ---
	var tall = _new_sim()
	tall.place("ribbon", Vector2i(0, 0), 1)
	tall.place("ribbon", Vector2i(1, 0), 1, 3.03, false)
	_check(not tall.accept(Vector2i(1, 0), "wood", Vector2i(0, 0)), "ribbon can't hand up a storey")
	tall.place("ribbon_lift", Vector2i(0, 1), 1)
	tall.place("chest", Vector2i(1, 1), 1, 3.03, false)
	tall.accept(Vector2i(0, 1), "wood", Vector2i(-1, 1))
	for i in 120:
		tall.step(1.0 / 60.0)
	_check(int(tall.stored("wood")) == 1, "lift carries an item up to a chest on a foundation")
	# one that's told to goes down, or up, and no other way
	for down in [true, false]:
		var shaft = _new_sim()
		shaft.place("ribbon", Vector2i(0, 0), 1, 3.0 if down else 0.0, false)
		shaft.place("ribbon_lift", Vector2i(1, 0), 1)
		shaft.place("chest", Vector2i(2, 0), 1, 0.0)
		shaft.place("chest", shaft.slot_for(Vector2i(2, 0), 3.0), 1, 3.0, false)
		shaft.set_down(Vector2i(1, 0), down)
		for i in 200:
			shaft.accept(Vector2i(0, 0), "wood", Vector2i(-1, 0))
			shaft.step(1.0 / 60.0)
		var foot: Dictionary = shaft.machines[Vector2i(2, 0)].contents
		var above: Dictionary = shaft.machines[shaft.slot_for(Vector2i(2, 0), 3.0)].contents
		_check((foot if down else above).get("wood", 0) > 0 and (above if down else foot).is_empty(), "a lift takes things %s" % ("down" if down else "up"))
		_check(shaft.lift_span(Vector2i(1, 0)) == ([3.0, 0.0] if down else [0.0, 3.0]), "and knows from where to where")
		shaft.set_down(Vector2i(1, 0), not down)
		_check(shaft.reaches(Vector2i(0, 0), Vector2i(1, 0)) != down, "turned round, it takes nothing from above")
		shaft.free()
	_check(not tall.place("gatherer", Vector2i(5, 5), 0, 3.0, false), "gatherers stay on the ground")

	# --- smart splitter: wood goes left, moonpetal forward, the rest overflows right ---
	var sort = _new_sim()
	sort.place("ribbon_sorter", Vector2i(0, 0), 1)
	_check(sort.set_filter(Vector2i(0, 0), 0, "moonpetal"), "filter forward")
	sort.set_filter(Vector2i(0, 0), 1, "wood")
	sort.set_filter(Vector2i(0, 0), 2, "overflow")
	_check(not sort.set_filter(Vector2i(0, 0), 1, "not_an_item"), "unknown filter refused")
	sort.place("chest", Vector2i(1, 0), 0)
	sort.place("rain_barrel", Vector2i(0, -1), 0)
	sort.place("big_trunk", Vector2i(0, 1), 0)
	for item in ["moonpetal", "wood", "stone"]:
		sort.accept(Vector2i(0, 0), item, Vector2i(-1, 0))
		for i in 60:
			sort.step(1.0 / 60.0)
	_check(sort.machines[Vector2i(0, 0)].item == "", "sorter emptied")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sort.to_save()))
	var again = _new_sim()
	again.from_save(saved)
	_check(again.machines[Vector2i(0, 0)].filters == ["moonpetal", "wood", "overflow"], "filters survive save/load")
	var lane = _new_sim()
	lane.place("ribbon_sorter", Vector2i(0, 0), 1)
	lane.set_filter(Vector2i(0, 0), 0, "wood")
	lane.set_filter(Vector2i(0, 0), 1, "none")
	lane.set_filter(Vector2i(0, 0), 2, "overflow")
	lane.place("ribbon", Vector2i(1, 0), 1)
	lane.place("ribbon", Vector2i(0, -1), 0)
	lane.place("ribbon", Vector2i(0, 1), 2)
	lane.accept(Vector2i(0, 0), "stone", Vector2i(-1, 0))
	for i in 60:
		lane.step(1.0 / 60.0)
	_check(lane.machines[Vector2i(0, 1)].item == "stone", "unmatched item spills to overflow (right)")
	lane.accept(Vector2i(0, 0), "wood", Vector2i(-1, 0))
	for i in 60:
		lane.step(1.0 / 60.0)
	_check(lane.machines[Vector2i(1, 0)].item == "wood", "named item goes forward")
	_check(lane.machines[Vector2i(0, -1)].item == "", "none branch stays empty")

	# --- 2 -> 1 recipe: alchemy table needs Moon Potion + Moon Glass ---
	var crafting = _new_sim()
	crafting.place("alchemy_table", Vector2i(0, 0), 1)
	crafting.place("chest", Vector2i(1, 0), 0)
	_check(not crafting.accept(Vector2i(0, 0), "stone", Vector2i(-1, 0)), "alchemy table rejects unrelated item")
	_check(crafting.accept(Vector2i(0, 0), "moon_potion", Vector2i(-1, 0)), "alchemy table buffers first ingredient")
	_check(crafting.machines[Vector2i(0, 0)].recipe == "", "does not start without the second ingredient")
	_check(crafting.accept(Vector2i(0, 0), "moon_glass", Vector2i(-1, 0)), "alchemy table buffers second ingredient")
	crafting.step(0.1)
	_check(crafting.machines[Vector2i(0, 0)].recipe == "starlight_tonic", "starts matching 2-input recipe")
	crafting.step(4.0)
	_check(crafting.stored("starlight_tonic") == 1, "2 -> 1 recipe outputs to chest")
	_check(not crafting.machines[Vector2i(0, 0)].in_items.has("moon_potion"), "inputs consumed")

	# --- alternate recipe resolved from the same buffer ---
	var alt = _new_sim()
	alt.place("alchemy_table", Vector2i(0, 0), 1)
	alt.place("chest", Vector2i(1, 0), 0)
	alt.accept(Vector2i(0, 0), "moon_potion", Vector2i(-1, 0))
	alt.accept(Vector2i(0, 0), "moon_potion", Vector2i(-1, 0))
	alt.accept(Vector2i(0, 0), "honey", Vector2i(-1, 0))
	alt.step(0.1)
	_check(alt.machines[Vector2i(0, 0)].recipe == "honeyed_tonic", "alternate picked from buffer")
	alt.step(6.0)
	for i in 3:
		alt.step(1.0)
	_check(alt.stored("starlight_tonic") == 2, "alternate yields 2 tonics")

	# --- independent alternates: candied elixir and rough-weave / sun-baked lens ---
	var alt2 = _new_sim()
	alt2.place("alchemy_table", Vector2i(0, 0), 1)
	alt2.place("chest", Vector2i(1, 0), 0)
	alt2.accept(Vector2i(0, 0), "sugar_crystal", Vector2i(-1, 0))
	alt2.accept(Vector2i(0, 0), "honey", Vector2i(-1, 0))
	alt2.step(0.1)
	alt2.step(6.0)
	for i in 3:
		alt2.step(1.0)
	_check(alt2.stored("sweet_elixir") == 2, "candied elixir alternate yields 2 sweet elixirs")

	var lens = _new_sim()
	lens.place("ember_hearth", Vector2i(0, 0), 1)
	lens.place("chest", Vector2i(1, 0), 0)
	lens.accept(Vector2i(0, 0), "quartz", Vector2i(-1, 0))
	lens.accept(Vector2i(0, 0), "stone", Vector2i(-1, 0))
	lens.step(0.1)
	_check(lens.machines[Vector2i(0, 0)].recipe == "", "ember hearth waits for a second quartz")
	lens.accept(Vector2i(0, 0), "quartz", Vector2i(-1, 0))
	lens.step(0.1)
	_check(lens.machines[Vector2i(0, 0)].recipe == "ember_glass", "ember hearth picks default glass recipe")
	lens.step(4.0)
	for i in 4:
		lens.step(1.0)
	_check(lens.stored("moon_glass") == 2, "ember hearth default recipe yields 2 Moon Glass")
	var lens2 = _new_sim()
	lens2.place("ember_hearth", Vector2i(0, 0), 1)
	lens2.place("chest", Vector2i(1, 0), 0)
	for i in 3:
		lens2.accept(Vector2i(0, 0), "quartz", Vector2i(-1, 0))
	lens2.step(0.1)
	_check(lens2.machines[Vector2i(0, 0)].recipe == "sun_baked_lens", "3 quartz picks sun-baked lens alternate")
	lens2.step(6.0)
	_check(lens2.stored("glass_lens") == 1, "sun-baked lens outputs a lens")

	# --- by-product loop: alembic makes Moon Dew + Petal Residue; cauldron recycles residue ---
	var dew = _new_sim()
	dew.place("grand_alembic", Vector2i(0, 0), 1)
	dew.place("chest", Vector2i(1, 0), 0)
	dew.accept(Vector2i(0, 0), "moon_potion", Vector2i(-1, 0))
	dew.accept(Vector2i(0, 0), "spring_water", Vector2i(-1, 0))
	dew.accept(Vector2i(0, 0), "spring_water", Vector2i(-1, 0))
	dew.step(0.1)
	dew.step(6.0)
	for i in 4:
		dew.step(1.0)
	_check(dew.stored("moon_dew") == 2, "alembic outputs 2 Moon Dew")
	_check(dew.stored("petal_residue") == 1, "by-product goes to the bag")
	_check(dew.stored("petal_residue") is int, "by-product count is int")
	var side = _new_sim()
	side.place("grand_alembic", Vector2i(0, 0), 1)
	side.place("chest", Vector2i(1, 0), 1)
	side.place("big_trunk", Vector2i(0, -1), 0)
	side.accept(Vector2i(0, 0), "moon_potion", Vector2i(-1, 0))
	side.accept(Vector2i(0, 0), "spring_water", Vector2i(-1, 0))
	side.accept(Vector2i(0, 0), "spring_water", Vector2i(-1, 0))
	for i in 12:
		side.step(1.0)
	_check(side.machines[Vector2i(0, -1)].contents.get("petal_residue", 0) == 1, "by-product leaves through the left side")
	_check(side.totals.get("petal_residue", 0) == 0, "routed by-product skips the bag")
	# A ribbon that leads in on the left can't carry leftovers off: they go in the bag and the line runs on.
	var led = _new_sim()
	led.place("grand_alembic", Vector2i(0, 0), 1)
	led.place("chest", Vector2i(1, 0), 1)
	led.place("ribbon", Vector2i(0, -1), 2)
	for round in 2:
		led.accept(Vector2i(0, 0), "moon_potion", Vector2i(-1, 0))
		led.accept(Vector2i(0, 0), "spring_water", Vector2i(-1, 0))
		led.accept(Vector2i(0, 0), "spring_water", Vector2i(-1, 0))
		for i in 12:
			led.step(1.0)
	_check(led.machines[Vector2i(1, 0)].contents.get("moon_dew", 0) == 4, "leftovers don't stop the dew when a ribbon leads in on the left")
	_check(led.totals.get("petal_residue", 0) == 2, "and they end up in the bag")
	dew.place("cauldron", Vector2i(0, 5), 1)
	dew.place("chest", Vector2i(1, 5), 0)
	dew.accept(Vector2i(0, 5), "petal_residue", Vector2i(-1, 5))
	dew.accept(Vector2i(0, 5), "spring_water", Vector2i(-1, 5))
	dew.step(0.1)
	dew.step(4.0)
	for i in 4:
		dew.step(1.0)
	_check(dew.stored("moonpetal") == 2, "petal residue recycles into 2 Moonpetals")
	_check(dew.stored("moon_dew") == 2, "primary output still reaches the chest")

	# --- merger: routes side inputs forward, rejects head-on input ---
	var merge = _new_sim()
	merge.place("ribbon_merger", Vector2i(0, 0), 0)
	merge.place("ribbon", Vector2i(0, -1), 0)
	merge.place("chest", Vector2i(0, -2), 0)
	_check(not merge.accept(Vector2i(0, 0), "moonpetal", Vector2i(0, -1)), "merger rejects input from its output side")
	_check(merge.accept(Vector2i(0, 0), "moonpetal", Vector2i(-1, 0)), "merger accepts from left")
	merge.step(1.0)
	merge.step(1.0)
	_check(merge.stored("moonpetal") == 1, "merged item reaches chest")
	_check(merge.accept(Vector2i(0, 0), "sugar_crystal", Vector2i(0, 1)), "merger accepts from behind")

	# --- gatherer specialisation ---
	var gather_test = _new_sim()
	gather_test.source_nodes[Vector2i(0, 0)] = "moonpetal"
	gather_test.source_nodes[Vector2i(2, 0)] = "quartz"
	_check(not gather_test.can_place("crystal_chipper", Vector2i(0, 0)), "crystal chipper rejects herb patch")
	_check(gather_test.can_place("crystal_chipper", Vector2i(2, 0)), "crystal chipper fits quartz node")
	_check(not gather_test.can_place("kiln", Vector2i(0, 0)), "machines can't sit on a source node")

	# --- 1 -> many output count: carpenter bench makes 3 planks per 2 timber ---
	var wood = _new_sim()
	wood.place("carpenter_bench", Vector2i(0, 0), 1)
	wood.place("chest", Vector2i(1, 0), 0)
	wood.accept(Vector2i(0, 0), "wood", Vector2i(-1, 0))
	wood.accept(Vector2i(0, 0), "wood", Vector2i(-1, 0))
	wood.step(0.1)
	wood.step(3.0)
	for i in 6:
		wood.step(1.0)
	_check(wood.stored("plank") == 3, "bench pushes all 3 planks")

	# --- ribbon Mk6 and gatherer Mk2 fast tiers ---
	var fast = _new_sim()
	fast.place("ribbon_mk6", Vector2i(0, 0), 1)
	fast.place("chest", Vector2i(1, 0), 0)
	fast.accept(Vector2i(0, 0), "moonpetal", Vector2i(-1, 0))
	fast.step(0.12)
	_check(fast.stored("moonpetal") == 1 and fast.machines[Vector2i(0, 0)].item == "", "Gale/Tempest ribbon moves fast")

	var g2 = _new_sim()
	g2.source_nodes[Vector2i(0, 0)] = "moonpetal"
	g2.source_nodes[Vector2i(3, 0)] = "moonpetal"
	g2.place("gatherer_mk2", Vector2i(0, 0), 1)
	g2.place("chest", Vector2i(1, 0), 0)
	g2.place("gatherer", Vector2i(3, 0), 1)
	g2.place("chest", Vector2i(4, 0), 0)
	g2.step(1.4)
	_check(g2.stored("moonpetal") == 1, "Bountiful Gatherer Mk2 gathers faster than Mk1")
	_check(g2.machines[Vector2i(3, 0)].output == "", "base gatherer still waiting at 1.4s")

	# --- liquid-only storage machines: Rain Barrel and Cistern ---
	var fluids = _new_sim()
	fluids.place("rain_barrel", Vector2i(0, 0), 0)
	fluids.place("cistern", Vector2i(2, 0), 0)
	_check(not fluids.accept(Vector2i(0, 0), "quartz", Vector2i(-1, 0)), "rain barrel rejects solids")
	_check(fluids.accept(Vector2i(0, 0), "spring_water", Vector2i(-1, 0)), "rain barrel accepts liquids")
	_check(not fluids.accept(Vector2i(2, 0), "stone", Vector2i(1, 0)), "cistern rejects solids")
	_check(fluids.accept(Vector2i(2, 0), "moon_dew", Vector2i(1, 0)), "cistern accepts liquids")
	_check(fluids.stored("spring_water") == 1 and fluids.stored("moon_dew") == 1, "liquid storage keeps liquids")

	# --- costs and refunds (ribbon cost = 1 Moonpetal), outside Creative ---
	var free = _new_sim()
	free.totals = {}
	_check(free.build("cauldron", Vector2i(0, 0), 0), "creative builds for free")
	_check(free.dismantle(Vector2i(0, 0)) and free.totals.is_empty(), "creative refunds nothing")
	sim.creative = false
	sim.totals = {"moonpetal": 3}
	_check(not sim.build("chest", Vector2i(0, 5), 0), "can't build without the cost")
	_check(sim.missing_for("chest") == {"moonpetal": 5}, "missing_for reports the shortfall")
	_check(sim.build("ribbon", Vector2i(0, 5), 0), "build ribbon")
	_check(sim.totals.moonpetal == 2, "ribbon cost paid")
	_check(sim.dismantle(Vector2i(0, 5)), "dismantle ribbon")
	_check(sim.totals.moonpetal == 3, "ribbon cost refunded")
	_check(not sim.machines.has(Vector2i(0, 5)), "dismantled cell is empty")

	# Dismantling a working processor refunds its buffer and active inputs too.
	var refund = _new_sim()
	refund.creative = false
	refund.place("alchemy_table", Vector2i(0, 0), 1)
	refund.accept(Vector2i(0, 0), "moon_potion", Vector2i(-1, 0))
	refund.accept(Vector2i(0, 0), "moon_glass", Vector2i(-1, 0))
	refund.step(0.1)
	_check(refund.machines[Vector2i(0, 0)].recipe == "starlight_tonic", "recipe active before dismantle")
	refund.dismantle(Vector2i(0, 0))
	_check(refund.stored("moon_potion") == 1 and refund.stored("moon_glass") == 1, "active inputs refunded")
	_check(refund.stored("wood") == 6 and refund.stored("stone") == 4, "machine cost refunded")

	# --- stops have names of their own ---
	var post = _new_sim()
	for i in 30:
		post.place("broom_post", Vector2i(i, 0), 0)
	var called := {}
	for c in post.machines:
		called[post.title_of(c)] = true
	_check(called.size() == 30 and post.title_of(Vector2i(0, 0)).contains(" Post"), "thirty posts, thirty names")
	post.set_title(Vector2i(3, 0), "  Home  ")
	post.set_title(Vector2i(4, 0), "Home")
	_check(post.title_of(Vector2i(3, 0)) == "Home" and post.title_of(Vector2i(4, 0)) == "Home 2", "a name of her own, told apart from another")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(post.to_save()))
	kept.machines[5].erase("title")
	var older = _new_sim()
	older.from_save(kept)
	_check(older.title_of(Vector2i(3, 0)) == "Home" and older.title_of(Vector2i(5, 0)) != "Broom Post", "names are saved, and an older post is given one")
	post.set_title(Vector2i(3, 0), "")
	_check(post.title_of(Vector2i(3, 0)) != "", "never nameless")

	# --- hand-gathering only on free source nodes ---
	sim.source_nodes[Vector2i(0, 9)] = "moonpetal"
	_check(sim.gather(Vector2i(0, 9)) == "moonpetal" and sim.totals.moonpetal == 4, "gather from free node")
	_check(sim.gather(Vector2i(0, 0)) == "", "can't gather under a gatherer")

	# --- chests keep their own contents, unload forward, and trade with the bag ---
	var box = _new_sim()
	box.place("chest", Vector2i(0, 0), 1)
	for i in 3:
		box.accept(Vector2i(0, 0), "wood", Vector2i(-1, 0))
	box.accept(Vector2i(0, 0), "stone", Vector2i(-1, 0))
	_check(box.machines[Vector2i(0, 0)].contents == {"wood": 3, "stone": 1}, "chest holds its own items")
	_check(box.totals.is_empty() and box.stored("wood") == 3, "chest items are not in the bag")
	_check(box.take(Vector2i(0, 0), "wood", 2) == 2 and box.totals.wood == 2, "take from chest into bag")
	_check(box.put(Vector2i(0, 0), "wood", 5) == 2 and box.machines[Vector2i(0, 0)].contents.wood == 3, "put bag items back")
	_check(box.set_out_filter(Vector2i(0, 0), "stone"), "chest output filter")
	box.place("ribbon", Vector2i(1, 0), 1)
	box.place("big_trunk", Vector2i(2, 0), 1)
	for i in 120:
		box.step(1.0 / 60.0)
	_check(box.machines[Vector2i(2, 0)].contents == {"stone": 1}, "chest unloads only the filtered item onto a ribbon")
	_check(box.machines[Vector2i(0, 0)].contents == {"wood": 3}, "unfiltered items stay in the chest")
	var tiny = _new_sim()
	tiny.place("rain_barrel", Vector2i(0, 0), 0)
	tiny.machines[Vector2i(0, 0)].contents = {"spring_water": 800}
	_check(not tiny.accept(Vector2i(0, 0), "spring_water", Vector2i(-1, 0)), "full barrel refuses")
	tiny.place("chest", Vector2i(4, 0), 0)
	var many := {}
	for id: String in tiny.ITEMS.keys().slice(0, 24):
		many[id] = 1
	tiny.machines[Vector2i(4, 0)].contents = many
	_check(tiny.slots_used(Vector2i(4, 0)) == 24 and tiny.room_for(Vector2i(4, 0), "wood", 500) == 99 and tiny.room_for(Vector2i(4, 0), "plank", 500) == 0, "a slot holds one stack of one thing")
	tiny.machines[Vector2i(4, 0)].contents = {"wood": 150}
	_check(tiny.room_for(Vector2i(4, 0), "wood", 9999) == 2250 and tiny.room_for(Vector2i(4, 0), "stone", 9999) == 2200, "twenty-four slots of a hundred")
	var moved = _new_sim()
	moved.from_save(JSON.parse_string(JSON.stringify(box.to_save())))
	_check(moved.machines[Vector2i(0, 0)].contents.wood == 3 and moved.machines[Vector2i(0, 0)].contents.wood is int, "contents survive JSON as ints")
	_check(moved.machines[Vector2i(0, 0)].out_filter == "stone" and moved.creative, "out filter and mode survive save")
	moved.dismantle(Vector2i(0, 0))
	_check(moved.totals.get("wood", 0) == 3, "dismantling a chest empties it into the bag")

	# --- broom posts fly a chest's worth of items across the island ---
	var air = _new_sim()
	var a := Vector2i(0, 0)
	var b := Vector2i(100, 0)
	air.place("broom_post", a, 1)
	air.place("broom_post", b, 1)
	_check(air.set_link(a, b), "link posts")
	for i in 25:
		air.accept(a, "wood", Vector2i(-1, 0))
	_check(air.link_of(a) == b, "link reads back")
	air.step(0.1)
	_check(air.machines[a].trip >= 0.0 and air.machines[a].cargo.get("wood", 0) == 20, "broom takes a load of 20")
	for i in 40:
		air.step(1.0)
	_check(air.machines[b].contents.get("wood", 0) == 25, "both flights arrive at the far post")
	air.set_out_filter(b, "any")
	air.place("chest", Vector2i(101, 0), 1)
	for i in 40:
		air.step(1.0)
	_check(air.machines[Vector2i(101, 0)].contents.get("wood", 0) == 25, "far post unloads onto what it faces")
	var air2 = _new_sim()
	air2.from_save(JSON.parse_string(JSON.stringify(air.to_save())))
	_check(air2.link_of(a) == b, "link survives save")
	var picky = _new_sim()
	picky.place("broom_post", a, 1)
	picky.place("broom_post", b, 1)
	picky.set_link(a, b)
	_check(picky.set_carries(a, "stone") and not picky.set_carries(a, "nonsense"), "broom cargo filter accepts real items only")
	for i in 5:
		picky.accept(a, "wood", Vector2i(-1, 0))
		picky.accept(a, "stone", Vector2i(-1, 0))
	for i in 20:
		picky.step(1.0)
	_check(picky.machines[b].contents.get("stone", 0) == 5 and not picky.machines[b].contents.has("wood"), "broom carries only the chosen item")
	_check(picky.machines[a].contents.get("wood", 0) == 5, "other items wait at the post")
	var picky2 = _new_sim()
	picky2.from_save(JSON.parse_string(JSON.stringify(picky.to_save())))
	_check(picky2.machines[a].carries == "stone", "cargo filter survives save")

	# --- save/load round-trip through JSON, including buffer + active recipe ---
	var buffer_sim = _new_sim()
	buffer_sim.place("alchemy_table", Vector2i(0, 0), 1)
	buffer_sim.place("chest", Vector2i(1, 0), 0)
	buffer_sim.accept(Vector2i(0, 0), "moon_potion", Vector2i(-1, 0))
	var buffered_json := JSON.stringify(buffer_sim.to_save())
	var buffered_loaded = _new_sim()
	buffered_loaded.from_save(JSON.parse_string(buffered_json))
	_check(buffered_loaded.machines[Vector2i(0, 0)].in_items.get("moon_potion", 0) == 1, "buffered input survives save")
	buffered_loaded.accept(Vector2i(0, 0), "moon_glass", Vector2i(-1, 0))
	buffered_loaded.step(0.1)
	buffered_loaded.step(4.0)
	_check(buffered_loaded.stored("starlight_tonic") == 1, "loaded buffer completes recipe")

	# A selected recipe filters new ingredients, preserves the running batch and survives JSON.
	var configured = _new_sim()
	var processor := Vector2i(0, 0)
	var inlet := Vector2i(-1, 0)
	configured.place("cauldron", processor, 1)
	configured.place("chest", Vector2i(1, 0), 0)
	configured.accept(processor, "glowcap", inlet)
	_check(not configured.select_recipe(processor, "glass_lens"), "foreign recipe cannot be selected")
	_check(configured.select_recipe(processor, "moon_potion"), "choose cauldron recipe")
	_check(configured.stored("glowcap") == 1, "selection returns buffered ingredient")
	_check(not configured.accept(processor, "sugar_crystal", inlet), "selection filters unrelated ingredient")
	_check(configured.accept(processor, "moonpetal", inlet), "selection accepts matching ingredient")
	configured.step(0.1)
	_check(configured.select_recipe(processor, "sweet_elixir"), "queue different recipe while brewing")
	configured.step(3.1)
	_check(configured.stored("moon_potion") == 1, "current brew finishes after changing selection")
	_check(configured.accept(processor, "sugar_crystal", inlet), "new selection applies to next batch")
	var restored = _new_sim()
	restored.from_save(JSON.parse_string(JSON.stringify(configured.to_save())))
	_check(restored.machines[processor].selected_recipe == "sweet_elixir", "recipe choice survives JSON")
	_check(restored.select_recipe(processor, ""), "restore automatic recipe matching")
	_check(restored.accept(processor, "moonpetal", inlet), "automatic mode accepts other recipes again")
	configured.free()
	restored.free()

	# A Soaring Ribbon: in at one end, out at the other, in order, and back in the bag when it comes down.
	var arc = _new_sim()
	var start := {"cell": Vector2i(0, 0), "dir": 1, "h": 0.0, "ground": true}
	var stop := {"cell": Vector2i(8, 5), "dir": 2, "h": 0.0, "ground": true}
	_check(not arc.place_arc(start, {"cell": Vector2i(0, 1), "dir": 1, "h": 0.0, "ground": true}, 0.0) and arc.machines.is_empty(), "too short an arc leaves nothing behind")
	_check(arc.place_arc(start, stop, 2.0) and arc.machines.size() == 2, "an arc fills two cells")
	arc.place("chest", Vector2i(8, 6), 0)
	_check(arc.accept(Vector2i(0, 0), "moonpetal", Vector2i(-1, 0)) and not arc.accept(Vector2i(0, 0), "wood", Vector2i(-1, 0)), "things keep their distance on it")
	for i in 30:
		arc.step(0.05)
	_check(arc.accept(Vector2i(0, 0), "wood", Vector2i(-1, 0)), "the next can follow")
	var arc_saved = _new_sim()
	arc_saved.from_save(JSON.parse_string(JSON.stringify(arc.to_save())))
	_check(arc_saved.machines[Vector2i(0, 0)].load.size() == 2 and arc_saved.machines[Vector2i(0, 0)].to == [8, 5], "an arc and its load survive a save")
	for i in 600:
		arc.step(0.05)
		arc_saved.step(0.05)
	_check(arc.stored("moonpetal") == 1 and arc.stored("wood") == 1 and arc_saved.stored("wood") == 1, "everything arrives")
	arc.accept(Vector2i(0, 0), "honey", Vector2i(-1, 0))
	_check(arc.dismantle(Vector2i(8, 5)) and arc.machines.size() == 1 and int(arc.totals.get("honey", 0)) == 1, "taking down either end takes down both")
	arc.free()
	arc_saved.free()

	# By hand: out of the bag and back into it, with no ribbon, and nothing lost on the way.
	var hand = _new_sim()
	hand.place("kiln", Vector2i(0, 0), 0)
	hand.totals = {"quartz": 7}
	_check(hand.can_feed("moon_glass") == 3 and not hand.feed(Vector2i(0, 0), "moon_glass", 4), "she can't make more than she has things for")
	_check(hand.feed(Vector2i(0, 0), "moon_glass", 3) and int(hand.totals.quartz) == 1, "three batches go in")
	_check(not hand.feed(Vector2i(0, 0), "glass_jar", 1), "one thing at a time")
	for i in 90:
		hand.step(0.05)
	var hand_saved = _new_sim()
	hand_saved.from_save(JSON.parse_string(JSON.stringify(hand.to_save())))
	for i in 400:
		hand.step(0.05)
		hand_saved.step(0.05)
	_check(int(hand.totals.moon_glass) == 3 and int(hand_saved.totals.moon_glass) == 3, "three come back, a save in the middle or no")
	_check(hand.machines[Vector2i(0, 0)].output == "" and hand.fed(Vector2i(0, 0)) == 0, "and the machine is free again")
	hand.feed(Vector2i(0, 0), "glass_jar", 2)
	hand.step(0.05)
	_check(hand.dismantle(Vector2i(0, 0)) and int(hand.totals.moon_glass) == 3, "taking it down gives everything back")
	hand.place("kiln", Vector2i(0, 0), 0)
	hand.accept(Vector2i(0, 0), "quartz", Vector2i(0, 1))
	hand.feed(Vector2i(0, 0), "glass_jar", 1)
	for i in 80:
		hand.step(0.05)
	hand.accept(Vector2i(0, 0), "quartz", Vector2i(0, 1))
	for i in 100:
		hand.step(0.05)
	_check(int(hand.totals.glass_jar) == 2 and hand.machines[Vector2i(0, 0)].output == "moon_glass", "what ribbons bring waits its turn and is still made")
	_check(hand.collect(Vector2i(0, 0)) == {"moon_glass": 1} and int(hand.totals.moon_glass) == 3, "what is ready can be taken by hand")
	hand.free()
	hand_saved.free()

	# --- two things on one ribbon: it stops, says why, and a chest before the machine puts it right ---
	for with_chest in [false, true]:
		var mixed = _new_sim()
		mixed.place("jarring_table", Vector2i(0, 0), 0)
		mixed.place("chest", Vector2i(0, -1), 0)
		mixed.machines[Vector2i(0, -1)].out_filter = mixed.FILTER_NONE
		mixed.select_recipe(Vector2i(0, 0), "dew_jar")
		if with_chest:
			mixed.place("chest", Vector2i(0, 1), 0)
			mixed.machines[Vector2i(0, 1)].out_filter = mixed.FILTER_ANY
		var mouth := Vector2i(0, 2) if with_chest else Vector2i(0, 1)
		mixed.place("ribbon", mouth, 0)
		var line := []
		for i in 30:
			line.append("glass_jar" if i < 14 else "moon_dew")
		for i in 1200:
			if not line.is_empty() and mixed.accept(mouth, line[0], mouth + Vector2i(0, 1)):
				line.pop_front()
			mixed.step(0.05)
		if with_chest:
			_check(mixed.stored("dew_jar") == 16, "a chest facing the machine hands over what's wanted: %d" % mixed.stored("dew_jar"))
			_check(mixed.in_the_way(Vector2i(0, 0)).is_empty(), "and nothing is in the way")
		else:
			_check(mixed.stored("dew_jar") == 0 and mixed.in_the_way(Vector2i(0, 0)) == ["glass_jar", "behind"], "what's in the way is named")
			_check(mixed.still_needs(Vector2i(0, 0)) == {"moon_dew": 2}, "and what's still wanted: %s" % mixed.still_needs(Vector2i(0, 0)))
		mixed.free()

	# --- a stack of each thing: what comes mixed needn't come in order, whatever is being made ---
	var stacks = _new_sim()
	stacks.place("alchemy_table", Vector2i(0, 0), 0)
	stacks.place("chest", Vector2i(0, -1), 0)
	stacks.select_recipe(Vector2i(0, 0), "storm_lamp")   # two stormglass and a jar
	var mixed_up := ["glass_jar", "glass_jar", "stormglass", "glass_jar", "stormglass", "stormglass", "stormglass", "stormglass", "stormglass"]
	for i in 900:
		if not mixed_up.is_empty() and stacks.accept(Vector2i(0, 0), mixed_up[0], Vector2i(0, 1)):
			mixed_up.pop_front()
		stacks.step(0.05)
	_check(mixed_up.is_empty() and stacks.stored("storm_lamp") == 3, "a mixed row is all used: %s, %d" % [mixed_up, stacks.stored("storm_lamp")])
	var took := 0
	while stacks.accept(Vector2i(0, 0), "glass_jar", Vector2i(0, 1)):
		took += 1
	_check(took == stacks.keeps("storm_lamp", "glass_jar") and stacks.accept(Vector2i(0, 0), "stormglass", Vector2i(0, 1)), "too much of one never shuts out the other")
	stacks.free()

	# --- machines over one another: each storey keeps to itself, and lifts go between ---
	var storeys = _new_sim()
	for up in 3:
		var hs := up * 3.0
		for x in 3:
			var at: Vector2i = storeys.slot_for(Vector2i(x, 0), hs)
			_check(not storeys.machines.has(at) and storeys.place(["chest", "ribbon", "chest"][x], at, 1, hs, up == 0), "storey %d has room at %d" % [up, x])
		storeys._store(storeys.slot_for(Vector2i(0, 0), hs), ["quartz", "wood", "stone"][up], 5)
	_check(storeys.slot_for(Vector2i(1, 0), 3.5) == storeys.slot_for(Vector2i(1, 0), 3.0), "but not between two storeys")
	storeys.place("ribbon", storeys.slot_for(Vector2i(3, 0), 0.0), 1, 0.0)
	storeys.place("ribbon_lift", storeys.slot_for(Vector2i(4, 0), 0.0), 1, 0.0)
	storeys.place("chest", storeys.slot_for(Vector2i(5, 0), 0.0), 1, 0.0)
	storeys.place("chest", storeys.slot_for(Vector2i(5, 0), 3.0), 1, 3.0, false)
	for i in 400:
		storeys.step(0.05)
	_check(storeys.stored("quartz") == 5 and storeys.machines[storeys.slot_for(Vector2i(5, 0), 3.0)].contents == {"quartz": 5}, "a lift goes to the storey above, though there's a chest beside it")
	_check(storeys.machines[storeys.slot_for(Vector2i(2, 0), 3.0)].contents == {"wood": 5} and storeys.machines[storeys.slot_for(Vector2i(2, 0), 6.0)].contents == {"stone": 5}, "what is on one storey stays on it")
	var storeys_again = _new_sim()
	storeys_again.from_save(JSON.parse_string(JSON.stringify(storeys.to_save())))
	_check(storeys_again.machines.size() == storeys.machines.size() and storeys_again.column(Vector2i(1, 0)).size() == 3 and storeys_again.cell_to_world(storeys_again.slot_for(Vector2i(1, 0), 6.0)) == storeys.cell_to_world(Vector2i(1, 0)), "all of it is saved")
	storeys.remove(Vector2i(1, 0))
	_check(storeys.slot_for(Vector2i(1, 0), 0.0) == Vector2i(1, 0) and storeys.machines.has(storeys.slot_for(Vector2i(1, 0), 3.0)), "taking the lowest leaves the others")
	storeys.free()
	storeys_again.free()

	var json := JSON.stringify(sim.to_save())
	var before: int = sim.machines.size()
	var loaded = _new_sim()
	loaded.source_nodes = sim.source_nodes.duplicate()
	loaded.from_save(JSON.parse_string(json))
	_check(loaded.machines.size() == before, "same machine count after load")
	_check(loaded.machines[Vector2i(3, 0)].type == "cauldron" and loaded.machines[Vector2i(3, 0)].dir == 1, "machine type and dir survive")
	_check(loaded.totals.moonpetal == 4 and loaded.totals.moonpetal is int, "stash survives as ints")
	_check(loaded.machines[Vector2i(0, 0)].in_items is Dictionary, "in_items survives as dictionary")
	for i in 60 * 10:
		loaded.step(1.0 / 60.0)
	_check(loaded.stored("moon_potion") > sim.stored("moon_potion"), "loaded factory keeps running")

	# What a machine makes in a minute, and what it says when it's stuck.
	var line = load("res://scripts/factory/factory_sim.gd").new()
	line.place("cauldron", Vector2i(3, 0), 1)
	_check(line.waits(Vector2i(3, 0)) == "", "a cauldron nobody feeds isn't stuck")
	line.place("ribbon", Vector2i(2, 0), 1)
	_check(line.trouble(Vector2i(3, 0)) == "hungry", "one with an empty ribbon is hungry")
	line.accept(Vector2i(2, 0), "wood", Vector2i(1, 0))
	for i in 120:
		line.step(1.0 / 60.0)
	_check(line.trouble(Vector2i(3, 0)) == "wrong", "wood at its door is no use to it: %s" % line.trouble(Vector2i(3, 0)))
	line.machines[Vector2i(2, 0)].item = ""
	line.place("ribbon", Vector2i(4, 0), 1)
	line.place("chest", Vector2i(5, 0), 1)
	var made := 0
	for i in 60 * 63:
		line.accept(Vector2i(2, 0), "moonpetal", Vector2i(1, 0))
		line.step(1.0 / 60.0)
	made = line.held(Vector2i(5, 0))
	var says: float = line.in_a_minute("moon_potion", line.machines[Vector2i(3, 0)])[1].moon_potion
	_check(says == 20.0 and absf(made - says) <= 2.0, "it makes what it says, %s a minute: %d" % [says, made])
	line.remove(Vector2i(5, 0))
	line.place("cauldron", Vector2i(5, 0), 1)
	line.select_recipe(Vector2i(5, 0), "sweet_elixir")
	for i in 60 * 30:
		line.accept(Vector2i(2, 0), "moonpetal", Vector2i(1, 0))
		line.step(1.0 / 60.0)
	_check(line.waits(Vector2i(3, 0)) == "full" and line.trouble(Vector2i(3, 0)) == "" and line.trouble(Vector2i(5, 0)) == "wrong", "only the one that holds up the rest says so")

	for s in [line, sim, loaded, crafting, alt, alt2, lens, lens2, dew, merge, gather_test, wood, refund, buffer_sim, buffered_loaded, fast, g2, fluids]:
		s.free()
	if _failures.is_empty():
		print("PASS")
		quit(0)
	else:
		for f in _failures:
			print("FAIL: ", f)
		quit(1)
