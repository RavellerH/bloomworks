extends SceneTree
## Headless test for a house with life in it: everything one can use has its words, everybody can come over
## and says so in their own way, they get to the chairs through the door and round the table, and go home.
## Run: godot --headless --path . -s res://tests/test_visits.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var town: Node = root.get_node("Town")
	var decor: Node = root.get_node("Decor")
	var structures: Node = root.get_node("Structures")
	var visits: GDScript = load("res://scripts/town/visits.gd")
	var life: GDScript = load("res://scripts/build/home_life.gd")
	var manners: GDScript = load("res://scripts/town/manners.gd")
	var wheel: GDScript = load("res://scripts/player/spell_wheel.gd")
	town.debug_clock_frozen = true

	for type: String in decor.ITEMS:
		_check((decor.ITEMS[type].get("use", "") == "moment") == life.MOMENTS.has(decor.kind(type)), "%s: used or not, one of the two" % type)
	for type: String in life.MOMENTS:
		var m: Dictionary = life.MOMENTS[type]
		_check(m.hint != "", "%s: words for E" % type)
		if type == "mailbox":
			continue
		_check(m.lines.size() >= 3 or m.has("tune"), "%s: more than one thing comes of it" % type)
		_check(m.has("serve") or manners.GESTURES.has(m.does), "%s: her hands" % type)
		_check(not m.has("sound") or ResourceLoader.exists("res://assets/sounds/%s.ogg" % m.sound[0]), "%s: its sound" % type)
		for what: String in m.get("serve", []):
			_check(wheel.SNACKS.has(what), "%s: something to hold" % type)
	for r: Array in life.RECORDS:
		_check(ResourceLoader.exists("res://assets/music/%s.ogg" % r[0]), "record: %s" % r[0])
	town.minutes = 1440.0 * 4 + 14.5 * 60.0
	_check("14:30" in life.line("clock"), "the clock tells the time")

	for id: String in town.NPCS:
		_check(visits.FRIENDS.has(id), "%s can come" % id)
		if not visits.FRIENDS.has(id):
			continue
		var f: Dictionary = visits.FRIENDS[id]
		for words: String in [f.yes, f.hello, f.bye, f.likes[1]]:
			_check(words.length() > 5 and words.length() < 200, "%s: fits over a head (%d)" % [id, words.length()])
		for type: String in f.likes[0]:
			_check(decor.ITEMS.has(type), "%s likes %s, which there isn't" % [id, type])
		_check(not f.likes[0].is_empty(), "%s: something they'd go to" % id)
	for type: String in visits.ABOUT:
		_check(decor.ITEMS.has(type) and visits.ABOUT[type].size() >= 2, "about the %s" % type)

	town.friendship = {"pim": 5, "marlow": 5, "tobin": 5, "wren": 1}
	_check(visits.can_ask("pim") and not visits.can_ask("wren"), "friends can be asked")
	_check(not visits.invite("pim") and visits.pieces().is_empty(), "not without a chair")

	# a room of two tiles by two, with a door to the south, a table in the middle and a chair behind it
	for x in 2:
		structures.place("wall", "timber", "edge|%d|0|0|0" % x, 0)
		structures.place("wall" if x == 0 else "wall_door", "timber", "edge|%d|0|2|0" % x, 0)
		structures.place("wall", "timber", "edge|0|0|%d|1" % x, 0)
		structures.place("wall", "timber", "edge|2|0|%d|1" % x, 0)
	decor.place("bed", Vector3(1.2, 0, 1.5), 0.0)
	decor.place("table", Vector3(4.0, 0, 3.5), 0.0)
	var chair: int = decor.place("chair", Vector3(4.0, 0, 1.2), 0.0)
	decor.place("bookshelf", Vector3(6.8, 0, 0.4), 0.0)
	decor.place("chair", Vector3(4.0, 3.0, 1.2), 0.0)     # upstairs
	_check(visits.home() == Vector3(1.2, 0, 1.5), "home is where the bed is")
	_check(visits.pieces().size() == 4, "what there is for a guest: %d" % visits.pieces().size())
	_check(visits.invite("pim") and visits.guests.pim.piece == chair and visits.guests.pim.act == "sit", "the chair first")
	_check(town.scheduled("pim")[0] == "visit:pim:0" and town.whereabouts("pim") == "at your place", "that's where she is")
	_check(not visits.can_ask("pim"), "not twice")
	var way: Array = town.route("counter:bakery", "visit:pim:0")
	_check(way[-1].distance_to(town.place("visit:pim:0")[0]) < 0.01, "all the way to the chair")
	var grid: AStarGrid2D = visits.floor_plan()
	var through := false
	var i: int = way.find(Vector3(0, 0, -30))
	_check(i >= 0, "by the road")
	for k in range(i + 1, way.size() - 1):
		var c: Vector2i = visits._cell(grid, way[k])
		_check(not grid.is_point_solid(c), "a corner in the open: %s" % way[k])
		if k > i + 1:
			var a := Vector2(way[k - 1].x, way[k - 1].z)
			var b := Vector2(way[k].x, way[k].z)
			if (a.y - 8.0) * (b.y - 8.0) <= 0.0 and a.y != b.y:
				var x := lerpf(a.x, b.x, (8.0 - a.y) / (b.y - a.y))
				through = through or absf(x - 6.0) < 0.6
	_check(through, "in at the door: %s" % [way.slice(i)])
	visits.guests.pim.came = true
	_check(visits.invite("marlow") and visits.guests.marlow.piece != chair, "nobody sits on anybody")
	_check(town.scheduled("marlow")[1] == "idle", "standing")
	visits.guests.erase("marlow")
	_check(visits.can_ask("tobin"), "children, in the afternoon")
	town.minutes += 150.0
	_check(not visits.can_ask("tobin") and visits.can_ask("marlow"), "but not in the evening")
	var before: float = town.friendship.pim * 100 + town.warmth("pim")
	visits.send_home("pim")
	_check(not town.scheduled("pim")[0].begins_with("visit:") and town.friendship.pim * 100 + town.warmth("pim") > before, "home again, and glad of it")
	var back: Array = town.route("visit:pim:0", "front:cafe")
	_check(back.size() > 5 and back.find(town.GATE) > 0, "out, and by the gate")
	visits.invite("pim")
	town.from_save(town.to_save())
	_check(visits.guests.is_empty(), "a new day starts at home")

	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS, %d things and %d friends" % [life.MOMENTS.size(), visits.FRIENDS.size()] if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
