class_name HouseShape
extends RefCounted
## A house that stands already, as one thing: which pieces and which furniture belong to it, and what it is like
## when a side is pulled, a storey is put on, or all of it goes elsewhere. Pure data: nothing is built here. What
## was changed by hand stays as it is, and moves along with its wall.

const T := Structures.TILE
const S := Structures.STOREY
const MOST := 8                    # tiles along
const HIGHEST := 3                 # storeys
const NEAR := 0.58                 # what stands this close outside comes along, in tiles
const ROOFS := ["roof_auto", "roof_hip", "roof_flat", "roof_cone", "roof"]

static var why := ""               # why there was none

var rect := Rect2i()
var low := 0                       # the storey its floor lies on
var top := 1                       # and the one with its roof
var pieces := {}
var things := {}
var steps := []                    # the pieces that lead up to its doors
var others := {}                   # tile -> its storeys: other houses round about
var foreign := {}                  # and their walls
var left := {}                     # what it leaves standing where it was, for the one beside it
var trouble := ""
var gone := false                  # moved or turned: what isn't part of it stays behind


# ---- corners that are cut off ----

## Which corner of the house a slanted wall cuts off: (1, -1) for the north-east one, or zero.
func corner_of(key: String) -> Vector2i:
	var p := _part(key)
	if p[0] == "diag":
		for c: Vector2i in [Vector2i(1, -1), Vector2i(-1, 1)] if p[4] == 0 else [Vector2i(-1, -1), Vector2i(1, 1)]:
			if Vector2i(p[1], p[3]) == Vector2i(rect.end.x - 1 if c.x > 0 else rect.position.x, rect.end.y - 1 if c.y > 0 else rect.position.y):
				return c
	return Vector2i.ZERO


## The two walls that aren't needed behind it, and the place of the post that carries what is above.
func _behind(key: String) -> Array:
	var p := _part(key)
	var c := corner_of(key)
	var t := Vector2i(p[1], p[3])
	return [_edge(t, 1 if c.x > 0 else 3, p[2]), _edge(t, 2 if c.y > 0 else 0, p[2]), "block|%d|%d|%d" % [t.x * 4 + (3 if c.x > 0 else 0), p[2] * 3, t.y * 4 + (3 if c.y > 0 else 0)]]


func _slants() -> Array:
	return pieces.keys().filter(func(key: String) -> bool: return corner_of(key) != Vector2i.ZERO)


## With a slanted wall across one of its corners, or null where there is no corner to cut.
func cut(key: String, state: Dictionary) -> HouseShape:
	var p := _part(key)
	if corner_of(key) == Vector2i.ZERO or p[2] < low or p[2] >= top:
		return null
	var gone_: Array = _behind(key).slice(0, 2)
	if gone_.any(func(e: String) -> bool: return _shared(e)) or not gone_.all(func(e: String) -> bool: return String(pieces.get(e, {}).get("type", "")).begins_with("wall")):
		return null
	var out := _like(rect, low, top)
	out.pieces = pieces.duplicate(true)
	out.things = things.duplicate(true)
	if gone_.any(func(e: String) -> bool: return String(pieces[e].type).begins_with("wall_door")):
		out.trouble = "There's a door in that corner"
	elif pieces.has("fill|%d|%d|%d" % [p[1], p[2], p[3]]):
		out.trouble = "The stairs are in the way"
	for it: Dictionary in things.values():
		if Decor.ITEMS[it.type].mount == "wall" and it.pos.y > p[2] * S and it.pos.y < (p[2] + 1) * S:
			for e: String in gone_:
				var by: Vector3 = Structures.piece_transform(e, 0).affine_inverse() * it.pos
				if absf(by.x) < T / 2 and absf(by.z) < 0.3:
					out.trouble = "Something hangs on the wall there. Take it down first"
	for e: String in gone_:
		out.pieces.erase(e)
	out.pieces[key] = state.duplicate()
	out.pieces[key].dir = 0 if out._faces(key) > 0 else 2
	return out._finish(self)


