class_name RoomSets
## Furniture for a whole room at once: the ready-made ones, and those she has kept of her own. Each is laid
## out on the squares of a house as seen from above, with a wall behind it (small z) and one on its left (small x).

const T := 4.0
## name, squares across and deep, and what stands in it: [type (or this/that, for where that one can't be),
## x, z, yaw in degrees, height, which one it stands on, size]. "curtain" is whichever goes with the window.
const READY := {
	"kitchen": {"name": "Kitchen", "size": [1, 1], "things": [
		["counter_corner", 0.805, 0.805, 0], ["counter_sink", 2.0, 0.425, 0], ["counter_drawers", 3.0, 0.425, 0], ["counter_drawers", 0.425, 2.0, 90], ["wood_stove/counter_drawers", 0.46, 2.95, 90],
		["wall_cupboard_glass", 3.4, 0.105, 0, 1.85, -1, 0.9], ["pan_rack", 0.105, 1.8, 90, 1.75], ["curtain", 2.0, 0.105, 0], ["rug_half", 2.0, 1.15, 0],
		["table", 2.75, 2.75, 0], ["chair", 2.4, 3.45, 180], ["chair", 3.1, 2.05, 0], ["bread", 2.9, 2.7, 15, 0.78, 9], ["plant", 0.35, 0.35, 0, 0.9, 0]]},
	"bedroom": {"name": "Bedroom", "size": [1, 1], "things": [
		["rug_square", 2.0, 2.3, 0], ["bed", 2.0, 1.16, 0], ["nightstand", 1.15, 0.33, 0], ["nightstand", 2.85, 0.33, 0], ["candle", 1.15, 0.33, 0, 0.59, 2], ["books", 2.85, 0.33, 12, 0.59, 3],
		["blanket_chest", 2.0, 2.6, 0], ["wardrobe/bookcase_low", 0.44, 2.75, 90], ["vanity", 3.25, 2.9, -90], ["curtain", 2.0, 0.105, 0], ["wall_lamp", 0.7, 0.105, 0, 1.6], ["wall_lamp", 3.3, 0.105, 0, 1.6],
		["painting", 0.105, 1.3, 90, 1.7]]},
	"sitting": {"name": "Sitting Room", "size": [2, 1], "things": [
		["rug_square", 2.1, 1.95, 0], ["sofa_corner", 0.505, 0.505, 0], ["sofa_middle", 1.5, 0.505, 0], ["sofa_right", 2.5, 0.505, 0], ["sofa_left", 0.505, 1.5, 90], ["coffee_table", 2.1, 1.75, 0], ["books", 1.8, 1.75, 20, 0.45, 5],
		["candle", 2.4, 1.7, 0, 0.45, 5], ["floor_lamp", 3.27, 0.35, 0], ["fireplace", 4.33, 0.42, 0], ["painting", 4.33, 0.105, 0, 1.75], ["bookcase_low", 5.65, 0.285, 0], ["bookcase_low", 6.65, 0.285, 0],
		["plant", 6.9, 0.285, 0, 0.9, 12], ["armchair", 4.6, 2.2, -115], ["rug", 4.7, 2.2, 0], ["curtain", 2.0, 0.105, 0], ["curtain", 6.0, 0.105, 0], ["clock", 0.105, 2.0, 90, 1.8]]},
	"reading": {"name": "Reading Room", "size": [1, 1], "things": [
		["shelf_corner", 0.355, 0.355, 0], ["bookcase_low", 1.11, 0.285, 0], ["bookcase_low", 2.11, 0.285, 0], ["bookcase_low", 3.11, 0.285, 0], ["bookshelf/bookcase_low", 0.305, 1.2, 90], ["bookshelf/bookcase_low", 0.305, 2.2, 90],
		["rug", 2.3, 2.3, 0], ["armchair", 2.2, 2.3, 30], ["floor_lamp", 1.3, 2.0, 0], ["stool", 3.0, 2.6, 0], ["books", 3.0, 2.6, 25, 0.5, 9], ["globe/plant", 3.4, 3.4, 0], ["curtain", 2.0, 0.105, 0], ["vase", 1.0, 0.285, 0, 0.9, 1], ["painting", 3.45, 0.105, 0, 1.75]]},
	"bathroom": {"name": "Bathroom", "size": [1, 1], "things": [
		["bubble_bath", 2.0, 0.66, 0], ["rug_half", 2.0, 1.65, 0], ["nightstand", 3.25, 0.33, 0], ["candle", 3.25, 0.33, 0, 0.59, 2], ["shelf_corner", 0.355, 0.355, 0], ["blanket_chest", 0.37, 2.0, 90], ["mirror", 0.105, 2.0, 90, 1.5],
		["wall_lamp", 0.105, 1.3, 90, 1.6], ["wall_lamp", 0.105, 2.7, 90, 1.6], ["folding_screen/plant", 3.0, 2.9, -35], ["curtain", 2.0, 0.105, 0]]},
	"study": {"name": "Witch's Study", "size": [1, 1], "things": [
		["rug", 2.3, 2.5, 0], ["shelf_corner", 0.355, 0.355, 0], ["writing_desk/table", 2.0, 0.56, 0], ["stool", 2.0, 1.3, 0], ["books", 1.6, 0.5, 15, 0.79, 2], ["candle", 2.45, 0.45, 0, 0.79, 2], ["potion_shelf/bookcase_low", 0.28, 2.55, 90],
		["cauldron_deco", 2.3, 2.5, 0], ["bookshelf/bookcase_low", 0.305, 1.5, 90], ["crystal", 0.35, 3.3, 0], ["moon_ornament", 3.4, 0.105, 0, 1.75], ["plant", 3.5, 0.4, 0], ["curtain", 2.0, 0.105, 0]]},
}
const FLOORS := ["foundation_thin", "foundation", "foundation_thick", "floor"]
const MOST := 3         # squares each way that she can keep

