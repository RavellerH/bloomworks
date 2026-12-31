class_name Fields
extends RefCounted
## Fields she lays out herself: a rectangle of squares with one thing growing in it, or somebody living there (see PenView). Along one side it has places
## where it gives what it has. Each is a source like any wild patch, so a gatherer can stand on it; without one, a
## basket fills there and waits. Pure data: how it looks is in FieldView.

## What it gives -> metres between plants, between rows, how large a plant is, and whether it wants its soil heaped up; or who lives there
const CROPS := {
	"wheat": {"gap": 0.55, "row": 0.62, "size": 1.25},
	"cabbage": {"gap": 0.72, "row": 1.0, "size": 1.0, "soil": true},
	"moonroot": {"gap": 0.62, "row": 1.0, "size": 1.0, "soil": true},
	"pumpkin": {"gap": 1.25, "row": 1.0, "size": 1.0, "soil": true},
	"egg": {"pen": "hen", "name": "Hens", "least": 3},
	"milk": {"pen": "cow", "name": "Cows", "least": 5},
	"goat_milk": {"pen": "goat", "name": "Goats", "least": 4},
	"wool": {"pen": "sheep", "name": "Cloud Sheep", "least": 4},
}
const SIDES := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]     # N, E, S, W, as everywhere
const LEAST := 2
const MOST := 8                # squares along a side
const SQUARES := 12            # as many for each place that gives
const FULL := 12               # what a basket holds
const EVERY := 15.0            # minutes of the town's clock for each thing in it
const STEEP := 1.2             # how much higher the next square may be

static var all := {}           # id -> {"x", "z", "w", "d" (squares), "side", "crop", "picked": [when each basket was emptied], "paid": {}}
static var view: Node          # FieldView
static var _next := 1


static func new_id() -> int:
	_next += 1
	return _next - 1


static func rect(f: Dictionary) -> Rect2i:
	return Rect2i(int(f.x), int(f.z), int(f.w), int(f.d))


## From one corner to the other, neither too small nor too large.
static func between(a: Vector2i, b: Vector2i, least := LEAST) -> Rect2i:
	var d := (b - a).clampi(-MOST + 1, MOST - 1)
	for axis in 2:
		if absi(d[axis]) < least - 1:
			d[axis] = (least - 1) * (-1 if d[axis] < 0 else 1)
	return Rect2i(Vector2i(mini(a.x, a.x + d.x), mini(a.y, a.y + d.y)), d.abs() + Vector2i.ONE)


static func least(crop: String) -> int:
	return CROPS[crop].get("least", LEAST)


## What it's called: what grows there, or who lives there.
static func title(crop: String) -> String:
	return CROPS[crop].get("name", Factory.ITEMS[crop].name)