## 1 when the front of an outer wall looks out of the house, -1 when its back does, 0 for any other piece.
func _faces(key: String) -> int:
	var side := side_of(key)
	if side >= 0:
		return 1 if side in [1, 2] else -1
	var c := corner_of(key)
	return 0 if c == Vector2i.ZERO else signi(c.x * (-1 if _part(key)[4] == 0 else 1) + c.y)


# ---- finding one ----

static func _part(key: String) -> Array:
	var s := key.split("|")
	return [s[0], s[1].to_int(), s[2].to_int(), s[3].to_int(), s[4].to_int() if s.size() > 4 else 0]


static func _tiles_by(key: String) -> Array:
	var p := _part(key)
	match p[0]:
		"edge":
			return [Vector2i(p[1], p[3]), Vector2i(p[1], p[3] - 1) if p[4] == 0 else Vector2i(p[1] - 1, p[3])]
		"block":
			return [Vector2i(floori(p[1] / T), floori(p[3] / T))]
	return [Vector2i(p[1], p[3])]


## [the floor's storey, the roof's] over a tile, or [].
static func storeys(t: Vector2i, about := -1) -> Array:
	var roof := -1
	for l in range(about if about > 0 else 1, 40):
		if Structures.pieces.get("tile|%d|%d|%d" % [t.x, l, t.y], {}).get("type", "") in ROOFS:
			roof = l
			break
	for l in range(roof - 1, -1, -1):
		if Structures.is_foundation(Structures.pieces.get("tile|%d|%d|%d" % [t.x, l, t.y], {}).get("type", "")):
			return [l, roof]
	return []


## Whether there is one over that piece's tile.
static func any(key: String) -> bool:
	return Structures.pieces.has(key) and _tiles_by(key).any(func(t: Vector2i) -> bool: return not storeys(t).is_empty())


## The tiles about `start` that `goes` for, as far as the next open frame on storey `l`: that is where another
## house begins.
static func room(start: Vector2i, l: int, goes: Callable) -> Dictionary:
	var seen := {start: true}
	var next := [start]
	while not next.is_empty() and seen.size() <= 200:
		var t: Vector2i = next.pop_back()
		for side in 4:
			var n: Vector2i = t + HousePlan.SIDES[side]
			if not seen.has(n) and Structures.pieces.get(_edge(t, side, l), {}).get("type", "") != "opening" and goes.call(n):
				seen[n] = true
				next.append(n)
	return seen


## The house that a piece belongs to, or null (and `why`).
static func of(key: String) -> HouseShape:
	why = ""
	for start: Vector2i in _tiles_by(key):
		var at := storeys(start)
		if at.is_empty():
			continue
		var seen := room(start, at[0], func(t: Vector2i) -> bool: return storeys(t) == at)
		var out := HouseShape.new()
		out.rect = StructureView._roof_rects(seen)[start]
		out.low = at[0]
		out.top = at[1]
		out._gather()
		out._look_round()
		return out
	return null


func _gather() -> void:
	for x in range(rect.position.x, rect.end.x + 1):
		for z in range(rect.position.y, rect.end.y + 1):
			var inside := rect.has_point(Vector2i(x, z))
			for l in range(low, top + 1):
				if inside:
					_take("tile|%d|%d|%d" % [x, l, z])
					_take("fill|%d|%d|%d" % [x, l, z])
					_take("diag|%d|%d|%d|0" % [x, l, z])
					_take("diag|%d|%d|%d|1" % [x, l, z])
				if x < rect.end.x:
					_take("edge|%d|%d|%d|0" % [x, l, z])
				if z < rect.end.y:
					_take("edge|%d|%d|%d|1" % [x, l, z])
	for key: String in Structures.pieces:
		if key.begins_with("block"):
			var p := _part(key)
			if rect.has_point(_tiles_by(key)[0]) and p[2] >= low * 3 and p[2] < top * 3 + 12:
				_take(key)
	for key: Array in _steps():
		if Structures.pieces.get(key[0], {}).get("type", "") == "stairs":
			_take(key[0])
			steps.append(key[0])
	for id: int in Decor.items:
		var it: Dictionary = Decor.items[id]
		var p := Vector2(it.pos.x, it.pos.z) / T
		if Rect2(rect).grow(NEAR).has_point(p) and it.pos.y > low * S - 4.0 and it.pos.y < top * S + 8.0:
			things[id] = it.duplicate()


