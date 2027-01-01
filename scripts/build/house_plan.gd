class_name HousePlan
extends RefCounted
## A whole house from a rectangle drawn on the ground: its foot, walls, a door on the side where the way
## comes by, windows in good order, a roof and a chimney. Pure data: it only says which pieces go where,
## and each of them can be changed or taken out by hand afterwards.

const T := Structures.TILE
const S := Structures.STOREY
const LARGEST := 6
## N, E, S, W, as everywhere
const SIDES := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


## The tiles from one corner to the other, no more than LARGEST along, and never less than two by two.
static func rect(a: Vector2i, b: Vector2i) -> Rect2i:
	var d := (b - a).clampi(-LARGEST + 1, LARGEST - 1)
	for axis in 2:
		if d[axis] == 0:
			d[axis] = 1
	return Rect2i(Vector2i(mini(a.x, a.x + d.x), mini(a.y, a.y + d.y)), d.abs() + Vector2i.ONE)


## The storey its floor lies on: at or just above the highest ground under it.
static func level(r: Rect2i) -> int:
	var high := -INF
	for x in r.size.x * 2 + 1:
		for z in r.size.y * 2 + 1:
			high = maxf(high, SkyIslands.ground((r.position.x + x * 0.5) * T, (r.position.y + z * 0.5) * T))
	return maxi(ceili((high - 0.5) / S), 0)


static func middle(r: Rect2i) -> Vector2:
	return (Vector2(r.position) + Vector2(r.size) * 0.5) * T


## The side to have the door on: the one toward `to`.
static func side_to(r: Rect2i, to: Vector2) -> int:
	var d := (to - middle(r)) / Vector2(r.size)
	if absf(d.x) > absf(d.y):
		return 1 if d.x > 0.0 else 3
	return 2 if d.y > 0.0 else 0


## The walls of one side, from its left as one looks at it from outside: [[key, which way it faces (dir)]].
static func edges(r: Rect2i, l: int, side: int) -> Array:
	var out := []
	var along := side % 2 == 0
	for i in r.size.x if along else r.size.y:
		var x := r.position.x + (i if along else (r.size.x if side == 1 else 0))
		var z := r.position.y + ((r.size.y if side == 2 else 0) if along else i)
		out.append(["edge|%d|%d|%d|%d" % [x, l, z, 0 if along else 1], 0 if side in [1, 2] else 2])
	if side in [0, 1]:
		out.reverse()
	return out


## Where the door is: the middle one of its side, or the one nearest to `to` on a long side.
static func door_at(r: Rect2i, side: int, to: Vector2) -> int:
	var n: int = r.size.x if side % 2 == 0 else r.size.y
	if n < 3:
		return 0
	var axis := 0 if side % 2 == 0 else 1
	var i := clampi(floori(to[axis] / T) - r.position[axis], 1, n - 2)
	return n - 1 - i if side in [0, 1] else i


static func _windows(n: int, i: int, front: bool) -> String:
	if n >= 4 and (i == 0 or i == n - 1):
		return "wall_window"
	if n == 3 and i != 1:
		return "wall_window"
	if n == 2:
		return "wall_window_box" if front else "wall_window"
	return "wall_window_wide" if not front else "wall_window_box"


## Every piece of it: key -> what Structures keeps.
static func pieces(r: Rect2i, l: int, side: int, to: Vector2, material := "cottage") -> Dictionary:
	var out := {}
	var add := func(key: String, type: String, dir := 0) -> void:
		out[key] = {"type": type, "material": material, "dir": dir, "open": false}
	for x in r.size.x:
		for z in r.size.y:
			add.call("tile|%d|%d|%d" % [r.position.x + x, l, r.position.y + z], "foundation")
	for s in 4:
		var all := edges(r, l, s)
		var door := door_at(r, side, to) if s == side else -1
		for i in all.size():
			add.call(all[i][0], "wall_door" if i == door else _windows(all.size(), i, s == side), all[i][1])
	for x in r.size.x:
		for z in r.size.y:
			add.call("tile|%d|%d|%d" % [r.position.x + x, l + 1, r.position.y + z], "roof_auto")
	for key: String in chimney(r, l, side):
		add.call(key, "chimney")
	var shared := meets(r, l)
	if not shared.has(edges(r, l, side)[door_at(r, side, to)][0]):
		for key: Array in steps(r, l, side, to):
			add.call(key[0], "stairs", key[1])
	for key: String in shared:
		add.call(key, "opening")
	return out


