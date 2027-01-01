extends SceneTree
## Headless test for windows in a roof and its three slopes: where they fit, what is said when they don't, that
## the roof is open under them, and that they stay with the house. Run: godot --headless --path . -s res://tests/test_roofs.gd

const HAND := "extends Node3D
var aim_point := Vector3.ZERO
var aimed_object := \"\"
var has_aim := true
var tool := \"dormer\"
var said := \"\"
var _ghost_ok := StandardMaterial3D.new()
var edits = load(\"res://scripts/build/edits.gd\").new()
func say(what: String) -> void: said = what
func _cast(_how: String, _dye := Color.WHITE) -> void: pass
"
var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var st: Node = root.get_node("Structures")
	var plan: GDScript = load("res://scripts/build/house_plan.gd")
	var shape: GDScript = load("res://scripts/build/house_shape.gd")
	var window: GDScript = load("res://scripts/build/roof_window.gd")
	var charm: GDScript = load("res://scripts/build/roof_charm.gd")
	var view: GDScript = load("res://scripts/build/structure_view.gd")
	var l := 12
	var r := Rect2i(4, 4, 3, 2)
	st.restore_all(plan.pieces(r, l, 2, Vector2(20, 90)))
	var top := (l + 1) * 3.0
	var tile := func(x: int, z: int) -> String: return "tile|%d|%d|%d" % [x, l + 1, z]
	var south := Vector3(22, top + 1, 23)

	var got: Array = charm.plan(tile.call(5, 5), "dormer", south)
	_check(got[1] == "" and got[0].window == "dormer" and got[0].dir == 2, "a dormer looks out to the nearer side: %s" % [got])
	_check(charm.plan(tile.call(5, 4), "skylight", Vector3(22, top, 17))[0].get("dir", -1) == 0, "and on the other slope the other way")
	for pitch in 3:                                             # every slope, every depth of house
		for deep in range(1, 7):
			for z in deep:
				for kind: String in ["dormer", "skylight"]:
					for hip: bool in [false, true]:
						var rect := Rect2i(0, 0, 8, deep)
						var p: float = view.PITCHES[pitch]
						var at: Dictionary = window.spot(kind, Vector2i(3, z), rect, true, hip, 2, p)
						if at.is_empty():
							continue
						var what := "%s, slope %d, %d deep, row %d" % [kind, pitch, deep, z]
						_check(at.v1 <= deep * 2.0 + 0.01 and at.v0 > -0.1, what + ": on the slope")
						_check(at.v0 >= floorf(at.v0 / 4.0) * 4.0 and at.v1 <= floorf(at.v0 / 4.0) * 4.0 + 4.01, what + ": within its tile")
						if kind == "dormer":
							_check(p * at.v0 + at.high + window.WIDE.dormer * window.PEAK < p * deep * 2.0, what + ": lower than the ridge")
	_check(not window.spot("dormer", Vector2i(0, 0), Rect2i(0, 0, 3, 1), true, false, 2, view.PITCHES[2]).is_empty(), "a small steep house has room for a dormer")
	_check(window.spot("dormer", Vector2i(0, 0), Rect2i(0, 0, 3, 1), true, false, 2, view.PITCHES[1]).is_empty(), "but not with the usual roof")
	_check(window.spot("dormer", Vector2i(0, 1), Rect2i(0, 0, 4, 2), true, true, 2, view.PITCHES[1]).is_empty(), "nor at the corner of a hip roof")

	var stack: PackedStringArray = st.pieces.keys().filter(func(k: String) -> bool: return st.pieces[k].type == "chimney")[0].split("|")
	var by := Vector3(stack[1].to_int() + 0.5, top, stack[3].to_int() + 0.5)
	var back := 0 if by.z < 24 - 4 else 2
	_check("chimney" in charm.plan(tile.call(floori(by.x / 4), floori(by.z / 4)), "dormer", Vector3(by.x, top, 17 if back == 0 else 23))[1], "not through the chimney")

	# the roof is open under it
	for kind: String in ["dormer", "skylight"]:
		st.pieces[tile.call(5, 5)].merge({"window": kind, "dir": 2}, true)
		var key: String = tile.call(5, 5)
		var node: Node3D = view.build_piece("roof_auto", "cottage", key, st.pieces[key])
		var it: Dictionary = charm.roof(key)
		var at: Dictionary = window.spot(kind, it.tile, it.rect, it.x, false, 2, view.PITCHES[1])
		var v: float = lerpf(at.v0, at.v1, 0.3)
		var bare: Node3D = view.build_piece("roof_auto", "cottage", key, {"dir": 2})
		_check(_hits(bare, Vector3(0.2, -1, 2 - v)) > 0 and _slab(node, Vector3(0.2, -1, 2 - v)) == 0, kind + ": nothing of the roof's own in the hole")
		_check(_slab(node, Vector3(1.5, -1, 2 - v)) > 0, kind + ": and roof beside it")
		node.free()
		bare.free()
	st.pieces[tile.call(5, 5)].erase("window")

	# by hand
	var script := GDScript.new()
	script.source_code = HAND
	script.reload()
	var hand: Node3D = script.new()
	root.add_child(hand)
	var roof: Node3D = charm.new()
	roof.build = hand
	hand.add_child(roof)
	hand.aimed_object = "piece|" + tile.call(4, 5)
	hand.aim_point = Vector3(18, top + 1, 23)
	_check(roof.hint().begins_with("LMB  Put it in"), "it says how: " + roof.hint())
	roof._put(tile.call(4, 5), roof._next)
	_check(st.pieces[tile.call(4, 5)].get("window", "") == "dormer", "it's in")
	_check("already" in charm.plan(tile.call(4, 5), "dormer", hand.aim_point)[1], "and a second one isn't")
	hand.edits.undo()
	_check(not st.pieces[tile.call(4, 5)].has("window"), "Z takes it out")
	hand.edits.redo()
	var stacks := func() -> Array: return st.pieces.keys().filter(func(k: String) -> bool: return st.pieces[k].type == "chimney").map(func(k: String) -> int: return k.get_slice("|", 2).to_int())
	var before: Array = stacks.call()
	_check(not before.is_empty(), "the house has a chimney")
	roof.steeper(tile.call(4, 5))
	_check(r.size.x * r.size.y == st.pieces.values().filter(func(p: Dictionary) -> bool: return p.type == "roof_auto" and p.get("pitch", 1) == 2).size(), "the whole roof is steep")
	_check(stacks.call().max() > before.max() and stacks.call().max() + 1 > top + 4.2 + 0.5, "and the chimney is over it")
	_check(st.pitch_by("roof_auto", Array([tile.call(7, 4)], TYPE_STRING, "", null)) == 2, "a new piece beside it is as steep")
	hand.edits.undo()
	_check(stacks.call().max() == before.max() and st.pieces[tile.call(4, 5)].get("pitch", 1) == 1, "one step back")
	roof.steeper(tile.call(4, 5))
	roof.steeper(tile.call(4, 5))
	_check(st.pieces[tile.call(6, 4)].pitch == 0 and stacks.call().max() < before.max(), "low, and the chimney shorter")

	# with the house
	st.from_save(JSON.parse_string(JSON.stringify(st.to_save())))
	_check(st.pieces[tile.call(4, 5)].get("window", "") == "dormer" and st.pieces[tile.call(4, 5)].get("pitch", 1) == 0, "saved and read again")
	var house: RefCounted = shape.of(tile.call(4, 5))
	var longer: RefCounted = house.pulled(1, 1)
	_check(longer.trouble == "" and longer.pieces[tile.call(7, 4)].get("pitch", 1) == 0, "pulled longer, the new roof has the same slope")
	var round: RefCounted = house.moved(Vector2i(20, 20), 1)
	var with: Array = round.pieces.values().filter(func(p: Dictionary) -> bool: return p.has("window"))
	_check(with.size() == 1 and with[0].dir in [1, 3], "turned, the window turns with it")
	var two: RefCounted = house.raised(1)
	_check(two.trouble != "" or two.pieces.values().any(func(p: Dictionary) -> bool: return p.has("window")), "raised, it's still there")

	hand.free()
	print("PASS" if _failures.is_empty() else "FAIL:\n  " + "\n  ".join(_failures))
	quit(0 if _failures.is_empty() else 1)


func _hits(node: Node3D, from: Vector3) -> int:
	return _count(node.find_children("*", "CollisionShape3D", true, false), from, 9.0)


## Only the roof's own boards, the first shape in it.
func _slab(node: Node3D, from: Vector3) -> int:
	return _count([node.find_children("*", "CollisionShape3D", true, false)[0]], from, 9.0)


func _count(shapes: Array, from: Vector3, up: float) -> int:
	var n := 0
	for cs: CollisionShape3D in shapes:
		if cs.shape is ConcavePolygonShape3D:
			var f: PackedVector3Array = cs.shape.get_faces()
			for i in range(0, f.size(), 3):
				if Geometry3D.segment_intersects_triangle(from, from + Vector3(0, up, 0), f[i], f[i + 1], f[i + 2]) != null:
					n += 1
	return n