## What other houses there are close by, and their walls.
func _look_round(but := Rect2i()) -> void:
	others = {}
	foreign = {}
	for x in range(rect.position.x - MOST, rect.end.x + MOST):
		for z in range(rect.position.y - MOST, rect.end.y + MOST):
			var t := Vector2i(x, z)
			if rect.has_point(t) and but.size == Vector2i.ZERO or but.has_point(t):
				continue
			var at := storeys(t)
			if not at.is_empty():
				others[t] = at
				for l in range(at[0], at[1]):
					for side in 4:
						if Structures.pieces.has(_edge(t, side, l)):
							foreign[_edge(t, side, l)] = Structures.pieces[_edge(t, side, l)].duplicate()


## Whether one of its outer walls is also one of another house.
func _shared(key: String) -> bool:
	var side := side_of(key)
	if side < 0:
		return false
	var p := _part(key)
	var t: Vector2i = Vector2i(p[1], p[3]) + (HousePlan.SIDES[side] if side in [0, 3] else Vector2i.ZERO)
	return others.has(t) and others[t][0] == low and others[t][1] > p[2]


func _take(key: String) -> void:
	if Structures.pieces.has(key):
		pieces[key] = Structures.pieces[key].duplicate()


## The side of the house that an outer wall is on, or -1.
func side_of(key: String) -> int:
	var p := _part(key)
	if p[0] != "edge":
		return -1
	if p[4] == 0:
		return 0 if p[3] == rect.position.y else 2 if p[3] == rect.end.y else -1
	return 3 if p[1] == rect.position.x else 1 if p[1] == rect.end.x else -1


## Its doors to the outside: [[key, side]].
func doors() -> Array:
	var out := []
	for key: String in pieces:
		if String(pieces[key].type).begins_with("wall_door") and _part(key)[2] == low and side_of(key) >= 0:
			out.append([key, side_of(key)])
	return out


func _steps() -> Array:
	var out := []
	for door: Array in doors():
		out.append_array(HousePlan.steps_from(Structures.piece_transform(door[0], 0).origin, low, door[1]))
	return out


func _like(r: Rect2i, l: int, t: int) -> HouseShape:
	var out := HouseShape.new()
	out.rect = r
	out.low = l
	out.top = t
	out.others = others
	out.foreign = foreign
	return out


## Steps and chimney again, where the new shape wants them; then whether it can stand there.
func _finish(was: HouseShape, anew := false) -> HouseShape:
	if anew or not was.steps.is_empty():
		var like: Dictionary = was.pieces[was.steps[0]] if not was.steps.is_empty() else {"type": "stairs", "material": _stuff(), "dir": 0, "open": false}
		for key: Array in _steps():
			pieces[key[0]] = like.duplicate()
			pieces[key[0]].dir = key[1]
			steps.append(key[0])
	var brick := {}
	for key: String in was.pieces:
		if was.pieces[key].type == "chimney":
			brick = was.pieces[key]
			break
	var cuts := {}
	for key: String in _slants():
		var p := _part(key)
		var behind := _behind(key)
		cuts[behind[0]] = true
		cuts[behind[1]] = true
		var over: Dictionary = pieces.get("tile|%d|%d|%d" % [p[1], p[2] + 1, p[3]], {})
		var carried: bool = p[2] == low and over.get("type", "") == "roof_auto" and over.material == "cottage"      # that sort has posts of its own
		if not carried and not pieces.has(behind[2]):
			pieces[behind[2]] = {"type": "pillar", "material": _stuff(), "dir": 0, "open": false}
		elif carried and pieces.get(behind[2], {}).get("type", "") == "pillar":
			pieces.erase(behind[2])
	for l in range(low, top):                                                 # a wall all round, but open to the house beside it
		for side in 4:
			for e: Array in HousePlan.edges(rect, l, side):
				var key: String = e[0]
				var type: String = pieces.get(key, {}).get("type", "")
				if cuts.has(key) and not _shared(key):
					if l > low and not pieces.has(key):
						pieces[key] = {"type": "railing", "material": "timber", "dir": 0, "open": false}
				elif _shared(key):
					if not (was.pieces.has(key) and was._shared(key)):
						pieces[key] = {"type": "opening", "material": _stuff(), "dir": e[1], "open": false}
				elif type in ["", "opening"]:
					pieces[key] = {"type": "wall_window", "material": _stuff(), "dir": e[1], "open": false}
	left = was.left.duplicate()
	for key: String in was.pieces:
		if not pieces.has(key) and was._shared(key):
			left[key] = was.pieces[key].duplicate()
			if left[key].type == "opening":
				left[key].type = "wall_window"
	if not brick.is_empty():
		var front: Array = doors()
		var over: Dictionary = pieces.get("tile|%d|%d|%d" % [rect.position.x, top, rect.position.y], {})
		for key: String in HousePlan.chimney(rect, top - 1, front[0][1] if not front.is_empty() else 2, StructureView.PITCHES[int(over.get("pitch", 1))]):
			pieces[key] = brick.duplicate()
	return self


