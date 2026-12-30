class_name Drawn
extends RefCounted
## What she draws on the ground in one stroke: a path, a fence, a low wall, a hedge. Each is a line of points
## and nothing else; how it looks is in DrawnView. Where a path goes through one of the others, that has a gate.

const KINDS := {
	"path": {"name": "Stone path", "wide": 1.6},
	"fence": {"name": "Fence", "wide": 0.16},
	"wall": {"name": "Low stone wall", "wide": 0.5},
	"hedge": {"name": "Hedge", "wide": 0.7},
	"flowers": {"name": "Flower bed", "wide": 1.5, "garden": true},
	"pond": {"name": "Pond", "wide": 0.4, "garden": true},
	"earth": {"name": "Bare earth", "wide": 2.6, "garden": true},
	"ivy": {"name": "Ivy", "wide": 0.5, "garden": true},
	"tower": {"name": "Round tower", "wide": 6.0, "charm": "tower"},
}
const GATED := ["fence", "wall", "hedge"]
const WIDTHS := {"path": [1.6, 2.4, 1.0], "flowers": [1.5, 2.3, 0.9], "earth": [2.6, 4.0, 1.7]}     # R goes through them
const STEP := 0.5              # metres from point to point
const LONGEST := 160           # points in one line
const POND := 1.7              # half as wide as the smallest pond
const GATE := 1.25             # half as wide as a gate

static var lines := {}         # id -> {"kind", "points": [[x, z], ...], "round"}, and a pond's "level" and what the ground "was": [x, z, height, ...]; ivy has how "tall" it is, and the side it was drawn "from"
static var view: Node          # DrawnView
static var _next := 1


static func wide(line: Dictionary) -> float:
	var own := float(line.get("wide", 0.0))
	return own if own > 0.0 else KINDS[line.kind].wide


static func new_id() -> int:
	_next += 1
	return _next - 1


static func put(id: int, line: Dictionary) -> void:
	var was: Dictionary = lines.get(id, {})
	if line.is_empty():
		lines.erase(id)
	else:
		lines[id] = line.duplicate(true)
		_next = maxi(_next, id + 1)
	if is_instance_valid(view):
		view.changed(id, was)