## The walls that it would share with a house beside it: they open, and the two are one.
static func meets(r: Rect2i, l: int) -> Dictionary:
	var out := {}
	for s in 4:
		var all := edges(r, l, s)
		for e: Array in all:
			var there: Dictionary = Structures.pieces.get(e[0], {})
			if there.is_empty():
				continue
			var k: PackedStringArray = e[0].split("|")
			var t: Vector2i = Vector2i(k[1].to_int(), k[3].to_int()) + (SIDES[s] if s in [0, 3] else Vector2i.ZERO)
			var at := HouseShape.storeys(t)
			if not at.is_empty() and at[0] == l:
				out[e[0]] = there
	return out


## Two or three blocks of it, just off the ridge, away from the door.
static func chimney(r: Rect2i, l: int, side: int, pitch := StructureView.ROOF_PITCH) -> Array:
	var along := r.size.x >= r.size.y
	var half := (r.size.y if along else r.size.x) * T / 2
	var m := middle(r)
	var far := (r.size.x if along else r.size.y) * T / 2 - 2.0
	var end := -1.0 if side in [0, 1] else 1.0
	var at := m + (Vector2(end * far, -1.0) if along else Vector2(-1.0, end * far))
	var ys := stack(l + 1, pitch * half)
	var out := []
	for y in range(ys.x, ys.y):
		out.append("block|%d|%d|%d" % [floori(at.x), y, floori(at.y)])
	return out


## From which block to which a chimney goes, through a roof on storey `l` with its ridge `up` metres higher.
static func stack(l: int, up: float) -> Vector2i:
	return Vector2i(floori(l * S + up - 0.8), ceili(l * S + up + 0.9))


## Stairs down to the ground, when the door is above it: [[key, dir]]. What is too much of them is in the earth.
static func steps(r: Rect2i, l: int, side: int, to: Vector2) -> Array:
	return steps_from(threshold(r, l, side, to), l, side)


## The same from the middle of any doorway.
static func steps_from(at: Vector3, l: int, side: int) -> Array:
	var out := []
	for k in l:
		var p := at + Vector3(SIDES[side].x, 0, SIDES[side].y) * (k * T + 0.8)
		if SkyIslands.ground(p.x, p.z) > (l - k) * S - 0.4:
			break
		out.append(["fill|%d|%d|%d" % [floori(p.x / T), l - k - 1, floori(p.z / T)], (side + 2) % 4])
	return out


## The middle of the doorway.
static func threshold(r: Rect2i, l: int, side: int, to: Vector2) -> Vector3:
	var key: String = edges(r, l, side)[door_at(r, side, to)][0]
	return Structures.piece_transform(key, 0).origin


## Why it can't stand there, or "".
static func trouble(r: Rect2i, all: Dictionary) -> String:
	for key: String in all:
		if Structures.pieces.has(key) and all[key].type != "opening":
			return "Something you built is in the way"
	return ground_trouble(r)


static func ground_trouble(r: Rect2i) -> String:
	for key: Vector2i in Factory.machines:
		if Factory.squares_of(key).any(func(s: Vector2i) -> bool: return Rect2(r.position, r.size).has_point(Vector2(Factory.cell_to_world(s).x, Factory.cell_to_world(s).z) / T)):
			return "A machine is in the way"
	for f: Dictionary in Fields.all.values():
		if Rect2(r.position * T, r.size * T).intersects(Rect2(Vector2(Fields.rect(f).position) * Factory.CELL, Vector2(Fields.rect(f).size) * Factory.CELL)):
			return "One of your fields is in the way"
	for cell: Vector2i in Factory.source_nodes:
		var p := Factory.cell_to_world(cell)
		if Rect2(r.position, r.size).has_point(Vector2(p.x, p.z) / T):
			return "%s grows here. Leave it room" % Factory.ITEMS[Factory.source_nodes[cell]].name
	return ""