## Why it can't be there, when `now` is what stands at the moment and `first` what it began as.
func check(now: HouseShape, first: HouseShape) -> String:
	if trouble != "":
		return trouble
	for key: String in pieces:
		if Structures.pieces.has(key) and not now.pieces.has(key) and not now.left.has(key) and not (foreign.has(key) and _shared(key)):
			return "Something you built is in the way"
	for m: Vector2i in Factory.machines:
		var p := Factory.cell_to_world(m) / T
		var t := Vector2i(floori(p.x), floori(p.z))
		if first.rect.has_point(t) and (rect != first.rect or gone) and (gone or not rect.has_point(t)):
			return "There's a machine inside. Take it out first"
	if HousePlan.level(rect) > low:
		return "The ground is too high there"
	for x in range(rect.position.x, rect.end.x):
		for z in range(rect.position.y, rect.end.y):
			if not first.rect.has_point(Vector2i(x, z)):
				var no := HousePlan.ground_trouble(Rect2i(x, z, 1, 1))
				if no != "":
					return no
	return ""


## What is painted along with `key` when the whole house is: its outside, the walls of one floor from
## within, its roof, or a floor. [[key, back], ...]
func painted_with(key: String, back: bool) -> Array:
	var out := []
	var faces := _faces(key)
	var type: String = pieces.get(key, {}).get("type", "")
	var storey: int = _part(key)[2]
	if type.begins_with("wall") and faces != 0:
		var outside := back == (faces < 0)
		for other: String in pieces:
			var at := _faces(other)
			if at != 0 and String(pieces[other].type).begins_with("wall") and (outside or _part(other)[2] == storey):
				out.append([other, outside == (at < 0)])
	elif type in ROOFS or key.begins_with("tile"):
		for other: String in pieces:
			if other.begins_with("tile") and _part(other)[2] == storey:
				out.append([other, false])
	return out if not out.is_empty() else [[key, back]]


# ---- pulling a side ----