static func points(line: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Array in line.points:
		out.append(Vector2(p[0], p[1]))
	if line.get("round", false) and out.size() > 2:
		out.append(out[0])
	return out


## Why nothing can be drawn at `p`, or "".
static func why_not(p: Vector2) -> String:
	var no := Shaping.why_not(p)
	if no == "This is good level ground already":
		no = ""
	if no == "" and not Factory.column(Factory.world_to_cell(Vector3(p.x, 0, p.y))).is_empty():
		return "A machine is in the way"
	return no


## A drawn stroke with its wobbles taken out, and its points evenly apart.
static func smooth(stroke: PackedVector2Array, closed: bool) -> PackedVector2Array:
	var p := stroke.duplicate()
	for turn in 4:
		var q := p.duplicate()
		for i in p.size():
			if closed or i > 0 and i < p.size() - 1:
				q[i] = p[i] * 0.5 + (p[posmod(i - 1, p.size())] + p[(i + 1) % p.size()]) * 0.25
		p = q
	if closed:
		p.append(p[0])
	var long := 0.0
	for i in p.size() - 1:
		long += p[i].distance_to(p[i + 1])
	var many := clampi(roundi(long / STEP), 2, LONGEST)
	var out := PackedVector2Array()
	for k in many + (0 if closed else 1):
		out.append(along(p, long * k / many)[0])
	return out


## [the point so far along a line, which way it goes there].
static func along(p: PackedVector2Array, far: float) -> Array:
	for i in p.size() - 1:
		var one := p[i].distance_to(p[i + 1])
		if far <= one or i == p.size() - 2:
			return [p[i].lerp(p[i + 1], clampf(far / maxf(one, 0.001), 0.0, 1.0)), (p[i + 1] - p[i]).normalized()]
		far -= one
	return [p[0], Vector2.RIGHT]


static func length(p: PackedVector2Array) -> float:
	var out := 0.0
	for i in p.size() - 1:
		out += p[i].distance_to(p[i + 1])
	return out


static func distance(p: PackedVector2Array, to: Vector2) -> float:
	var out := INF
	for i in p.size() - 1:
		out = minf(out, to.distance_to(Geometry2D.get_closest_point_to_segment(to, p[i], p[i + 1])))
	return out


## How far along line `id` its gates are.
static func gates(id: int) -> Array[float]:
	var out: Array[float] = []
	if not lines[id].kind in GATED:
		return out
	var p := points(lines[id])
	var long := length(p)
	for other: Dictionary in lines.values():
		if other.kind != "path":
			continue
		var q := points(other)
		var far := 0.0
		for i in p.size() - 1:
			for k in q.size() - 1:
				var hit: Variant = Geometry2D.segment_intersects_segment(p[i], p[i + 1], q[k], q[k + 1])
				if hit != null:
					var at := far + p[i].distance_to(hit)
					if at > GATE + 0.3 and at < long - GATE - 0.3 and out.all(func(g: float) -> bool: return absf(g - at) > GATE * 2.0 + 0.6):
						out.append(at)
			far += p[i].distance_to(p[i + 1])
	out.sort()
	return out


## What is left of a line when what is within `reach` of `at` is rubbed out: the pieces, or null if it's untouched.
static func rubbed(line: Dictionary, at: Vector2, reach: float) -> Variant:
	var p := points(line)
	if line.kind == "pond":                               # half a pond doesn't hold water
		return [] if distance(p, at) <= reach or Geometry2D.is_point_in_polygon(at, p) else null
	if distance(p, at) > reach:
		return null
	var out := []
	var one := []
	for i in p.size():
		if p[i].distance_to(at) <= reach:
			if one.size() > 1:
				out.append(one)
			one = []
		else:
			one.append([p[i].x, p[i].y])
	if one.size() > 1:
		out.append(one)
	if line.get("round", false) and out.size() > 1 and p[0].distance_to(at) > reach:      # the ends of a ring are one piece
		var last: Array = out.pop_back()
		last.pop_back()
		out[0] = last + out[0]
	var kept := {"wide": line.wide} if line.has("wide") else {}
	if line.kind == "ivy":
		kept = {"tall": line.tall, "from": line.from}
	out = out.filter(func(q: Array) -> bool: return q.size() > 3)                     # no stub of two posts left standing
	return out.map(func(q: Array) -> Dictionary: return {"kind": line.kind, "points": q, "round": false}.merged(kept))


## The tower whose wall is within `reach` of `p`, or that `p` is inside of; or -1.
static func tower_at(p: Vector2, reach := 0.0) -> int:
	for id: int in lines:
		if lines[id].kind == "tower" and p.distance_to(Vector2(lines[id].points[0][0], lines[id].points[0][1])) < float(lines[id].r) + reach:
			return id
	return -1


static func to_save() -> Array:
	return lines.keys().map(func(id: int) -> Array: return [id, lines[id].kind, lines[id].points.map(func(p: Array) -> Array: return [snappedf(p[0], 0.01), snappedf(p[1], 0.01)]), lines[id].get("round", false), lines[id].get("level", 0.0), lines[id].get("was", []), lines[id].get("tall", 0.0), lines[id].get("from", []), {} if lines[id].kind != "tower" else {"r": lines[id].r, "floors": lines[id].floors, "look": lines[id].look, "front": lines[id].front}, lines[id].get("wide", 0.0)])


static func from_save(all: Array) -> void:
	for id: int in lines.keys():
		put(id, {})
	for one: Array in all:
		var line := {"kind": one[1], "points": one[2], "round": one[3]}
		if WIDTHS.has(one[1]) and one.size() > 9 and float(one[9]) > 0.0:
			line.wide = float(one[9])
		if one[1] == "tower":
			line.merge(one[8])
		if one[1] in ["pond", "tower"]:
			line.merge({"level": one[4], "was": one[5]})
		if one[1] == "ivy":
			line.merge({"tall": one[6], "from": one[7]})
		put(int(one[0]), line)


## The ring a stroke makes for water: hardly a stroke is a small round pond where it was drawn, and one that
## doesn't close or crosses itself is drawn round the outside.
static func basin(stroke: PackedVector2Array) -> PackedVector2Array:
	var hull := Geometry2D.convex_hull(stroke) if stroke.size() > 2 else PackedVector2Array()
	var middle := Vector2.ZERO
	for q in stroke:
		middle += q / stroke.size()
	if hull.size() < 4 or _area(hull) < 3.0:
		var out := PackedVector2Array()
		for i in 20:
			out.append(middle + Vector2.from_angle(TAU * i / 20.0) * POND)
		return out
	var ring := stroke
	if _area(stroke) < _area(hull) * 0.6 or Geometry2D.triangulate_polygon(stroke).is_empty():
		ring = hull.slice(0, -1)
	var by := maxf(1.0, sqrt(PI * POND * POND / _area(ring)))
	var out := PackedVector2Array()
	for i in ring.size():
		var a := middle + (ring[i] - middle) * by
		var b := middle + (ring[(i + 1) % ring.size()] - middle) * by
		for k in maxi(ceili(a.distance_to(b) / STEP), 1):
			out.append(a.lerp(b, float(k) / maxi(ceili(a.distance_to(b) / STEP), 1)))
	return out


static func _area(p: PackedVector2Array) -> float:
	var area := 0.0
	for i in p.size():
		area += p[i].cross(p[(i + 1) % p.size()]) / 2.0
	return absf(area)


## What it takes to have water inside a ring of points: how high it stands, and the ground for it
## (Vector2i -> height), or why there can't be any.
static func dug(space: PhysicsDirectSpaceState3D, p: PackedVector2Array) -> Dictionary:
	var box := Rect2(p[0], Vector2.ZERO)
	var low := INF
	var high := -INF
	for i in p.size() - 1:
		box = box.expand(p[i])
		low = minf(low, Island.height(p[i].x, p[i].y))
		high = maxf(high, Island.height(p[i].x, p[i].y))
	if high - low > 1.8:
		return {"no": "It's too steep for water here. Level the ground with the Land Charm first"}
	var level := low - 0.10
	var ground := {}
	box = box.grow(2.0)
	for x in range(ceili(box.position.x), floori(box.end.x) + 1):
		for z in range(ceili(box.position.y), floori(box.end.y) + 1):
			var at := Vector2(x, z)
			var far := distance(p, at)
			var now := Island.height(x, z)
			var new := now
			if Geometry2D.is_point_in_polygon(at, p):
				new = minf(now, level - clampf(0.3 + far * 0.45, 0.3, 0.85))   # the ground has a point every metre: less, and grass stands over the water
			elif far < 0.25:
				new = level + 0.02
			elif far < 1.8:                                   # and a bank, where the ground falls away
				new = maxf(now, level + 0.09)
			if absf(new - now) < 0.005:
				continue
			var no := why_not(at)
			if no == "" and Island.flat_distance(x, z) < 3.0 and at.distance_to(Island.PEAK_SITES.home[0]) > 40.0:
				no = "This ground has to stay level"
			if no == "" and Shaping._stood_on(space, Vector2i(x, z), 0.8):
				no = "Something is standing too close to that. Draw it a step further away"
			if no != "":
				return {"no": no}
			ground[Vector2i(x, z)] = snappedf(new, 0.01)
	return {"no": "", "level": snappedf(level, 0.01), "ground": ground}
