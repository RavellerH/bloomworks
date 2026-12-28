extends SceneTree
## Finds the ways that people with a cart take from the places in the biomes to Moonwell's south gate, round water, trees,
## rocks and steep ground, and writes them to scripts/world/road_lines.gd. Run it again when a place, the ground or the
## planting has moved. It needs a window (without one nobody can say where the plants are):
## godot --path . -s res://tools/bake_roads.gd

const CELL := 2.5
const HALF := 480.0
const END := Vector2(0, -62)
const STEEPEST := 0.42

var _bridge: Script
var _n := int(HALF * 2.0 / CELL)
var _h := PackedFloat32Array()
var _shut := PackedByteArray()
var _near := PackedFloat32Array()      # how much rather not, for every cell


func _at(p: Vector2) -> int:
	return clampi(roundi((p.y + HALF) / CELL), 0, _n - 1) * _n + clampi(roundi((p.x + HALF) / CELL), 0, _n - 1)


func _of(i: int) -> Vector2:
	return Vector2(i % _n, i / _n) * CELL - Vector2(HALF, HALF)


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(6.0).timeout
	_bridge = load("res://scripts/world/river_bridge.gd")
	var gathering: Script = load("res://scripts/world/gathering.gd")
	var houses: Dictionary = load("res://scripts/world/gathering_view.gd").HOUSES
	var kinds: Array = load("res://scripts/world/trunks.gd").KINDS
	_h.resize(_n * _n)
	_shut.resize(_n * _n)
	_near.resize(_n * _n)
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var ball := PhysicsShapeQueryParameters3D.new()
	ball.shape = SphereShape3D.new()
	ball.shape.radius = 1.0
	ball.collision_mask = 1
	for i in _n * _n:
		var p := _of(i)
		_h[i] = _high(p)
		var low := _h[i]
		var high := _h[i]
		for off: Vector2 in [Vector2(1.3, 0), Vector2(-1.3, 0), Vector2(0, 1.3), Vector2(0, -1.3), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var h: float = _high(p + off)
			low = minf(low, h)
			high = maxf(high, h)
		if _bridge.on(p, 1.0):               # over the river, and the way on and off it
			continue
		if _bridge.keeps(p):
			_shut[i] = 1 if _bridge.on(p, 4.0) else 0
			if _shut[i] == 1:
				continue
		if low < -0.35 or high - low > 1.7:
			_shut[i] = 1
			continue
		ball.transform = Transform3D(Basis(), Vector3(p.x, _h[i] + 2.1, p.y))
		if not space.intersect_shape(ball, 1).is_empty():
			_shut[i] = 1
	for i in _n * _n:                       # her meadow, where the first factory stands, and her own plot
		var p := _of(i)
		_near[i] = 5.0 * (1.0 - smoothstep(36.0, 52.0, p.length())) + 5.0 * (1.0 - smoothstep(18.0, 28.0, p.distance_to(Vector2(-47, 81))))
		if p.length() < 34.0 or p.distance_to(Vector2(-47, 81)) < 19.0:
			_shut[i] = 1
	var stood := {}
	for stand: Node in get_nodes_in_group("growing") + get_nodes_in_group("trunks"):
		var kind: String = stand.get_meta("kind", "")
		if not stand is MultiMeshInstance3D or stand.multimesh.mesh == null:
			continue
		var size: Vector3 = stand.multimesh.mesh.get_aabb().size
		var tall := kind in kinds
		for k in stand.multimesh.instance_count:
			var it: Transform3D = stand.global_transform * stand.multimesh.get_instance_transform(k)
			var big := it.basis.get_scale() * size
			if not tall:                         # nothing smaller grows on a road (see Foliage)
				continue
			var r := 0.6 if tall and kind != "rock" else clampf(maxf(big.x, big.z) * 0.42, 0.4, 2.5)
			stood[kind] = stood.get(kind, 0) + 1
			var here := Vector2(it.origin.x, it.origin.z)
			for dx in range(-2, 3):
				for dy in range(-2, 3):
					var q := here + Vector2(dx, dy) * CELL
					if absf(q.x) > HALF - 3 or absf(q.y) > HALF - 3:
						continue
					var far := _of(_at(q)).distance_to(here) - r
					if far < 1.0 and tall:
						_shut[_at(q)] = 1
					elif far < 1.8:
						_near[_at(q)] += 14.0 * (1.0 - clampf(far / 1.8, 0.0, 0.9))
	for source: Vector2 in _sources():
		for dx in range(-3, 4):
			for dy in range(-3, 4):
				_near[_at(source + Vector2(dx, dy) * CELL)] += 2.0
	print("trees and rocks: ", stood)
	var out := "class_name RoadLines\n## Made by tools/bake_roads.gd: from each place in the biomes (and which of its sites) to the south gate.\n\nconst ALL := {\n"
	for id: String in gathering.ALL:
		for k in gathering.ALL[id].sites.size():
			var g: Transform3D = gathering.at(id, k)
			var gate: Vector3 = g * Vector3(houses[id].GATE.x, 0, houses[id].GATE.y)
			var way := _search(Vector2(gate.x, gate.z), END)
			if way.is_empty():
				print(id, " ", k, ": no way")
				continue
			way = _over(way)
			var long := 0.0
			for j in way.size() - 1:
				long += way[j].distance_to(way[j + 1])
			print(id, " ", k, ": ", roundi(long), " m, ", way.size(), " points")
			out += "\t\"%s:%d\": [%s],\n" % [id, k, ", ".join(way.map(func(p: Vector2) -> String: return "Vector2(%.1f, %.1f)" % [p.x, p.y]))]
	var file := FileAccess.open("res://scripts/world/road_lines.gd", FileAccess.WRITE)
	file.store_string(out + "}\n")
	quit()


## Straight over the middle of the bridge.
func _over(way: Array) -> Array:
	var west := Vector2(_bridge.WEST.x - 1.5, _bridge.WEST.z)
	var east := Vector2(_bridge.EAST.x + 1.5, _bridge.EAST.z)
	var out := []
	var put := false
	for i in way.size():
		var p: Vector2 = way[i]
		var near := p.x > west.x - 1.0 and p.x < east.x + 1.0 and absf(p.y - west.y) < 4.0
		if not near:
			out.append(p)
		if not put and i + 1 < way.size() and p.x < east.x and way[i + 1].x > west.x + 1.0 and absf(lerpf(p.y, way[i + 1].y, 0.5) - west.y) < 12.0 and way[i + 1].x - p.x > 0.0 and _wet(p, way[i + 1]):
			out.append_array([west, west + Vector2(4, 0), east - Vector2(4, 0), east])
			put = true
	return out


func _wet(a: Vector2, b: Vector2) -> bool:
	for k in 21:
		var p := a.lerp(b, k / 20.0)
		if _bridge.on(p, 3.0) and p.x > _bridge.WEST.x + 6.0:
			return true
	return false


func _sources() -> Array:
	var out := []
	var factory: Node = root.get_node("Factory")
	for cell: Vector2i in factory.source_nodes:
		var p: Vector3 = factory.cell_to_world(cell)
		out.append(Vector2(p.x, p.z))
	return out


func _search(from: Vector2, to: Vector2) -> Array:
	var goal := _at(to)
	var start := _open(_at(from))
	var cost := {start: 0.0}
	var back := {}
	var done := {}
	var heap: Array = [[0.0, start]]
	while not heap.is_empty():
		var now: int = _pop(heap)
		if now == goal:
			break
		if done.has(now):
			continue
		done[now] = true
		for step: Array in [[1, 1.0], [-1, 1.0], [_n, 1.0], [-_n, 1.0], [_n + 1, 1.414], [_n - 1, 1.414], [-_n + 1, 1.414], [-_n - 1, 1.414]]:
			var next: int = now + step[0]
			if next < _n or next >= _n * (_n - 1) or _shut[next] == 1 or done.has(next):
				continue
			var far: float = step[1] * CELL
			var steep := absf(_h[next] - _h[now]) / far
			if steep > STEEPEST or absf(_high((_of(now) + _of(next)) * 0.5) - (_h[now] + _h[next]) * 0.5) > 0.6:
				continue
			var c: float = cost[now] + far * (1.0 + steep * 9.0 + _near[next])
			if c < cost.get(next, INF):
				cost[next] = c
				back[next] = now
				_push(heap, [c + _of(next).distance_to(to), next])
	if not back.has(goal):
		return []
	var cells := [goal]
	while cells[-1] != start:
		cells.append(back[cells[-1]])
	cells.reverse()
	var out := [from]
	var i := 0
	while i < cells.size() - 1:
		var j := mini(i + 12, cells.size() - 1)
		while j > i + 1 and not _straight(_of(cells[i]), _of(cells[j])):
			j -= 1
		out.append(_of(cells[j]))
		i = j
	return out


func _high(p: Vector2) -> float:
	return _bridge.height(p)


func _open(i: int) -> int:
	if _shut[i] == 0:
		return i
	var best := i
	var near := INF
	for dx in range(-4, 5):
		for dy in range(-4, 5):
			var k := i + dx + dy * _n
			if _shut[k] == 0 and Vector2(dx, dy).length() < near:
				near = Vector2(dx, dy).length()
				best = k
	return best


func _straight(a: Vector2, b: Vector2) -> bool:
	var many := ceili(a.distance_to(b) / 0.7)
	var was := _high(a)
	var most := maxf(maxf(_near[_at(a)], _near[_at(b)]), 0.5)
	for k in many + 1:
		var p := a.lerp(b, float(k) / many)
		var i := _at(p)
		if _shut[i] == 1 or _near[i] > most or absf(_high(p) - was) > 0.46:
			return false
		was = _high(p)
	return true


func _push(heap: Array, one: Array) -> void:
	heap.append(one)
	var i := heap.size() - 1
	while i > 0 and heap[(i - 1) / 2][0] > heap[i][0]:
		var up := (i - 1) / 2
		var was: Array = heap[up]
		heap[up] = heap[i]
		heap[i] = was
		i = up


func _pop(heap: Array) -> int:
	var top: Array = heap[0]
	var last: Array = heap.pop_back()
	if heap.is_empty():
		return top[1]
	heap[0] = last
	var i := 0
	while true:
		var k := i * 2 + 1
		if k >= heap.size():
			break
		if k + 1 < heap.size() and heap[k + 1][0] < heap[k][0]:
			k += 1
		if heap[k][0] >= heap[i][0]:
			break
		var was: Array = heap[k]
		heap[k] = heap[i]
		heap[i] = was
		i = k
	return top[1]
