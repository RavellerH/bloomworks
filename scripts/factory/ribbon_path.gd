class_name RibbonPath
extends RefCounted
## The way a row of ribbons goes from one cell to another: round whatever is standing there, with as few
## turns as it can. Between two machines it leaves by the front of the first and runs into the second.

const BANDS := ["ribbon", "ribbon_mk2", "ribbon_mk3", "ribbon_mk4"]
const LONGEST := 60
const LOOKED_AT := 3000
const TURN := 0.6            # how much a turn counts for, in cells
const STEP := 0.72           # how much higher or lower the next may stand
const CLIMB := 4.0           # how much a lift counts for, in cells: it goes round a rise if that isn't far


## [[cell, dir, height, on the ground, whether it's a lift, whether that goes down], ...] or [] when there is no way. `support` says what is under a
## cell near a height, as BuildSystem._support does. `dir` is for a ribbon by itself.
static func between(from: Vector2i, to: Vector2i, h: float, dir: int, support: Callable, to_h := NAN) -> Array:
	var starts: Array = [[from, -1]]
	if Factory.machines.has(from):
		var m: Dictionary = Factory.machines[from]
		starts = [[Factory.flat(from) + Factory.DIRS[m.dir], int(m.dir)]]
		if m.get("wide", false) and FlowArrows.spares(m.type) and not Factory.column(starts[0][0]).is_empty():
			starts = [[Factory.flat(Factory.spare_way(from)), int(m.dir)]]   # what was made has its ribbon: this one is for leftovers
		if Factory.MACHINES[m.type].has("gathers"):      # it will turn to whichever side the ribbon leaves by
			starts = [1, 2, 3, 0].map(func(k: int) -> Array: return [Factory.flat(from) + Factory.DIRS[(int(m.dir) + k) % 4], (int(m.dir) + k) % 4])
		h = m.h
		if from == to:
			return []
	var goal := Factory.flat(to)
	var home := Factory.flat(from)
	if absi(goal.x - home.x) + absi(goal.y - home.y) > LONGEST:
		return []
	var into := Factory.machines.has(to)
	var doors: Array[Vector2i] = []
	if into and Factory.machines[to].get("wide", false):
		doors = Factory.doors_of(Factory.machines[to].type, to, Factory.machines[to].dir)
		goal = doors[doors.size() / 2]
	var rise_out := h if Factory.machines.has(from) else INF       # what it comes out of, and what it goes into, have heights of their own
	var rise_in: float = Factory.machines[to].h if into else INF
	var open := {}               # [cell, dir] -> [cost so far, the one before]
	var queue: Array = []        # [cost and distance, cell, dir, height, ground]
	var first := {}
	for start: Array in starts:
		var under: Dictionary = support.call(start[0], h)
		if not under.is_empty():
			start[0] = Factory.slot_for(start[0], under.h)
		if under.is_empty() or not Factory.can_place(BANDS[0], start[0], under.ground) or (rise_out != INF and absf(under.h - rise_out) > Factory.LIFT_REACH):
			continue
		var key := [start[0], start[1]]
		open[key] = [0.0, []]
		first[key] = [under.h, under.ground]
		queue.append([0.0, start[0], start[1], under.h, under.ground])
	var place := first.duplicate()
	var looked := 0
	while not queue.is_empty() and looked < LOOKED_AT:
		looked += 1
		var now: Array = queue.pop_back()   # the nearest is kept last
		var cell: Vector2i = now[1]
		var key := [cell, now[2]]
		if (not into and Factory.flat(cell) == goal and (is_nan(to_h) or absf(now[3] - to_h) < 1.0)) or (not doors.is_empty() and Factory.flat(cell) in doors and absf(now[3] - rise_in) <= Factory.LIFT_REACH) or (into and doors.is_empty() and _next_to(Factory.flat(cell), goal) and Factory.machines[to].dir != Factory.DIRS.find(Factory.flat(cell) - goal) and absf(now[3] - rise_in) <= Factory.LIFT_REACH):
			return _told(key, open, place, to if into else Vector2i.MAX, dir, rise_out, rise_in)
		for d in 4:
			if now[2] >= 0 and d == (int(now[2]) + 2) % 4:
				continue
			var next: Vector2i = Factory.flat(cell) + Factory.DIRS[d]
			var off := (next - goal).abs()
			for door in doors:
				if (next - door).abs().x + (next - door).abs().y < off.x + off.y:
					off = (next - door).abs()
			if absi(next.x - home.x) + absi(next.y - home.y) > LONGEST:
				continue
			var cost: float = open[key][0] + 1.0 + (TURN if now[2] >= 0 and d != now[2] else 0.0)
			var under: Dictionary = support.call(next, now[3])
			if not under.is_empty():
				next = Factory.slot_for(next, under.h)
			var there := [next, d]
			var rise := 0.0 if under.is_empty() else absf(under.h - now[3])
			if rise > STEP:
				cost += CLIMB
			if open.has(there) and open[there][0] <= cost:
				continue
			if under.is_empty() or rise > Factory.LIFT_REACH or not Factory.can_place(BANDS[0], next, under.ground):
				continue
			open[there] = [cost, key]
			place[there] = [under.h, under.ground]
			var entry := [cost + (off.x + off.y) * 1.001, next, d, under.h, under.ground]
			queue.insert(queue.bsearch_custom(entry, func(one: Array, other: Array) -> bool: return one[0] > other[0]), entry)
	return []


static func _next_to(a: Vector2i, b: Vector2i) -> bool:
	return absi(a.x - b.x) + absi(a.y - b.y) == 1


static func _told(last: Array, open: Dictionary, place: Dictionary, into: Vector2i, dir: int, rise_out: float, rise_in: float) -> Array:
	var keys: Array = [last]
	while not open[keys[0]][1].is_empty():
		keys.push_front(open[keys[0]][1])
	var out := []
	for i in keys.size():
		var way: int = dir
		if i + 1 < keys.size():
			way = keys[i + 1][1]
		elif into != Vector2i.MAX:
			way = int(Factory.machines[into].dir) if Factory.machines[into].get("wide", false) else Factory.DIRS.find(Factory.flat(into) - Factory.flat(keys[i][0]))
		elif keys[i][1] >= 0:
			way = keys[i][1]
		var here: float = place[keys[i]][0]
		# a lift stands at the foot of what it climbs or comes down, but for where there's a machine
		var before: float = place[keys[i - 1]][0] if i > 0 else rise_out if rise_out != INF else here
		var after: float = place[keys[i + 1]][0] if i + 1 < keys.size() else rise_in if rise_in != INF else here
		var lift: bool = before - here > STEP or after - here > STEP or (i == 0 and here - before > STEP) or (i + 1 == keys.size() and here - after > STEP)
		out.append([keys[i][0], way, here, place[keys[i]][1], lift, before > after])
	return out
