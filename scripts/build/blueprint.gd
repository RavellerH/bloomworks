class_name Blueprint
extends RefCounted
## A copied piece of what the witch has built: machines with their settings, house pieces and
## furniture, to be put down again somewhere else, turned if need be. Copies are cut on the 4 m
## house grid, so walls and machines keep fitting together.

const T := 4.0
const C := 2.0
const S := 3.0

var machines: Array = []     # [cell, state]
var pieces: Array = []       # [key, state]
var decor: Array = []        # [id, state]
var anchor := Vector2i.ZERO  # the tile that lands under the crosshair
var level := 0               # the storey the lowest of it stands on


static func tile_of(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / T), floori(p.z / T))


## Everything built over the tiles from a to b.
static func copied(a: Vector2i, b: Vector2i) -> Blueprint:
	var out := Blueprint.new()
	var lo := Vector2i(mini(a.x, b.x), mini(a.y, b.y))
	var hi := Vector2i(maxi(a.x, b.x), maxi(a.y, b.y))
	var area := Rect2(Vector2(lo) * T, Vector2(hi - lo + Vector2i.ONE) * T)
	out.anchor = (lo + hi) / 2 if lo.x + hi.x >= 0 and lo.y + hi.y >= 0 else Vector2i(floori((lo.x + hi.x) / 2.0), floori((lo.y + hi.y) / 2.0))
	var lowest := INF
	for cell: Vector2i in Factory.machines:
		var w := Factory.cell_to_world(cell)
		if not area.has_point(Vector2(w.x, w.z)):
			continue
		if (Factory.cells_of(cell) + Factory.squares_of(cell)).any(func(c: Vector2i): return not area.has_point(Vector2((c.x + 0.5) * C, (Factory.flat(c).y + 0.5) * C))):
			continue
		if Factory.MACHINES[Factory.machines[cell].type].has("fixed"):
			continue
		var state := Edits.state_of("machine", cell)
		state.erase("free")   # a copy is paid for like anything else
		out.machines.append([cell, state])
		lowest = minf(lowest, Factory.height_of(cell))
	for key: String in Structures.pieces:
		var at := Structures.piece_transform(key, 0).origin
		if area.grow(0.01).has_point(Vector2(at.x, at.z)):
			out.pieces.append([key, Structures.pieces[key].duplicate()])
			lowest = minf(lowest, at.y)
	for id: int in Decor.items:
		var it: Dictionary = Decor.items[id]
		if area.has_point(Vector2(it.pos.x, it.pos.z)):
			out.decor.append([id, it.duplicate()])
			lowest = minf(lowest, it.pos.y)
	out.level = roundi(lowest / S) if not is_inf(lowest) else 0
	return out


func size() -> int:
	return pieces.size() + decor.size() + machines.filter(func(m: Array): return m[1].type != "ribbon_arc_end").size()


func cost() -> Dictionary:
	var out := {}
	for m: Array in machines:
		var each: Dictionary = Factory.MACHINES[m[1].type].cost
		for item in each:
			out[item] = int(out.get(item, 0)) + int(each[item])
	return out


## A quarter turn clockwise, seen from above, `k` times.
static func _turned(v: Vector2, k: int) -> Vector2:
	for i in posmod(k, 4):
		v = Vector2(-v.y, v.x)
	return v


func _moved(p: Vector2, to: Vector2i, k: int) -> Vector2:
	return _turned(p - (Vector2(anchor) + Vector2(0.5, 0.5)) * T, k) + (Vector2(to) + Vector2(0.5, 0.5)) * T


func _cell(c: Vector2i, to: Vector2i, k: int) -> Vector2i:
	var square := Factory.flat(c)
	var p := _moved((Vector2(square) + Vector2(0.5, 0.5)) * C, to, k)
	return Vector2i(floori(p.x / C), floori(p.y / C) + c.y - square.y)


static func _swap_faces(state: Dictionary) -> void:
	for pair: Array in [["paint", "paint_b"], ["paint_low", "paint_b_low"]]:
		var was: String = state.get(pair[0], "")
		state[pair[0]] = state.get(pair[1], "")
		state[pair[1]] = was
	state.dir = posmod(int(state.dir) + 2, 4)