## With that side `k` tiles further out, or further in.
func pulled(side: int, k: int) -> HouseShape:
	var axis := 0 if side in [1, 3] else 1
	var plus := side in [1, 2]
	k = clampi(k, 2 - rect.size[axis], maxi(MOST - rect.size[axis], 0))
	if k == 0:
		return self
	var r := rect
	r.size[axis] += k
	if not plus:
		r.position[axis] -= k
	var out := _like(r, low, top)
	var wall: int = rect.end[axis] if plus else rect.position[axis]
	var shift := k if plus else -k
	var last := wall - 1 if plus else wall                                   # the row of tiles along it
	var along := {}                                                           # a cut corner goes with its wall
	for slant: String in _slants():
		if corner_of(slant)[axis] == (1 if plus else -1):
			for key: String in [slant] + _behind(slant):
				var p := _part(key)
				along[key] = _key(p, axis, (p[1] if axis == 0 else p[3]) + shift * (4 if p[0] == "block" else 1))
	for key: String in pieces:
		var state: Dictionary = pieces[key]
		if key in steps or state.type == "chimney" or along.has(key):
			continue
		var p := _part(key)
		var u: int = p[1] if axis == 0 else p[3]
		if p[0] == "block":
			if r.has_point(_tiles_by(key)[0]):
				out.pieces[key] = state.duplicate()
			continue
		var across: bool = p[0] == "edge" and p[4] == 1 - axis
		if across and u == wall:
			out.pieces[_key(p, axis, u + shift)] = state.duplicate()
			continue
		if across:
			if (u - (wall + shift)) * (1 if plus else -1) < 0 or k > 0:
				out.pieces[key] = state.duplicate()
			continue
		if u >= r.position[axis] and u < r.end[axis]:
			out.pieces[key] = state.duplicate()
		elif p[0] == "fill" and p[2] < top - 1:
			out.trouble = "The stairs are in the way"
		if k > 0 and u == last and (p[0] == "tile" or p[0] == "edge" and side_of(key) >= 0 and String(state.type).begins_with("wall")):
			for q in k:
				var copy := state.duplicate()
				if String(copy.type).begins_with("wall_door"):
					copy.type = "wall_window"
					copy.open = false
				if copy.type == "landing":
					copy = _floor(p[2])
				out.pieces[_key(p, axis, u + (q + 1) * (1 if plus else -1))] = copy
	for key: String in along:
		out.pieces.erase(along[key])
	for key: String in along:
		if pieces.has(key):
			out.pieces[along[key]] = pieces[key].duplicate()
	for key: String in out._slants():
		if out.pieces.has(key.replace("diag", "fill").trim_suffix(key.right(2))):
			out.trouble = "The stairs are in the way"
	for key: String in out.pieces:                                            # stairs inside need room at both ends
		if key.begins_with("fill") and out.pieces[key].type == "stairs":
			var p := _part(key)
			var on: Vector2i = HousePlan.SIDES[int(out.pieces[key].dir)]
			if not r.has_point(Vector2i(p[1], p[3]) + on) or not r.has_point(Vector2i(p[1], p[3]) - on):
				out.trouble = "The stairs are in the way"
	if k > 0:                                                                 # over the stairs there was no floor to copy
		for l in range(low + 1, top):
			for x in range(r.position.x, r.end.x):
				for z in range(r.position.y, r.end.y):
					var key := "tile|%d|%d|%d" % [x, l, z]
					if not rect.has_point(Vector2i(x, z)) and not out.pieces.has(key):
						out.pieces[key] = _floor(l)
		for key: String in out.pieces.keys():                                 # and no wall beside them any more
			if out.pieces[key].type == "landing":
				var p := _part(key)
				out._rail(Vector2i(p[1], p[3]), (int(out.pieces[key].dir) + int(out.pieces[key].side) + 4) % 4, p[2])
	var way := 1.0 if plus else -1.0
	var goes := func(it: Dictionary) -> bool:
		var u: float = ((it.pos.x if axis == 0 else it.pos.z) / T - wall) * way
		return u > (-0.12 if k > 0 else k - 0.12) and u < NEAR
	for id: int in things:
		var it: Dictionary = things[id].duplicate()
		var by: Dictionary = things.get(int(it.parent), it)
		if goes.call(by):
			var old: Vector3 = it.pos
			if axis == 0:
				it.pos.x += shift * T
			else:
				it.pos.z += shift * T
			_settle(it, old, by == it)
		out.things[id] = it
	return out._finish(self)


static func _key(p: Array, axis: int, u: int) -> String:
	var x: int = u if axis == 0 else p[1]
	var z: int = p[3] if axis == 0 else u
	return "%s|%d|%d|%d%s" % [p[0], x, p[2], z, "|%d" % p[4] if p[0] in ["edge", "diag"] else ""]


## What stood on the earth still does.
static func _settle(it: Dictionary, old: Vector3, alone: bool) -> void:
	if alone and absf(old.y - SkyIslands.ground(old.x, old.z)) < 0.15:
		it.pos.y = SkyIslands.ground(it.pos.x, it.pos.z)


func _floor(l: int) -> Dictionary:
	for key: String in pieces:
		var p := _part(key)
		if p[0] == "tile" and p[2] == l and pieces[key].type != "landing":
			return pieces[key].duplicate()
	return {"type": "floor", "material": _stuff(), "dir": 0, "open": false}