static var mine := []   # {name, size, things}: kept in the save


static func all() -> Array:
	return READY.values() + mine


static func to_save() -> Array:
	return mine.duplicate(true)


static func from_save(data: Array) -> void:
	mine = []
	for one: Dictionary in data:
		one.things = one.things.filter(func(t: Array) -> bool: return Decor.ITEMS.has(t[0]))
		mine.append(one)


## The squares from a to b on a floor, as a room to put down again. Things hanging on the walls round it come too.
static func taken(a: Vector2i, b: Vector2i, level: int, floor_y: float) -> Dictionary:
	var lo := Vector2i(mini(a.x, b.x), mini(a.y, b.y))
	var size := Vector2i(absi(a.x - b.x), absi(a.y - b.y)) + Vector2i.ONE
	var area := Rect2(Vector2(lo) * T, Vector2(size) * T)
	var ids := []
	for id: int in Decor.items:
		var it: Dictionary = Decor.items[id]
		if area.has_point(Vector2(it.pos.x, it.pos.z)) and it.pos.y > level * 3.0 - 0.1 and it.pos.y < level * 3.0 + 3.1 and not Decor.ITEMS[it.type].has("grows"):
			ids.append(id)
	ids.sort_custom(func(p: int, q: int) -> bool: return Decor.items[p].parent < 0 and Decor.items[q].parent >= 0 if (Decor.items[p].parent < 0) != (Decor.items[q].parent < 0) else p < q)
	var things := []
	for id: int in ids:
		var it: Dictionary = Decor.items[id]
		things.append([it.type, snappedf(it.pos.x - area.position.x, 0.001), snappedf(it.pos.z - area.position.y, 0.001), snappedf(rad_to_deg(it.yaw), 0.01), snappedf(it.pos.y - floor_y, 0.001), ids.find(it.parent), it.get("size", 1.0), it.paint])
	return {"size": [size.x, size.y], "things": things, "own": true}


static func _edge(p: Vector3, level: int) -> String:
	var q := Vector2(p.x, p.z) / T
	if absf(q.x - roundf(q.x)) < absf(q.y - roundf(q.y)):
		return "edge|%d|%d|%d|1" % [roundi(q.x), level, floori(q.y)]
	return "edge|%d|%d|%d|0" % [floori(q.x), level, roundi(q.y)]


static func _wall(p: Vector3, level: int) -> Dictionary:
	return Structures.pieces.get(_edge(p, level), {})


static func _across(wall: String) -> float:
	return 1.35 if wall == "wall_window_wide" else 0.75


static func _ground(type: String, pos: Vector3, yaw: float, size: float) -> Dictionary:
	var full: Vector3 = Decor.ITEMS[type].size * Decor.stretch(type, size)
	var turned := Basis(Vector3.UP, yaw)
	var mount: String = Decor.ITEMS[type].mount
	var middle := pos + (turned.z * full.z / 2.0 if mount == "wall" else Vector3.ZERO)
	var half := Vector2(full.x, full.z) / 2.0 - Vector2.ONE * 0.03
	var ring := PackedVector2Array()
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p := middle + turned * Vector3(c.x * half.x, 0, c.y * half.y)
		ring.append(Vector2(p.x, p.z))
	var low: float = pos.y - {"floor": 0.0, "wall": full.y / 2.0, "ceiling": full.y}[mount]
	return {"ring": ring, "low": low + 0.03, "high": low + full.y - 0.03, "middle": Vector2(middle.x, middle.z), "reach": half.length()}