## The squares just outside that give what it has.
static func points(r: Rect2i, side: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var long := r.size.x if side % 2 == 0 else r.size.y
	var n := clampi(roundi(float(r.get_area()) / SQUARES), 1, mini(4, long))
	for i in n:
		var k := int((i + 0.5) * long / n)
		match side:
			0: out.append(Vector2i(r.position.x + k, r.position.y - 1))
			1: out.append(Vector2i(r.end.x, r.position.y + k))
			2: out.append(Vector2i(r.position.x + k, r.end.y))
			_: out.append(Vector2i(r.position.x - 1, r.position.y + k))
	return out


static func points_of(f: Dictionary) -> Array[Vector2i]:
	return points(rect(f), int(f.side))


## The side nearest to where she stands.
static func side_to(r: Rect2i, to: Vector2) -> int:
	var d := (to - (Vector2(r.position) + Vector2(r.size) * 0.5) * Factory.CELL) / Vector2(r.size)
	if absf(d.x) > absf(d.y):
		return 1 if d.x > 0.0 else 3
	return 2 if d.y > 0.0 else 0


## The field a square is in, or -1.
static func at(cell: Vector2i) -> int:
	for id: int in all:
		if rect(all[id]).has_point(Factory.flat(cell)):
			return id
	return -1


## The place that gives, for its square or for the one its basket stands in: [field, which], or [].
static func spot(cell: Vector2i) -> Array:
	for id: int in all:
		var those := points_of(all[id])
		for k in those.size():
			if Factory.flat(cell) in [those[k], those[k] - SIDES[int(all[id].side)]]:
				return [id, k]
	return []


## How much lies in a basket.
static func ripe(f: Dictionary, k: int) -> int:
	return clampi(int((Town.minutes - float(f.picked[k])) / EVERY), 0, FULL)


## Empties a basket into her bag. Returns how much there was.
static func pick(id: int, k: int) -> int:
	var f: Dictionary = all[id]
	var n := 0 if Factory.machines.has(points_of(f)[k]) else ripe(f, k)
	if n > 0:
		f.picked[k] = Town.minutes
		Factory.add_items(f.crop, n)
	return n


## What the fence and the seed come to.
static func cost(r: Rect2i) -> Dictionary:
	return {} if Factory.creative else {"wood": r.size.x + r.size.y, "moonpetal": ceili(r.get_area() / 4.0)}


static func made(r: Rect2i, side: int, crop: String) -> Dictionary:
	var picked := []
	for k in points(r, side).size():
		picked.append(Town.minutes - EVERY * FULL / 2.0)       # there's something in it to begin with
	return {"x": r.position.x, "z": r.position.y, "w": r.size.x, "d": r.size.y, "side": side, "crop": crop, "picked": picked, "paid": cost(r)}


## Why there can't be one there, or "".
static func trouble(r: Rect2i, side: int) -> String:
	var squares := points(r, side)
	for x in r.size.x:
		for z in r.size.y:
			squares.append(r.position + Vector2i(x, z))
	for cell in squares:
		var w := Factory.cell_to_world(cell)
		if Vector2(w.x, w.z).distance_to(Vector2(LetterBox.AT.x, LetterBox.AT.z)) < 1.9:
			return "The letterbox is in the way"
		if at(cell) >= 0 or not spot(cell).is_empty():
			return "There's a field here already"
		if Factory.taken_at(cell):
			return "A machine is in the way"
		if Factory.source_at(cell) != "":
			return "%s grows here. Leave it room" % Factory.ITEMS[Factory.source_at(cell)].name
		for lane: Array in Island.LANES:
			if Vector2(w.x, w.z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(w.x, w.z), lane[0], lane[1])) < lane[2] + 1.2:
				return "People walk here. Leave the path open"
		if WorldTerrain.ground(w) == Biomes.Tex.PATH or (absf(w.x) < 3.4 and w.z < 3.2 and w.z > -78.0):      # the road from the gate to her garden
			return "People walk here. Leave the path open"
		var no := Shaping.why_not(Vector2(w.x, w.z))
		if no != "" and no != "This is good level ground already":
			return no
		for off: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			if cell + off in squares:
				var next := Factory.cell_to_world(cell + off)
				if absf(Island.height(next.x, next.z) - Island.height(w.x, w.z)) > STEEP:
					return "It's too steep here for a field"
	var ground := Rect2(Vector2(r.position) * Factory.CELL, Vector2(r.size) * Factory.CELL).grow(0.3)
	for key: String in Structures.pieces:
		var p := Structures.piece_transform(key, 0).origin
		if ground.has_point(Vector2(p.x, p.z)):
			return "Something you built is in the way"
	for thing: Dictionary in Decor.items.values():
		if ground.has_point(Vector2(thing.pos.x, thing.pos.z)):
			return "Something you put down is in the way"
	for line: Dictionary in Drawn.lines.values():
		for p in Drawn.points(line):
			if ground.has_point(p):
				return "Something you drew is in the way"
	return ""


## Lays one out, changes it or takes it away ({}). What stood on a place that gives goes back into her bag.
static func put(id: int, f: Dictionary) -> void:
	var was: Dictionary = all.get(id, {})
	var stay: Array[Vector2i] = []
	if not f.is_empty():
		stay = points_of(f)
	if not was.is_empty():
		for cell in points_of(was):
			if not cell in stay and Factory.machines.has(cell):
				Factory.dismantle(cell)
			Factory.source_nodes.erase(cell)
		_sow(rect(was), false)
	all.erase(id)
	if not f.is_empty():
		all[id] = f.duplicate(true)
		_next = maxi(_next, id + 1)
		for cell in stay:
			Factory.source_nodes[cell] = f.crop
		_sow(rect(f), true)
	if is_instance_valid(view):
		view.changed(id, was)


static func _sow(r: Rect2i, on: bool) -> void:
	for x in r.size.x:
		for z in r.size.y:
			if on:
				Factory.sown[r.position + Vector2i(x, z)] = true
			else:
				Factory.sown.erase(r.position + Vector2i(x, z))


## The same, paid for or paid back. False when she hasn't got what it takes.
static func swap(id: int, f: Dictionary) -> bool:
	var due: Dictionary = f.get("paid", {})
	var back: Dictionary = all.get(id, {}).get("paid", {})
	if due != back:
		Factory.refund(back)
		if due.keys().any(func(item: String) -> bool: return int(Factory.totals.get(item, 0)) < int(due[item])):
			Factory.spend(back)
			return false
		Factory.spend(due)
	put(id, f)
	return true


static func to_save() -> Array:
	return all.values().map(func(f: Dictionary) -> Dictionary: return f.duplicate(true))


static func from_save(list: Array) -> void:
	for id: int in all.keys():
		var was: Dictionary = all[id]
		for cell in points_of(was):
			Factory.source_nodes.erase(cell)
		_sow(rect(was), false)
		all.erase(id)
		if is_instance_valid(view):
			view.changed(id, was)
	for f: Dictionary in list:
		if CROPS.has(f.get("crop", "")):
			put(new_id(), f)