func _stuff() -> String:
	return pieces.get("tile|%d|%d|%d" % [rect.position.x, low, rect.position.y], {}).get("material", "cottage")


# ---- another storey ----

## With `k` storeys more, or fewer.
func raised(k: int) -> HouseShape:
	k = clampi(top - low + k, 1, maxi(HIGHEST, top - low)) - (top - low)
	var out := self
	for i in absi(k):
		out = out._up() if k > 0 else out._down()
		if out.trouble != "":
			break
	return out


func _up() -> HouseShape:
	var out := _like(rect, low, top + 1)
	out.things = things.duplicate(true)
	var stair := _stair()
	if stair.is_empty():
		out.trouble = "There's no room for stairs. Make the house %d m long first" % int(3 * T) if maxi(rect.size.x, rect.size.y) < 3 else "The stairs need a clear bit of wall inside"
		return out
	for key: String in pieces:
		var state: Dictionary = pieces[key].duplicate()
		var p := _part(key)
		if key in steps or state.type == "chimney":
			continue
		if p[0] == "tile" and p[2] == top:
			out.pieces["tile|%d|%d|%d" % [p[1], top + 1, p[3]]] = state
			if Vector2i(p[1], p[3]) != stair[0]:
				out.pieces[key] = {"type": "floor", "material": state.material, "dir": 0, "open": false}
			continue
		out.pieces[key] = state
		if p[0] == "edge" and p[2] == top - 1 and side_of(key) >= 0 and String(state.type).begins_with("wall"):
			var copy := state.duplicate()
			if String(copy.type).begins_with("wall_door"):
				copy.type = "wall_window_box"
				copy.open = false
			out.pieces["edge|%d|%d|%d|%d" % [p[1], top, p[3], p[4]]] = copy
	var t: Vector2i = stair[0]
	var side := _wall_by(t, stair[1])
	out.pieces["fill|%d|%d|%d" % [t.x, top - 1, t.y]] = {"type": "stairs", "material": "timber", "dir": stair[1], "open": false, "side": side}
	out.pieces["tile|%d|%d|%d" % [t.x, top, t.y]] = {"type": "landing", "material": _stuff(), "dir": stair[1], "open": false, "side": side}
	if side_of(_edge(t, (stair[1] + side + 4) % 4, top - 1)) < 0:
		out._rail(t, (stair[1] + side + 4) % 4, top)
	var low_end := _edge(t, (stair[1] + 2) % 4, top - 1)                     # no rail where the new stairs begin
	if out.pieces.get(low_end, {}).get("type", "") == "railing":
		out.pieces.erase(low_end)
	var under := "tile|%d|%d|%d" % [t.x, top - 1, t.y]
	if out.pieces.get(under, {}).get("type", "") == "landing":
		out.pieces[under].open = true
	return out._finish(self)


## On which side the wall is for stairs that go up toward `dir`: 1 on the right, -1 on the left.
func _wall_by(t: Vector2i, dir: int) -> int:
	var below: int = pieces.get("fill|%d|%d|%d" % [t.x, top - 2, t.y], {}).get("side", 0)
	return below if below != 0 else 1 if side_of(_edge(t, (dir + 1) % 4, top - 1)) >= 0 or side_of(_edge(t, (dir + 3) % 4, top - 1)) < 0 else -1