static func _meets(a: Dictionary, b: Dictionary) -> bool:
	return a.low < b.high and b.low < a.high and a.middle.distance_to(b.middle) < a.reach + b.reach and not Geometry2D.intersect_polygons(a.ring, b.ring).is_empty()


static func _square(r: Rect2, low: float, high: float) -> Dictionary:
	return {"ring": PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), "low": low, "high": high, "middle": r.get_center(), "reach": r.size.length() / 2.0}


## What is in the way already on these squares: furniture, machines, stairs, and where doors open.
static func _taken_up(tiles: Array, level: int, floor_y: float) -> Array:
	var out := []
	for tile: Vector2i in tiles:
		if Structures.pieces.has("fill|%d|%d|%d" % [tile.x, level, tile.y]):
			out.append(_square(Rect2(Vector2(tile) * T, Vector2.ONE * T), floor_y, floor_y + 3.0))
		var middle := Vector3((tile.x + 0.5) * T, 0, (tile.y + 0.5) * T)
		for way: Vector3 in [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT]:
			var type: String = _wall(middle + way * T / 2.0, level).get("type", "")
			if type.begins_with("wall_door") or type == "opening":
				var at := middle + way * (T / 2.0 - 0.7)
				var half := Vector2(0.7, 0.7) + Vector2(absf(way.z), absf(way.x)) * (0.6 if type in ["wall_door_double", "opening"] else 0.1)
				out.append(_square(Rect2(Vector2(at.x, at.z) - half, half * 2.0), floor_y, floor_y + 2.3))
	var area := Rect2(Vector2(tiles[0]) * T, Vector2.ONE * T)
	for tile: Vector2i in tiles:
		area = area.merge(Rect2(Vector2(tile) * T, Vector2.ONE * T))
	for it: Dictionary in Decor.items.values():
		if not Decor.ITEMS[it.type].has("floorlike") and area.grow(1.5).has_point(Vector2(it.pos.x, it.pos.z)) and absf(it.pos.y - floor_y - 1.0) < 3.0:
			out.append(_ground(it.type, it.pos, it.yaw, it.get("size", 1.0)))
	for cell: Vector2i in Factory.machines:
		var p := Factory.cell_to_world(cell)
		if area.grow(0.1).has_point(Vector2(p.x, p.z)) and absf(Factory.height_of(cell) - floor_y) < 1.5:
			out.append(_square(Rect2(Vector2(p.x, p.z) - Vector2.ONE, Vector2.ONE * 2.0), floor_y, floor_y + 2.5))
	return out


## The room with its square `on` put over the square `tile`, turned `turn` quarters: what of it can stand there, as
## [which, type, where, yaw, size, paint], and how well it goes with the walls. Without a floor it's empty.
static func laid(room: Dictionary, tile: Vector2i, level: int, floor_y: float, turn: int, on: Vector2i, seen: Vector3) -> Dictionary:
	var turned := Basis(Vector3.UP, -turn * PI / 2.0)
	var from := Vector3((on.x + 0.5) * T, 0, (on.y + 0.5) * T)
	var to := Vector3((tile.x + 0.5) * T, floor_y, (tile.y + 0.5) * T)
	var size := Vector2i(room.size[0], room.size[1])
	var tiles := []
	for x in size.x:
		for z in size.y:
			var at := to + turned * (Vector3((x + 0.5) * T, 0, (z + 0.5) * T) - from)
			var one := Vector2i(floori(at.x / T), floori(at.z / T))
			if not Structures.pieces.get("tile|%d|%d|%d" % [one.x, level, one.y], {}).get("type", "") in FLOORS:
				return {}
			tiles.append(one)
			for next: Vector3 in [Vector3(1, 0, 0) if x + 1 < size.x else Vector3.ZERO, Vector3(0, 0, 1) if z + 1 < size.y else Vector3.ZERO]:
				if next != Vector3.ZERO and not _wall(at + turned * next * T / 2.0, level).is_empty():
					return {}
	var full := _taken_up(tiles, level, floor_y)
	var slants := []
	for one: Vector2i in tiles:
		for a in 2:
			if Structures.pieces.has("diag|%d|%d|%d|%d" % [one.x, level, one.y, a]):
				slants.append([Vector2(one.x + 0.5, one.y + 0.5) * T, Vector2(-1, 1) if a == 0 else Vector2(1, 1)])
	var out := []
	var score := 0.0
	var curtains := []
	for i: int in room.things.size():
		var t: Array = room.things[i]
		var type: String = t[0]
		if type == "curtain":
			curtains.append(i)
			continue
		var on_what: int = int(t[5]) if t.size() > 5 else -1
		var pos := to + turned * (Vector3(t[1], 0, t[2]) - from) + Vector3(0, t[4] if t.size() > 4 else 0.0, 0)
		var yaw := fposmod(deg_to_rad(t[3]) - turn * PI / 2.0, TAU)
		var scaled: float = t[6] if t.size() > 6 else 1.0
		for other: String in type.split("/"):
			if not Shops.has("decor:" + other):
				continue
			var goes := INF if on_what >= 0 and not out.any(func(o: Array) -> bool: return o[0] == on_what) else 0.0 if on_what >= 0 else _stands(other, pos, yaw, scaled, level, room.has("own"), slants, seen, full)
			if goes < INF:
				score += goes
				out.append([i, other, pos, yaw, scaled, t[7] if t.size() > 7 else "", on_what])
				break
	for i: int in curtains:           # down to the floor where nothing stands below the window
		var t: Array = room.things[i]
		var yaw := fposmod(deg_to_rad(t[3]) - turn * PI / 2.0, TAU)
		var pos := to + turned * (Vector3(t[1], 0, t[2]) - from)
		var wall := _wall(pos - Basis(Vector3.UP, yaw).z * 0.1, level)
		if not wall.get("type", "").begins_with("wall_window"):
			continue
		score += 2.0
		var wide: bool = wall.type == "wall_window_wide"
		for type: String in ["curtain_wide" if wide else "curtain_long", "curtain_short_wide" if wide else "curtain_short"]:
			var at: Vector3 = Vector3(pos.x, level * 3.0 + Decor.ITEMS[type].window, pos.z)
			var ground := _ground(type, at, yaw, 1.0)
			if not full.any(_meets.bind(ground)) and not out.any(func(o: Array) -> bool: return not Decor.ITEMS[o[1]].has("floorlike") and _meets(_ground(o[1], o[2], o[3], o[4]), ground)):
				out.append([i, type, at, yaw, 1.0, "", -1])
				break
	return {"things": out, "score": score + out.size() * 0.5, "left": room.things.size() - out.size()}