## Where each thing goes for a copy turned `k` times and set down with its anchor on tile `to`, `up`
## storeys higher: {"pieces": [key, state], "machines": [cell, state], "decor": [old id, state]}.
func laid(to: Vector2i, k: int, up: int) -> Dictionary:
	var out := {"pieces": [], "machines": [], "decor": []}
	for p: Array in pieces:
		var s: PackedStringArray = p[0].split("|")
		var state: Dictionary = p[1].duplicate()
		var x := s[1].to_int()
		var y := s[2].to_int()
		var z := s[3].to_int()
		match s[0]:
			"block":
				var q := _moved(Vector2(x + 0.5, z + 0.5), to, k)
				state.dir = posmod(int(state.dir) + k, 4)
				out.pieces.append(["block|%d|%d|%d" % [floori(q.x), y + up * 3, floori(q.y)], state])
			"edge":
				var axis := s[4].to_int()
				var q := _moved(Vector2(x + 0.5, z) * T if axis == 0 else Vector2(x, z + 0.5) * T, to, k)
				var now := (axis + k) % 2
				var front := _turned(Vector2(0, 1) if axis == 0 else Vector2(1, 0), k)
				if front.dot(Vector2(0, 1) if now == 0 else Vector2(1, 0)) < 0.0:   # its two faces have changed places
					_swap_faces(state)
				var at := Vector2i(floori(q.x / T), roundi(q.y / T)) if now == 0 else Vector2i(roundi(q.x / T), floori(q.y / T))
				out.pieces.append(["edge|%d|%d|%d|%d" % [at.x, y + up, at.y, now], state])
			"diag":
				var axis := s[4].to_int()
				var q := _moved(Vector2(x + 0.5, z + 0.5) * T, to, k)
				var now := (axis + k) % 2
				if _turned(Vector2(-1, 1) if axis == 0 else Vector2(1, 1), k).dot(Vector2(-1, 1) if now == 0 else Vector2(1, 1)) < 0.0:
					_swap_faces(state)
				out.pieces.append(["diag|%d|%d|%d|%d" % [floori(q.x / T), y + up, floori(q.y / T), now], state])
			_:
				var q := _moved(Vector2(x + 0.5, z + 0.5) * T, to, k)
				state.dir = posmod(int(state.dir) + k, 4)
				out.pieces.append(["%s|%d|%d|%d" % [s[0], floori(q.x / T), y + up, floori(q.y / T)], state])
	for m: Array in machines:
		var state: Dictionary = m[1].duplicate()
		state.dir = posmod(int(state.dir) + k, 4)
		state.erase("shards")   # a copy is of the machine, not of the star in it
		state.erase("sprout")
		state.h = float(state.h) + up * S
		if state.has("to"):
			var end := _cell(Vector2i(state.to[0], state.to[1]), to, k)
			state.to = [end.x, end.y]
			state.to_dir = posmod(int(state.to_dir) + k, 4)
			state.to_h = float(state.to_h) + up * S
		if state.get("link", []).size() == 2:   # posts copied together stay together; others keep their far end
			var far := Vector2i(state.link[0], state.link[1])
			if machines.any(func(o: Array): return o[0] == far):
				far = _cell(far, to, k)
				state.link = [far.x, far.y]
		if state.has("rails"):   # rails only between what was copied
			state.rails = state.rails.filter(func(r: Array): return machines.any(func(o: Array): return o[0] == Vector2i(r[0], r[1]))).map(func(r: Array):
				var c := _cell(Vector2i(r[0], r[1]), to, k)
				return [c.x, c.y])
		out.machines.append([_cell(m[0], to, k), state])
	var lifts := {}
	for d: Array in decor:
		var state: Dictionary = d[1].duplicate()
		var q := _moved(Vector2(state.pos.x, state.pos.z), to, k)
		var earth := Island.height(state.pos.x, state.pos.z)
		lifts[d[0]] = lifts.get(int(state.parent), Island.height(q.x, q.y) - earth if up == 0 and absf(state.pos.y - earth) < 0.1 else up * S)   # what stands on the earth still does
		state.pos = Vector3(q.x, state.pos.y + lifts[d[0]], q.y)
		state.yaw = fposmod(float(state.yaw) - k * PI / 2.0, TAU)
		out.decor.append([d[0], state])
	return out


## See-through boxes where everything will be, round the anchor.
func ghost() -> Node3D:
	var root := Node3D.new()
	var origin := Vector3((anchor.x + 0.5) * T, level * S, (anchor.y + 0.5) * T)
	for p: Array in pieces:
		var at := Structures.piece_transform(p[0], int(p[1].dir))
		var box := Vector3(T, 0.2, T)
		var lift := 0.0
		match String(p[0]).get_slice("|", 0):
			"edge":
				box = Vector3(T, S, 0.24)
				lift = S / 2.0
			"diag":
				box = Vector3(T * sqrt(2.0), S, 0.24)
				lift = S / 2.0
			"block":
				box = Vector3.ONE
				lift = 0.5
		root.add_child(_box(box * 0.98, Transform3D(at.basis, at.origin + Vector3(0, lift, 0) - origin)))
	for m: Array in machines:
		var wide: bool = m[1].get("wide", false)
		var high := maxf(FactoryView.tall(m[1].type, wide), 0.4)
		var stretch := FactoryView.spread(m[1].type, wide) - Vector2.ONE * C * 0.14
		var way := Basis(Vector3.UP, FactoryView.dir_to_yaw(m[1].dir))
		root.add_child(_box(Vector3(stretch.x, high, stretch.y), Transform3D(way, Factory.cell_to_world(m[0]) + way * FactoryView.middle(m[1].type, wide) + Vector3(0, float(m[1].h) + high / 2.0, 0) - origin)))
		if m[1].has("to"):
			var band := ManaStream.high(Factory.arc_points(m[0], m[1].dir, m[1].h, Vector2i(m[1].to[0], m[1].to[1]), m[1].to_dir, m[1].to_h, m[1].arch))
			band.position = -origin
			root.add_child(band)
	for d: Array in decor:
		var full: Vector3 = Decor.box(d[1])
		root.add_child(_box(full, Transform3D(Basis(Vector3.UP, d[1].yaw), d[1].pos + Vector3(0, full.y / 2.0 if Decor.ITEMS[d[1].type].mount == "floor" else 0.0, 0) - origin)))
	return root


static func _box(size: Vector3, at: Transform3D) -> MeshInstance3D:
	var mi := Palette.plain_box(size, Color.WHITE)
	mi.transform = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