## Houses from before had stairs in the middle of a tile with no floor beside them: those go to the wall too.
static func tuck_stairs() -> void:
	for key: String in Structures.pieces.keys():
		var old: Dictionary = Structures.pieces[key]
		if old.type != "stairs" or old.material != "timber" or old.has("side"):
			continue
		var p := _part(key)
		var t := Vector2i(p[1], p[3])
		var l: int = p[2]
		var dir := int(old.dir)
		var kind := func(k: String) -> String: return Structures.pieces.get(k, {}).get("type", "")
		var over := "tile|%d|%d|%d" % [t.x, l + 1, t.y]
		var on: Vector2i = t + HousePlan.SIDES[dir]
		var beside: Dictionary = Structures.pieces.get("tile|%d|%d|%d" % [on.x, l + 1, on.y], {})
		if Structures.pieces.has(over) or beside.get("type", "") != "floor":
			continue
		for side: int in [1, -1]:
			var wall := (dir + side + 4) % 4
			var rail := _edge(t, (dir - side + 4) % 4, l + 1)
			if not kind.call(_edge(t, wall, l)).begins_with("wall") or not kind.call(_edge(t, wall, l + 1)).begins_with("wall") or kind.call(rail) != "railing":
				continue
			var strip := Rect2(Vector2(t) * T, Vector2(T, T)).grow_side([SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM, SIDE_LEFT][(wall + 2) % 4], -2.4).grow(-0.05)
			if Decor.items.values().any(func(it: Dictionary) -> bool: return it.pos.y > l * S - 0.1 and it.pos.y < (l + 1) * S + 1.2 and strip.has_point(Vector2(it.pos.x, it.pos.z))):
				break
			var low_end := _edge(t, (dir + 2) % 4, l + 1)
			var railed: bool = kind.call(low_end) == "railing"
			Structures.remove(rail)
			if railed:
				Structures.remove(low_end)
			var landing := beside.duplicate()
			landing.merge({"type": "landing", "dir": dir, "open": not railed, "side": side}, true)
			Structures.restore(over, landing)
			var anew := old.duplicate()
			anew.side = side
			Structures.remove(key)
			Structures.restore(key, anew)
			break


static func _edge(t: Vector2i, s: int, l: int) -> String:
	return ["edge|%d|%d|%d|0" % [t.x, l, t.y], "edge|%d|%d|%d|1" % [t.x + 1, l, t.y], "edge|%d|%d|%d|0" % [t.x, l, t.y + 1], "edge|%d|%d|%d|1" % [t.x, l, t.y]][s]


func _rail(t: Vector2i, s: int, l: int) -> void:
	if rect.has_point(t + HousePlan.SIDES[s]) and not pieces.has(_edge(t, s, l)):
		pieces[_edge(t, s, l)] = {"type": "railing", "material": "timber", "dir": 0, "open": false}


func _down() -> HouseShape:
	var out := _like(rect, low, top - 1)
	for id: int in things:
		var it: Dictionary = things[id]
		if it.pos.y > (top - 1) * S - 0.05 and Rect2(rect).grow(0.12).has_point(Vector2(it.pos.x, it.pos.z) / T):
			out.trouble = "There's still something upstairs. Take it down first"
			return out
	out.things = things.duplicate(true)
	for key: String in pieces:
		var state: Dictionary = pieces[key].duplicate()
		var p := _part(key)
		if key in steps or state.type == "chimney":
			continue
		match p[0]:
			"tile":
				if p[2] == top:
					out.pieces["tile|%d|%d|%d" % [p[1], top - 1, p[3]]] = state
				elif p[2] < top - 1:
					out.pieces[key] = state
			"block":
				if p[2] < (top - 1) * 3:
					out.pieces[key] = state
			_:
				if p[2] < top - 1 and not (p[0] == "fill" and p[2] == top - 2):
					out.pieces[key] = state
	for key: String in out.pieces.keys():                                    # the hole that led on up has its rail again
		var p := _part(key)
		if p[0] == "fill" and p[2] == top - 3 and out.pieces[key].type == "stairs":
			var landing := "tile|%d|%d|%d" % [p[1], top - 2, p[3]]
			if out.pieces.get(landing, {}).get("type", "") == "landing":
				out.pieces[landing].open = false
			else:
				out._rail(Vector2i(p[1], p[3]), (int(out.pieces[key].dir) + 2) % 4, top - 2)
	return out._finish(self)