## How well it goes with the wall behind it: more with one, less without, INF where it can't be.
static func _stands(type: String, pos: Vector3, yaw: float, scaled: float, level: int, own: bool, slants: Array, seen: Vector3, full: Array) -> float:
	var def: Dictionary = Decor.ITEMS[type]
	var way := Basis(Vector3.UP, yaw).z
	var along := Vector3(way.z, 0, -way.x)
	var deep: float = 0.0 if def.mount == "wall" else def.get("back", def.size.z / 2.0) * scaled
	var behind := pos - way * (deep + 0.1)
	var line: bool = maxf(absf(way.x), absf(way.z)) > 0.99 and absf(behind.dot(way) / T - roundf(behind.dot(way) / T)) * T < 0.2
	var wall: String = _wall(behind, level).get("type", "") if line else ""
	var window: bool = wall.begins_with("wall_window") and absf(fposmod(pos.dot(along), T) - T / 2.0) < _across(wall) + def.size.x * scaled / 2.0 - 0.05
	var score := 0.0
	match def.mount:
		"wall":
			if not wall.begins_with("wall") or wall.begins_with("wall_door") or (window and not own) or (def.has("window") and not wall.begins_with("wall_window")):
				return INF
			score = 1.0
		"ceiling":
			if not Structures.pieces.get("tile|%d|%d|%d" % [floori(pos.x / T), level + 1, floori(pos.z / T)], {}).get("type", "") in ["floor", "roof_flat"]:
				return INF
		"floor":
			if line and not own and def.size.y * scaled > 1.05 and (window or not wall.begins_with("wall")):      # a wardrobe wants a wall, and a window wants none
				return INF
			score = 0.0 if not line else 1.0 if wall.begins_with("wall") else -0.4
	if slants.any(func(s: Array) -> bool: return signf((Vector2(seen.x, seen.z) - s[0]).dot(s[1])) * (Vector2(pos.x, pos.z) - s[0]).dot(s[1]) < def.size.x * 0.5):
		return INF
	return INF if not def.has("floorlike") and full.any(_meets.bind(_ground(type, pos, yaw, scaled))) else score


## Where it goes best on this square, for a turn or for any.
static func best(room: Dictionary, tile: Vector2i, level: int, floor_y: float, turn: int, seen: Vector3) -> Dictionary:
	var top := {}
	for k: int in (range(4) if turn < 0 else [turn]):
		for x: int in int(room.size[0]):
			for z: int in int(room.size[1]):
				var one := laid(room, tile, level, floor_y, k, Vector2i(x, z), seen)
				if not one.is_empty() and (top.is_empty() or one.score > top.score + 0.01):
					top = one
					top.turn = k
	return top
