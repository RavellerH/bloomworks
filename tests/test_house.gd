extends SceneTree
## Headless test for a whole house from one rectangle: what goes where, the door, the steps, one step to
## undo, and saving. Run: godot --headless --path . -s res://tests/test_house.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _same(a: Dictionary, b: Dictionary) -> bool:
	return a.size() == b.size() and a.keys().all(func(k: Variant) -> bool: return b.has(k) and a[k] == b[k])


func _closed(house: RefCounted, plan: Script, what: String) -> void:
	for l in range(house.low, house.top):
		for side in 4:
			for e: Array in plan.edges(house.rect, l, side):
				_check(house.pieces.has(e[0]), "%s: closed all round (%s)" % [what, e[0]])
	for x in house.rect.size.x:
		for z in house.rect.size.y:
			for l: int in [house.low, house.top]:
				_check(house.pieces.has("tile|%d|%d|%d" % [house.rect.position.x + x, l, house.rect.position.y + z]), "%s: a floor and a roof" % what)


## A house that stands: pulled, raised, moved and turned.
func _shapes(s: Node, decor: Node, plan: Script, charm: Node) -> void:
	var shape: Script = load("res://scripts/build/house_shape.gd")
	var r := Rect2i(-6, 4, 4, 3)
	var key := "tile|%d|0|%d" % [r.position.x, r.position.y]
	var h: RefCounted = shape.of(key)
	_check(h != null and h.rect == r, "it knows the house again")
	if h == null:
		return
	_closed(h, plan, "as built")
	_check(h.things.size() == 3, "and its lamps")
	var south: String = plan.edges(r, h.low, 2)[0][0]
	var out: Array = h.painted_with(south, false)
	_check(out.size() == 14 and out.filter(func(a: Array) -> bool: return a[1]).size() == 7, "all its outside at once, whichever way a wall faces (%d)" % out.size())
	_check(h.painted_with("tile|%d|%d|%d" % [r.position.x, h.top, r.position.y], false).size() == 12, "or all of its roof")
	_corners(s, plan, r)
	var red: String = plan.edges(r, h.low, 1)[1][0]
	s.pieces[red]["paint"] = "ff0000"
	h = shape.of(key)
	var before: Dictionary = s.pieces.duplicate(true)
	var lamps: Dictionary = decor.items.duplicate(true)
	for side in 4:
		for k: int in [2, 1, -1]:
			var one: RefCounted = h.pulled(side, k)
			if one == h:
				continue
			_check(one.trouble == "", "side %d by %d: %s" % [side, k, one.trouble])
			_closed(one, plan, "side %d by %d" % [side, k])
			_check(one.doors().size() == 1, "still one door")
			_check(one.pieces.values().any(func(p: Dictionary) -> bool: return p.get("paint", "") == "ff0000"), "the red wall is still there")
			shape.put(h.to(one))
			var again: RefCounted = shape.of("tile|%d|0|%d" % [one.rect.position.x, one.rect.position.y])
			_check(again != null and again.rect == one.rect and _same(again.pieces, one.pieces), "side %d by %d stands as it should" % [side, k])
			shape.put(one.to(h))
			_check(_same(s.pieces, before) and _same(decor.items, lamps), "and back again to the last piece")
	var high: RefCounted = h.raised(1)
	_check(high.trouble == "", "another storey: " + high.trouble)
	_closed(high, plan, "two storeys")
	_check(high.pieces.values().filter(func(p: Dictionary) -> bool: return p.type == "stairs").size() - high.steps.size() == 1, "with stairs up to it")
	var three: RefCounted = h.raised(2)
	_closed(three, plan, "three storeys")
	_check(h.raised(5).top == three.top, "and no more than three")
	shape.put(h.to(three))
	var lower: RefCounted = shape.of(key).raised(-2)
	_check(_same(lower.pieces, h.pieces), "taken off again, it's what it was")
	shape.put(three.to(h))
	_check(_same(s.pieces, before), "all of it")
	var round_: RefCounted = h
	for i in 4:
		round_ = round_.moved(round_.rect.position, 1)
		_closed(round_, plan, "turned")
	_check(round_.pieces.keys().all(func(k: String) -> bool: return h.pieces.has(k)) and round_.low == h.low, "four turns and it's where it was")
	var there: RefCounted = h.moved(r.position + Vector2i(1, 1), 0)
	if there.check(h, h) == "":
		shape.put(h.to(there))
		_check(shape.of("tile|%d|0|%d" % [r.end.x, r.end.y]) != null, "it stands a tile further on")
		shape.put(there.to(h))
	_check(_same(s.pieces, before) and _same(decor.items, lamps), "and home again")
	_check(h.painted_with(red, false).size() == 14, "still one house")
	# another one against its east side: they open into each other
	var wing := Rect2i(r.end.x, r.position.y, 2, 2)
	var to: Vector2 = plan.middle(wing) + Vector2(0, 40)
	var new: Dictionary = plan.pieces(wing, h.low, 2, to)
	_check(plan.trouble(wing, new) == "", "a house may stand against another: " + plan.trouble(wing, new))
	_check(new.values().filter(func(p: Dictionary) -> bool: return p.type == "opening").size() == 2, "with two walls between them open")
	charm._of = [wing, 2, h.low, to]
	charm._all = new
	charm._trouble = ""
	charm._put_up()
	var both: Dictionary = s.pieces.duplicate(true)
	var w: RefCounted = shape.of("tile|%d|0|%d" % [wing.end.x - 1, wing.position.y])
	_check(w != null and w.rect == wing, "each can still be taken hold of")
	if w != null:
		for next: RefCounted in [w.pulled(1, 1), w.pulled(2, 1), w.pulled(3, -0), w.raised(0), w.moved(wing.position + Vector2i(0, 1), 0), w.moved(wing.position + Vector2i(0, 4), 0)]:
			var no: String = next.check(w, w)
			if "grows" in no:
				continue
			_check(no == "", "the wing: " + no)
			shape.put(w.to(next))
			for x in range(r.position.x, r.end.x):
				for z in range(r.position.y, r.end.y):
					if x in [r.position.x, r.end.x - 1] or z in [r.position.y, r.end.y - 1]:
						for side in 4:
							var beyond: Vector2i = Vector2i(x, z) + plan.SIDES[side]
							if not r.has_point(beyond):
								var kind: String = s.pieces.get(shape._edge(Vector2i(x, z), side, h.low), {}).get("type", "")
								_check((kind == "opening") == next.rect.has_point(beyond) and kind != "", "open where the other is, and closed where it isn't: %s %s" % [next.rect, kind])
			shape.put(next.to(w))
			_check(_same(s.pieces, both), "and the two as they were")
	charm.let_go()
	charm.build.edits.undo()
	_check(_same(s.pieces, before), "the wall is a wall again")
	# a floor out in the open beside it has a rail where it's a step too deep, but not where stairs go down
	var view: Script = load("res://scripts/build/structure_view.gd")
	var deck := "tile|%d|3|%d" % [r.position.x - 1, r.position.y]
	var high_house: Dictionary = plan.pieces(r, 3, 2, plan.middle(r) + Vector2(0, 40))
	s.restore_all(high_house.merged({deck: {"type": "foundation", "material": "cottage", "dir": 0, "open": false}}))
	_check(view._drops(deck, Vector2i(-1, 0)) and not view._drops("tile|%d|3|%d" % [r.position.x, r.position.y], Vector2i(-1, 0)), "a rail round the deck, and none in the house")
	s.restore("fill|%d|2|%d" % [r.position.x - 2, r.position.y], {"type": "stairs", "material": "cottage", "dir": 1, "open": false})
	_check(not view._drops(deck, Vector2i(-1, 0)), "and none at the stairs")
	for one: String in high_house.keys() + [deck, "fill|%d|2|%d" % [r.position.x - 2, r.position.y]]:
		if before.has(one):
			s.restore(one, before[one])
		else:
			s.remove(one)
	_check(_same(s.pieces, before), "taken down again")
	charm._choose(h)
	charm._take_hold(1)
	charm._become(h.pulled(1, 1))
	charm._set_down()
	_check(s.pieces.size() > before.size(), "pulled by hand")
	charm.build.edits.undo()
	_check(_same(s.pieces, before) and charm._mine.rect == r, "one step takes it back, and it's still chosen")
	var all_of_it: int = charm._mine.pieces.size()
	var stood: int = s.pieces.size()
	charm._take_down()
	_check(s.pieces.size() == stood - all_of_it and charm._mine == null, "the whole house can be taken away")
	charm.build.edits.undo()
	_check(_same(s.pieces, before), "and put back as it was")
	charm.let_go()