## Where stairs to a new storey fit: [tile, which way they go up]. Over the ones below, or along a wall,
## first of all the one across from the door.
func _stair() -> Array:
	for key: String in pieces:
		var p := _part(key)
		if p[0] == "fill" and p[2] == top - 2 and not key in steps:
			return [Vector2i(p[1], p[3]), int(pieces[key].dir)] if _clear(Vector2i(p[1], p[3])) else []
	var front: Array = doors()
	var across: int = (front[0][1] + 2) % 4 if not front.is_empty() else 0
	for turn: int in [0, 1, 3, 2]:
		var side := (across + turn) % 4
		var axis := 0 if side % 2 == 0 else 1                                 # along the wall
		if rect.size[axis] < 3:
			continue
		for i in range(1, rect.size[axis] - 1):
			var t := rect.position
			t[axis] += i
			if side == 1:
				t.x = rect.end.x - 1
			elif side == 2:
				t.y = rect.end.y - 1
			var doorway := front.any(func(d: Array) -> bool: return t in _tiles_by(d[0]))
			if not doorway and _clear(t):
				return [t, 1 if axis == 0 else 2]
	return []


## No furniture on that tile of the topmost storey, nor a lamp over it.
func _clear(t: Vector2i) -> bool:
	if pieces.has("diag|%d|%d|%d|0" % [t.x, top - 1, t.y]) or pieces.has("diag|%d|%d|%d|1" % [t.x, top - 1, t.y]):
		return false
	for it: Dictionary in things.values():
		if it.pos.y > (top - 1) * S - 0.1 and it.pos.y < top * S + 0.1 and Rect2(Vector2(t) * T, Vector2(T, T)).grow(-0.25).has_point(Vector2(it.pos.x, it.pos.z)):
			return false
	for m: Vector2i in Factory.machines:
		var p := Factory.cell_to_world(m) / T
		if Vector2i(floori(p.x), floori(p.z)) == t:
			return false
	return true


# ---- somewhere else ----

## With its first corner on tile `to`, `k` quarter turns round.
func moved(to: Vector2i, k: int) -> HouseShape:
	var copy := Blueprint.new()
	copy.anchor = rect.position
	for key: String in pieces:
		if not key in steps and pieces[key].type != "chimney":
			copy.pieces.append([key, pieces[key]])
	var ends := [Vector2(rect.position), Vector2(rect.end)].map(func(p: Vector2) -> Vector2: return copy._moved(p * T, Vector2i.ZERO, k) / T)
	var first := Vector2i((ends[0] as Vector2).min(ends[1]).round())
	var size := rect.size if k % 2 == 0 else Vector2i(rect.size.y, rect.size.x)
	var out := _like(Rect2i(to, size), 0, 0)
	out.gone = true
	out._look_round(rect)
	out.low = HousePlan.level(out.rect)
	out.top = out.low + top - low
	var up := out.low - low
	for id: int in things:
		copy.decor.append([id, things[id]])
	var laid := copy.laid(to - first, k, up)
	for p: Array in laid.pieces:
		out.pieces[p[0]] = p[1]
	for d: Array in laid.decor:
		var was: Dictionary = things[d[0]]
		d[1].pos.y = was.pos.y + up * S
		_settle(d[1], was.pos, int(was.parent) < 0)
		out.things[d[0]] = d[1]
	return out._finish(self, true)


# ---- putting it up ----

## What is different from this one to `other`: [kind, key, before, after] each, for Edits.
func to(other: HouseShape) -> Array:
	var out := []
	var all := {}
	for some: Dictionary in [pieces, left, other.pieces, other.left]:
		all.merge(some)
	for key: String in all:
		var one := _state(key, other)
		var two := other._state(key, self)
		if one != two:
			out.append(["piece", key, one, two])
	for id: int in things:
		if things[id] != other.things.get(id, things[id]):
			out.append(["decor", id, things[id], other.things[id]])
	return out


func _state(key: String, other: HouseShape) -> Dictionary:
	for some: Dictionary in [pieces, left, foreign, other.foreign]:
		if some.has(key):
			return some[key]
	return {}


static func put(changed: Array) -> void:
	var new := {}
	for e: Array in changed:
		if e[0] == "piece":
			if not e[2].is_empty():
				Structures.remove(e[1])
			if not e[3].is_empty():
				new[e[1]] = e[3]
		else:
			Decor.items.erase(e[1])
			Decor.item_removed.emit(e[1])
	if not new.is_empty():
		Structures.restore_all(new)
	for e: Array in changed:
		if e[0] == "decor":
			Decor.restore(e[1], e[3])