## A corner cut off with a slanted wall: what goes, what comes, and that it goes along with the house.
func _corners(s: Node, plan: Script, r: Rect2i) -> void:
	var shape: Script = load("res://scripts/build/house_shape.gd")
	var h: RefCounted = shape.of("tile|%d|0|%d" % [r.position.x, r.position.y])
	var before: Dictionary = s.pieces.duplicate(true)
	var door: String = h.doors()[0][0]
	var cuts := 0
	for c: Array in [[r.end.x - 1, r.position.y, 0], [r.position.x, r.end.y - 1, 0], [r.position.x, r.position.y, 1], [r.end.x - 1, r.end.y - 1, 1]]:
		var key := "diag|%d|%d|%d|%d" % [c[0], h.low, c[1], c[2]]
		_check(h.cut("diag|%d|%d|%d|%d" % [c[0], h.low, c[1], 1 - c[2]], {"type": "wall", "material": "cottage", "dir": 0, "open": false}) == null, "only across the corner, not toward it")
		var one: RefCounted = h.cut(key, {"type": "wall_window_box", "material": "cottage", "dir": 0, "open": false})
		_check(one != null, "a corner to cut")
		if one == null:
			continue
		if door in one._behind(key):
			_check(one.trouble != "", "not where the door is")
			continue
		_check(one.trouble == "", "cut: " + one.trouble)
		cuts += 1
		_check(one._behind(key).slice(0, 2).all(func(e: String) -> bool: return not one.pieces.has(e)), "the two walls behind it are gone")
		var front: Vector3 = s.piece_transform(key, 0).basis.z * (1.0 if one.pieces[key].dir < 2 else -1.0)
		var out_ := Vector3(one.corner_of(key).x, 0, one.corner_of(key).y)
		_check(front.dot(out_) > 0.0, "its flowers are outside")
		var changed: Array = h.to(one)
		shape.put(changed)
		_check(s.pieces.has(key) and s.pieces.size() == before.size() - 1, "one for two")
		var again: RefCounted = shape.of("tile|%d|0|%d" % [r.position.x, r.position.y])
		_check(_same(again.pieces, one.pieces), "it knows the house again, cut as it is")
		_check(again.painted_with(key, again.pieces[key].dir >= 2).size() == 2 * (r.size.x + r.size.y) - 1, "painted along with the rest of the outside")
		for side in 4:
			var wide: RefCounted = again.pulled(side, 1)
			_check(wide.trouble == "" and wide._slants().size() == 1, "pulled at %d it still has its corner: %s" % [side, wide.trouble])
			var there: String = wide._slants()[0]
			_check(wide._behind(there).slice(0, 2).all(func(e: String) -> bool: return not wide.pieces.has(e)), "and nothing behind it")
			for q in 4:
				for e: Array in plan.edges(wide.rect, wide.low, q):
					_check(wide.pieces.has(e[0]) or e[0] in wide._behind(there), "closed everywhere else (%s)" % e[0])
			shape.put(again.to(wide))
			var back: RefCounted = shape.of("tile|%d|0|%d" % [wide.rect.position.x, wide.rect.position.y]).pulled(side, -1)
			_check(back._slants() == [key] and back._behind(key).slice(0, 2).all(func(e: String) -> bool: return not back.pieces.has(e)), "and pulled back")
			shape.put(wide.to(again))
			_check(_same(s.pieces, again.pieces.merged(s.pieces)) and s.pieces.size() == before.size() - 1, "as it was")
		var high: RefCounted = again.raised(1)
		_check(high.trouble != "" or high.pieces.get(again._behind(key)[2], {}).get("type", "") == "pillar", "a post under the storey above")
		var turned: RefCounted = again.moved(r.position + Vector2i(20, 0), 1)
		_check(turned._slants().size() == 1 and turned.pieces[turned._slants()[0]].type == "wall_window_box", "turned round with the house")
		var way: int = turned.pieces[turned._slants()[0]].dir
		_check((turned._faces(turned._slants()[0]) > 0) == (way < 2), "and its flowers still outside")
		var home: Array = changed.map(func(e: Array) -> Array: return [e[0], e[1], e[3], e[2]])
		shape.put(home)
		_check(_same(s.pieces, before), "all of it back")
	_check(cuts >= 2, "corners were cut")


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	for i in 30:
		await process_frame
	var s: Node = root.get_node("Structures")
	var decor: Node = root.get_node("Decor")
	var plan: Script = load("res://scripts/build/house_plan.gd")
	_check(plan.rect(Vector2i(3, 3), Vector2i(3, 3)).size == Vector2i(2, 2), "never less than two by two")
	_check(plan.rect(Vector2i(0, 0), Vector2i(-20, 3)) == Rect2i(-5, 0, 6, 4), "no more than six along, and drawn either way")

	for size: Vector2i in [Vector2i(2, 2), Vector2i(4, 3), Vector2i(3, 5), Vector2i(6, 6)]:
		for side in 4:
			var r := Rect2i(Vector2i(-6, 4), size)
			var to: Vector2 = plan.middle(r) + Vector2(plan.SIDES[side]) * 40.0
			_check(plan.side_to(r, to) == side, "the door looks toward the way (%s, %d)" % [size, side])
			var all: Dictionary = plan.pieces(r, 1, side, to)
			var kinds := {}
			for key: String in all:
				kinds[all[key].type] = kinds.get(all[key].type, 0) + 1
				_check(s.PIECES[all[key].type].slot == key.get_slice("|", 0), "%s fits its slot" % key)
			_check(kinds.foundation == size.x * size.y and kinds.roof_auto == size.x * size.y, "a floor and a roof all over")
			_check(kinds.wall_door == 1, "one door")
			var walls := 0
			for key: String in all:
				walls += 1 if key.begins_with("edge") else 0
			_check(walls == 2 * (size.x + size.y), "closed all round")
			var at: Vector3 = plan.threshold(r, 1, side, to)
			var out: Vector2 = Vector2(at.x, at.z) - plan.middle(r)
			_check(out.dot(Vector2(plan.SIDES[side])) > 0.0, "the door is on its side")

	var build: Node = main.build
	var charm: Node = build._house
	build.set_physics_process(false)
	var before: int = s.pieces.size()
	var things: int = decor.items.size()
	build.set_tool("house")
	_check(build.tool == "house", "it's a tool")
	build.has_aim = true
	charm._from = Vector2i(-6, 4)
	build.aim_point = Vector3(-10, 0, 26)
	_check("16 by 12" in charm.hint(), "says how large: " + charm.hint())
	charm._put_up()
	charm.let_go()
	var there: int = s.pieces.size() - before
	_check(there > 38, "the house stands")
	_check(decor.items.size() == things + 3, "with a lamp by the door and two inside")
	await process_frame
	await process_frame
	charm._from = Vector2i(-6, 4)
	_check("in the way" in charm.hint(), "not twice in the same place")
	charm._put_up()
	_check(s.pieces.size() == before + there, "and nothing came of it")
	charm.let_go()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(s.to_save()))
	build.edits.undo()
	_check(s.pieces.size() == before and decor.items.size() == things, "one step takes it all back")
	build.edits.redo()
	_check(s.pieces.size() == before + there and decor.items.size() == things + 3, "and puts it up again")
	s.from_save(saved)
	await process_frame
	_check(s.pieces.size() == before + there, "it's saved like any other")

	_shapes(s, decor, plan, charm)

	if _failures.is_empty():
		print("PASS")
		quit(0)
	else:
		for f in _failures:
			print("FAIL: ", f)
		quit(1)
