class_name DrawnView
extends Node3D
## How the lines she has drawn look (see Drawn): stones let into the grass, with steps where it's steep;
## pickets, a dry stone wall, or a hedge, that go along with the ground. Each line is one or two meshes.

const OAK := [Color("7d5a3e"), Color("866246"), Color("745238")]
const WHITE := [Color("eee7da"), Color("e6decf"), Color("f2ece1")]
const GREENS := [Color("6f9c50"), Color("82ae5e"), Color("5f8a47"), Color("96bd6c")]
const STEEP := 0.34

var foliage: Foliage
var _nodes := {}
const BLOOMS := [[Color("9a86d6"), Color("b49be0"), Color("8573c4")], [Color("fbf6ea"), Color("fdeecb"), Color("f7f3f5")], [Color("ee8f8a"), Color("f2a78f"), Color("e67c86")], [Color("f3b9cf"), Color("f7d0dc"), Color("e99fbd")], [Color("8fb4ea"), Color("a9c6f0"), Color("7ea0de")]]
const WATER := """shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
varying vec3 here;
float dice(vec2 p) { p = mod(p, 512.0); return fract(sin(dot(p, vec2(41.3, 289.1))) * 4375.5); }
float soft(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(dice(i), dice(i + vec2(1, 0)), f.x), mix(dice(i + vec2(0, 1)), dice(i + vec2(1, 1)), f.x), f.y); }
float swell(vec2 p) { return soft(p * 1.6 + vec2(TIME * 0.16, TIME * 0.10)) * 0.6 + soft(p * 3.7 - vec2(TIME * 0.21, -TIME * 0.13)) * 0.4; }
void vertex() { here = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_map, SCREEN_UV).r, 1.0);
	float deep = max(VERTEX.z - q.z / q.w, 0.0) * abs(dot(NORMAL, VIEW));
	vec2 p = here.xz;
	float n = swell(p);
	vec2 lean = vec2(swell(p + vec2(0.12, 0.0)) - n, swell(p + vec2(0.0, 0.12)) - n) * 0.9;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-lean.x, 1.0, -lean.y)), 0.0)).xyz);
	float edge = 1.0 - smoothstep(0.0, 0.10 + 0.05 * n, deep);
	ALBEDO = mix(vec3(0.33, 0.55, 0.50), vec3(0.09, 0.27, 0.32), smoothstep(0.05, 0.75, deep));
	ALBEDO = mix(ALBEDO, vec3(0.82, 0.92, 0.90), edge * 0.35);
	ROUGHNESS = 0.06;
	SPECULAR = 0.55;
	ALPHA = clamp(0.42 + deep * 1.0, 0.0, 0.92) * smoothstep(0.0, 0.03, deep);
}"""

var _fresh := {}               # drawn by hand just now: these come up out of the ground
var _rising := {}              # id -> how long it has been
var _worn := {}                # Vector2i -> how the ground was painted before it was trodden bare
var _again := {}               # id -> seconds until it's drawn again
var _leaves: Material


func _ready() -> void:
	Drawn.view = self
	_leaves = TownGrowth._material(TownKit.PAINT)
	for id: int in Drawn.lines:
		_draw(id)
	for told: Signal in [Structures.piece_added, Structures.piece_removed, Structures.piece_changed]:
		told.connect(_house_changed)
	Structures.many_added.connect(func(all: Dictionary) -> void: all.keys().map(_house_changed))


## A line has come, gone or changed; a path also changes what it goes through.
func changed(id: int, was: Dictionary) -> void:
	_grass(was, false)
	if [was.get("kind", ""), Drawn.lines.get(id, {}).get("kind", "")].any(func(k: String) -> bool: return k in ["earth", "pond"]):
		_wear.call_deferred()
	for other: int in Drawn.lines:                          # what grew back may lie under another
		if other != id and not was.is_empty():
			_grass(Drawn.lines[other], true)
	if Drawn.lines.get(id, {}).get("kind", "") == "ivy":      # the wall may have come just now itself
		_again[id] = 0.1
	else:
		_draw(id)
	if was.get("kind", "") == "path" or Drawn.lines.get(id, {}).get("kind", "") == "path":
		for other: int in Drawn.lines:
			if other != id and Drawn.lines[other].kind in ["fence", "wall", "hedge", "flowers"]:
				_again[other] = 0.0


## Ivy lets go of a wall that's gone, and takes hold of one that's come.
func _house_changed(key: String) -> void:
	for id: int in Drawn.lines:
		if Drawn.lines[id].kind == "ivy":
			var at := Structures.piece_transform(key, 0).origin
			if Drawn.distance(Drawn.points(Drawn.lines[id]), Vector2(at.x, at.z)) < 5.0:
				_again[id] = 0.6


## The ground has been shaped at these points.
func ground_moved(at: Dictionary) -> void:
	var box := Rect2(Vector2(at.keys()[0]), Vector2.ZERO)
	for p: Vector2i in at:
		box = box.expand(p)
	box = box.grow(2.0)
	for id: int in Drawn.lines:
		if Drawn.lines[id].kind == "tower":
			continue
		if Array(Drawn.points(Drawn.lines[id])).any(func(p: Vector2) -> bool: return box.has_point(p)):
			_again[id] = 0.4


## The next time `id` is drawn, it grows.
func grow(id: int) -> void:
	_fresh[id] = true


func _rise(id: int, t: float) -> void:
	var root: Node3D = _nodes[id]
	var kind: String = Drawn.lines[id].kind
	var u := clampf(t / (1.5 if kind == "tower" else 0.8), 0.0, 1.0)
	var k := 1.0 - pow(1.0 - u, 3.0)
	match kind:
		"tower":
			root.position.y = -(float(Drawn.lines[id].floors) * TowerCharm.STOREY + float(Drawn.lines[id].r) * 1.8) * (1.0 - k)
		"path", "pond":
			root.position.y = -0.4 * (1.0 - k)
		_:
			var foot := Island.height(Drawn.lines[id].points[0][0], Drawn.lines[id].points[0][1])
			var tall := maxf(k + sin(u * PI) * 0.07, 0.02)
			root.transform = Transform3D(Basis.from_scale(Vector3(1, tall, 1)), Vector3(0, foot * (1.0 - tall), 0))
	if u >= 1.0:
		root.transform = Transform3D.IDENTITY
		_rising.erase(id)


func _process(delta: float) -> void:
	for id: int in _rising.keys():
		if not _nodes.has(id) or not Drawn.lines.has(id):
			_rising.erase(id)
			continue
		_rising[id] += delta
		_rise(id, _rising[id])
	for id: int in _again.keys():
		_again[id] -= delta
		if _again[id] <= 0.0:
			_again.erase(id)
			if Drawn.lines.has(id):
				_draw(id)


func _grass(line: Dictionary, hide_it: bool) -> void:
	if foliage == null or line.is_empty():
		return
	var half := Drawn.wide(line) / 2.0
	if line.kind == "tower":
		var middle := Vector2(line.points[0][0], line.points[0][1])
		foliage._clear(Rect2(middle, Vector2.ZERO).grow(float(line.r) + 0.2), hide_it)
		return
	var ring := Drawn.points(line)
	if line.kind == "pond":
		var box := Rect2(ring[0], Vector2.ZERO)
		for p in ring:
			box = box.expand(p)
		for x in range(floori(box.position.x), ceili(box.end.x)):
			for z in range(floori(box.position.y), ceili(box.end.y)):
				if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, z + 0.5), ring):
					foliage._clear(Rect2(x, z, 1, 1), hide_it)
	for p: Vector2 in ring:
		foliage._clear(Rect2(p, Vector2.ZERO).grow(half + 0.1), hide_it)


func _draw(id: int) -> void:
	if _nodes.has(id):
		_nodes[id].queue_free()
		_nodes.erase(id)
	if not Drawn.lines.has(id):
		return
	var line: Dictionary = Drawn.lines[id]
	_grass(line, true)
	var root := StaticBody3D.new()
	root.collision_layer = 1
	root.collision_mask = 0
	root.set_meta("line", id)
	_nodes[id] = root
	add_child(root)
	if _fresh.erase(id):
		_rising[id] = 0.0
		_rise(id, 0.0)
	if line.kind == "tower":
		root.add_child(tower(line))
		return
	var p := Drawn.points(line)
	var rng := RandomNumberGenerator.new()
	rng.seed = id * 77 + 5
	match line.kind:
		"path": _path(root, p, Drawn.wide(line), rng)
		"fence": _fence(root, p, Drawn.gates(id), line.get("round", false), rng)
		"wall": _wall(root, p, Drawn.gates(id), rng)
		"hedge": _hedge(root, p, Drawn.gates(id), rng)
		"flowers": _flowers(root, p, Drawn.wide(line), rng)
		"ivy": _ivy(root, p, line, rng)
		"pond": _pond(root, p, line.level, rng)


static func _on(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, Island.height(p.x, p.y) + up, p.y)


static func _put(out: Array, size: Vector3, dye: Color, at: Vector3, turn := Basis()) -> void:
	CottageKit._put(out, size, dye, at, turn)


## A stick from `a` to `b`; its wide side lies flat.
static func _stick(out: Array, a: Vector3, b: Vector3, wide: float, high: float, dye: Color) -> void:
	var way := (b - a).normalized()
	var side := Vector3.UP.cross(way).normalized() if absf(way.y) < 0.98 else Vector3.RIGHT
	_put(out, Vector3(wide, high, a.distance_to(b)), dye, (a + b) / 2.0, Basis(side, way.cross(side), way))


func _solid(root: Node3D, a: Vector3, b: Vector3, high: float, wide: float) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(wide, high, a.distance_to(b))
	shape.shape = box
	var way := (b - a).normalized()
	var side := Vector3.UP.cross(way).normalized()
	shape.transform = Transform3D(Basis(side, way.cross(side), way), (a + b) / 2.0 + Vector3(0, high / 2.0, 0))
	root.add_child(shape)


func _join(root: Node3D, parts: Array) -> void:
	var mi := CottageKit._join(root, parts)
	if mi:
		mi.mesh = Palette.with_lods(mi.mesh)
		mi.visibility_range_end = 170.0


## The stretches between the gates: [from, to] in metres along the line.
static func _between(long: float, gates: Array[float]) -> Array:
	var out := []
	var from := 0.0
	for g in gates:
		out.append([from, g - Drawn.GATE])
		from = g + Drawn.GATE
	out.append([from, long])
	return out


func _path(root: Node3D, p: PackedVector2Array, wide: float, rng: RandomNumberGenerator) -> void:
	var long := Drawn.length(p)
	var parts := []
	var s := 0.25
	var row := 0
	var last := Vector3.INF
	while s < long:
		var here := Drawn.along(p, s)
		var way: Vector2 = here[1]
		var side := Vector2(-way.y, way.x)
		var rise: float = (Island.height(here[0].x + way.x * 0.5, here[0].y + way.y * 0.5) - Island.height(here[0].x - way.x * 0.5, here[0].y - way.y * 0.5))
		if absf(rise) > (STEEP if last == Vector3.INF else STEEP * 0.6):                          # a step, with a stone at each end of it
			var turn := Basis(Vector3(side.x, 0, side.y), Vector3.UP, Vector3(side.x, 0, side.y).cross(Vector3.UP))
			var top := _on(here[0])
			var low := top.y
			for x: float in [-wide * 0.47, 0.0, wide * 0.47]:           # the hill may lean sideways too: no corner of it goes under
				for z: float in [-0.25, 0.25]:
					var ground := _on(here[0] + side * x + way * z).y
					top.y = maxf(top.y, ground)
					low = minf(low, ground)
			top.y += 0.05
			var deep := top.y - low + 0.15
			_put(parts, Vector3(wide - 0.18 + rng.randf() * 0.12, deep, 0.50), CottageKit.STONES[rng.randi() % 5], top - Vector3(0, deep * 0.5, 0), turn)
			for k: float in [-1.0, 1.0]:
				_put(parts, Vector3(0.24, deep + 0.09, 0.32), CottageKit.STONES[rng.randi() % 5], top + Vector3(side.x, 0, side.y) * k * (wide / 2.0 + 0.06) - Vector3(0, deep * 0.5 - 0.045, 0), turn * Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)))
			if last != Vector3.INF:                     # underfoot it's one even slope
				_solid(root, last - Vector3(0, 0.12, 0), top - Vector3(0, 0.12, 0), 0.08, wide - 0.15)
			last = top
			s += 0.44
			continue
		last = Vector3.INF
		var many := maxi(roundi(wide / 0.8), 1) + row % 2
		for k in many:
			var off := (k - (many - 1) / 2.0) * (wide * (0.49 if row % 2 == 0 else 0.375) if wide < 2.0 else wide / (many + 0.15)) + rng.randf_range(-0.05, 0.05)
			var at: Vector2 = here[0] + side * off + way * rng.randf_range(-0.07, 0.07)
			var n := Vector3(Island.height(at.x - 0.3, at.y) - Island.height(at.x + 0.3, at.y), 0.6, Island.height(at.x, at.y - 0.3) - Island.height(at.x, at.y + 0.3)).normalized()
			var r := rng.randf_range(0.31, 0.38) if row % 2 == 0 else rng.randf_range(0.26, 0.31)
			var turn := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, rng.randf() * TAU)
			parts.append([TownStone.slab(r, 0.035 + rng.randf() * 0.02, CottageKit.STONES[rng.randi() % 5], 8, 0.16, rng.randi()), Transform3D(turn, _on(at, minf(absf(rise), 0.34) * 0.22))])
		if rng.randf() < 0.5:                             # and a pebble at the edge
			var at: Vector2 = here[0] + side * (wide / 2.0 + 0.06 + rng.randf() * 0.14) * (1.0 if rng.randf() < 0.5 else -1.0)
			parts.append([TownStone.slab(rng.randf_range(0.07, 0.12), 0.05, CottageKit.STONES[rng.randi() % 5], 6, 0.2, rng.randi()), Transform3D(Basis(), _on(at))])
		s += 0.60
		row += 1
	_join(root, parts)


func _fence(root: Node3D, p: PackedVector2Array, gates: Array[float], closed: bool, rng: RandomNumberGenerator) -> void:
	var long := Drawn.length(p)
	var parts := []
	for span: Array in _between(long, gates):
		var many := maxi(roundi((span[1] - span[0]) / 1.8), 1)
		var step: float = (span[1] - span[0]) / many
		for i in many + 1:
			if closed and gates.is_empty() and i == many:
				break
			var here := Drawn.along(p, span[0] + i * step)
			var turn := Basis(Vector3.UP, atan2(here[1].x, here[1].y))
			_put(parts, Vector3(0.13, 1.30, 0.13), OAK[i % 3], _on(here[0], 0.40), turn)
			_put(parts, Vector3(0.17, 0.05, 0.17), OAK[0], _on(here[0], 1.07), turn)
		for i in many:
			var a: Vector2 = Drawn.along(p, span[0] + i * step)[0]
			var b: Vector2 = Drawn.along(p, span[0] + (i + 1) * step)[0]
			for y: float in [0.30, 0.74]:
				_stick(parts, _on(a, y), _on(b, y), 0.05, 0.09, OAK[rng.randi() % 3])
			_solid(root, _on(a), _on(b), 1.0, 0.14)
			var way := (b - a).normalized()
			var out := Vector2(-way.y, way.x) * 0.05
			var n := maxi(floori((a.distance_to(b) - 0.16) / 0.19), 1)
			var turn := Basis(Vector3.UP, atan2(way.x, way.y))
			for k in n:
				var t := (k + 0.5) / n
				var at := a.lerp(b, 0.05 + t * 0.9) + out
				var foot := lerpf(_on(a).y, _on(b).y, 0.05 + t * 0.9)
				var dye: Color = WHITE[rng.randi() % 3]
				var tall := 0.80 + rng.randf() * 0.03
				_put(parts, Vector3(0.028, tall, 0.095), dye, Vector3(at.x, foot + 0.08 + tall / 2, at.y), turn)
				_put(parts, Vector3(0.0272, 0.067, 0.067), dye, Vector3(at.x, foot + 0.08 + tall, at.y), turn * Basis(Vector3.RIGHT, PI / 4))
	for g in gates:
		_arch(root, parts, p, g, rng)
	_join(root, parts)


## Two posts and a bow over a path, with something in flower on it.
func _arch(root: Node3D, parts: Array, p: PackedVector2Array, at: float, rng: RandomNumberGenerator) -> void:
	var a := _on(Drawn.along(p, at - Drawn.GATE)[0])
	var b := _on(Drawn.along(p, at + Drawn.GATE)[0])
	var high := maxf(a.y, b.y) + 1.75
	var way := (b - a) * Vector3(1, 0, 1)
	var wide := way.length()
	way = way.normalized()
	var deep := way.cross(Vector3.UP)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-0.32, 0.32]:
		for q: Vector3 in [a, b]:
			_put(parts, Vector3(0.12, high - q.y + 0.3, 0.12), OAK[0], Vector3(q.x, (high + q.y - 0.3) / 2, q.z) + deep * side, Basis(way, Vector3.UP, way.cross(Vector3.UP)))
			_solid(root, q + deep * side - way * 0.06, q + deep * side + way * 0.06, 2.0, 0.12)
		var last := Vector3(a.x, high, a.z)
		for k in 9:
			var t := (k + 1) / 9.0
			var next := Vector3(a.x, high, a.z) + way * wide * t + Vector3(0, sin(t * PI) * 0.62, 0)
			_stick(parts, last + deep * side, next + deep * side, 0.10, 0.12, OAK[1])
			if side < 0.0 and k < 8:
				_stick(parts, next - deep * 0.40, next + deep * 0.40, 0.07, 0.06, OAK[2])
			TownKit.garland(st, last + deep * side, next + deep * side, 0.0, Vector3(0, 0.8, 0) + deep * signf(side) * 0.6, [Color("f3b6c4"), Color("fff0ea"), Color("e58ea6")], rng, 0.16)
			last = next
	for q: Vector3 in [a, b]:
		for side: float in [-1.0, 1.0]:
			TownKit.garland(st, q + deep * side * 0.34 + Vector3(0, 0.15, 0), Vector3(q.x, high, q.z) + deep * side * 0.34, 0.0, deep * side, [Color("f3b6c4"), Color("fff0ea"), Color("e58ea6")], rng, 0.10)
	_leafy(root, st)


func _leafy(root: Node3D, st: SurfaceTool) -> void:
	st.index()
	var mi := MeshInstance3D.new()
	mi.mesh = Palette.with_lods(st.commit())
	mi.material_override = _leaves
	mi.visibility_range_end = 170.0
	root.add_child(mi)


func _wall(root: Node3D, p: PackedVector2Array, gates: Array[float], rng: RandomNumberGenerator) -> void:
	var parts := []
	for span: Array in _between(Drawn.length(p), gates):
		var many := maxi(roundi((span[1] - span[0]) / 1.0), 1)
		var step: float = (span[1] - span[0]) / many
		for i in many:
			var a := _on(Drawn.along(p, span[0] + i * step)[0])
			var b := _on(Drawn.along(p, span[0] + (i + 1) * step)[0])
			var way := (b - a) * Vector3(1, 0, 1)
			var foot := Vector3(0, minf(a.y, b.y) - 0.22, 0)
			var lift := (a.y + b.y) / 2.0 - foot.y
			for row in 4:
				var lean := 0.46 - row * 0.03
				var go := way * 0.06
				CottageKit._course(parts, a * Vector3(1, 0, 1) - go + foot + Vector3(0, (lift + 0.80) * row / 4.0, 0), b * Vector3(1, 0, 1) + go + foot + Vector3(0, (lift + 0.80) * row / 4.0, 0), (lift + 0.80) / 4.0, lean, rng, 0.26, 0.55)
			var n := 3
			for k in n:                                    # and stones on edge along the top
				var at := a.lerp(b, (k + 0.5) / n)
				at.y = foot.y + lift + 0.80
				_put(parts, Vector3(way.length() / n - 0.03, 0.17 + rng.randf() * 0.07, 0.50), CottageKit.STONES[rng.randi() % 5], at + Vector3(0, 0.07, 0), Basis(way.normalized(), Vector3.UP, way.normalized().cross(Vector3.UP)) * Basis(Vector3.BACK, rng.randf_range(-0.07, 0.07)))
			_solid(root, a, b, 0.95, 0.46)
	for g in gates:
		for s: float in [-Drawn.GATE, Drawn.GATE]:
			var here := Drawn.along(p, g + s)
			var turn := Basis(Vector3.UP, atan2(here[1].x, here[1].y))
			var at := _on(here[0])
			for row in 5:
				_put(parts, Vector3(0.60 - (row % 2) * 0.03, 0.325, 0.60 - (row % 2) * 0.03), CottageKit.STONES[rng.randi() % 5], at + Vector3(0, -0.10 + row * 0.33, 0), turn)
			_put(parts, Vector3(0.74, 0.11, 0.74), CottageKit.STONES[2], at + Vector3(0, 1.44, 0), turn)
			_solid(root, at - Vector3(0.3, 0, 0), at + Vector3(0.3, 0, 0), 1.5, 0.6)
			root.add_child(ShopInteriors.lantern(at + Vector3(0, 1.495, 0), 1.1))
	_join(root, parts)


func _hedge(root: Node3D, p: PackedVector2Array, gates: Array[float], rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	for span: Array in _between(Drawn.length(p), gates):
		var many := maxi(roundi((span[1] - span[0]) / 0.5), 1)
		var step: float = (span[1] - span[0]) / many
		for i in many:
			var a := Drawn.along(p, span[0] + i * step)
			var b := Drawn.along(p, span[0] + (i + 1) * step)
			var foot_a := _on(a[0])
			var foot_b := _on(b[0])
			var side_a := Vector3(-a[1].y, 0, a[1].x)
			var side_b := Vector3(-b[1].y, 0, b[1].x)
			const ROUND := [[-0.29, 0.0], [-0.33, 0.35], [-0.31, 0.78], [-0.17, 0.99], [0.17, 0.99], [0.31, 0.78], [0.33, 0.35], [0.29, 0.0]]
			for k in ROUND.size() - 1:
				var one: Array = ROUND[k]
				var two: Array = ROUND[k + 1]
				var n: Vector3 = (side_a * (one[0] + two[0]) + Vector3(0, 0.9 if k == 3 else 0.12, 0)).normalized()
				var q := [foot_a + side_a * one[0] + Vector3(0, one[1], 0), foot_b + side_b * one[0] + Vector3(0, one[1], 0), foot_b + side_b * two[0] + Vector3(0, two[1], 0), foot_a + side_a * two[0] + Vector3(0, two[1], 0)]
				TownKit.tri(st, q[0], q[1], q[2], n, GREENS[2].darkened(0.22))
				TownKit.tri(st, q[0], q[2], q[3], n, GREENS[2].darkened(0.22))
				for l in 26 if k == 3 else 24 if k in [1, 5] else 15:
					var u := rng.randf()
					var v := rng.randf()
					var at: Vector3 = (q[0] as Vector3).lerp(q[1], u).lerp((q[3] as Vector3).lerp(q[2], u), v) - n * 0.02
					var way := (n * 0.7 + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 1.0), rng.randf_range(-1, 1))).normalized()
					TownKit.leaf(st, at, way, (n + Vector3(rng.randf_range(-0.3, 0.3), 0.4, rng.randf_range(-0.3, 0.3))).normalized(), rng.randf_range(0.13, 0.21), GREENS[rng.randi() % 4].lightened(0.05 + at.y * 0.0))
				if k in [1, 2, 3, 4, 5] and rng.randf() < 0.10:
					var at: Vector3 = (q[0] as Vector3).lerp(q[2], rng.randf()) + n * 0.09
					TownKit.flower(st, at, n, 0.07, [Color("fff4ee"), Color("f4c3cf")][rng.randi() % 2])
			if i in [0, many - 1]:                           # its ends
				var end := foot_a if i == 0 else foot_b
				var out := Vector3(a[1].x, 0, a[1].y) * (-1.0 if i == 0 else 1.0)
				for k in range(1, ROUND.size() - 1):
					TownKit.tri(st, end + side_a * ROUND[0][0], end + side_a * ROUND[k][0] + Vector3(0, ROUND[k][1], 0), end + side_a * ROUND[k + 1][0] + Vector3(0, ROUND[k + 1][1], 0), out, GREENS[2].darkened(0.22))
				for l in 90:
					var at := end + side_a * rng.randf_range(-0.28, 0.28) + Vector3(0, rng.randf_range(0.03, 0.92), 0)
					TownKit.leaf(st, at, (out + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 1.0), rng.randf_range(-1, 1))).normalized(), (out + Vector3(0, 0.4, 0)).normalized(), rng.randf_range(0.13, 0.21), GREENS[rng.randi() % 4])
			if i % 2 == 0:
				_solid(root, foot_a, _on(Drawn.along(p, minf(span[0] + (i + 2) * step, span[1]))[0]), 1.0, 0.6)
	_leafy(root, st)
	var parts := []
	for g in gates:
		_arch(root, parts, p, g, rng)
	_join(root, parts)


## One narrow blade that bends over toward its tip.
static func _blade(st: SurfaceTool, at: Vector3, way: Vector3, long: float, wide: float, dye: Color) -> void:
	var out := Vector3(way.x, 0, way.z).normalized()
	var side := out.cross(Vector3.UP) * wide / 2.0
	var n := (Vector3.UP * 0.8 - out * 0.5).normalized()
	var mid := at + way * long * 0.55
	var tip := mid + (way + out * 0.45 - Vector3(0, 0.12, 0)).normalized() * long * 0.45
	TownKit.tri(st, at - side * 0.6, at + side * 0.6, mid + side, n, dye.darkened(0.12))
	TownKit.tri(st, at - side * 0.6, mid + side, mid - side, n, dye.darkened(0.06))
	TownKit.tri(st, mid - side, mid + side, tip, n, dye.lightened(0.06))


## A bed of flowers in drifts, one kind running into the next, with room left for whatever goes through it.
func _flowers(root: Node3D, p: PackedVector2Array, wide: float, rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	var half := wide / 2.0
	var long := Drawn.length(p)
	var others := []
	for line: Dictionary in Drawn.lines.values():
		if line.kind in ["path", "pond"]:
			others.append([Drawn.points(line), line.kind, Drawn.wide(line) / 2.0 + 0.15])
	var drift := FastNoiseLite.new()
	drift.seed = rng.seed
	drift.frequency = 0.22
	var s := 0.0
	while s < long:
		s += 0.042 * 1.5 / wide
		var here := Drawn.along(p, minf(s, long))
		var off := rng.randf_range(-1.0, 1.0)
		var at: Vector2 = here[0] + Vector2(-here[1].y, here[1].x) * off * half * (0.86 + 0.14 * sin(s * 2.1))
		if others.any(func(o: Array) -> bool: return Drawn.distance(o[0], at) < (o[2] if o[1] == "path" else 0.35) or o[1] == "pond" and Geometry2D.is_point_in_polygon(at, o[0])):
			continue
		var foot := _on(at, -0.02)
		var what := posmod(floori((drift.get_noise_2d(at.x, at.y) + 1.0) * 5.0), BLOOMS.size())
		var dye: Color = BLOOMS[what][rng.randi() % 3]
		var tall := rng.randf_range(0.22, 0.36) * (1.25 if what in [0, 4] else 1.0) * (1.12 - absf(off) * 0.4)
		var green: Color = GREENS[rng.randi() % 4].lightened(0.06)
		for k in 6:
			var a := rng.randf() * TAU
			var out := Vector3(cos(a), 0, sin(a))
			_blade(st, foot + out * 0.02, (out * rng.randf_range(0.25, 0.9) + Vector3.UP).normalized(), tall * rng.randf_range(0.6, 0.95), 0.028, green)
		for k in 2 + rng.randi() % 2:
			var top := foot + Vector3(rng.randf_range(-0.09, 0.09), tall * rng.randf_range(0.85, 1.15), rng.randf_range(-0.09, 0.09))
			var side := Vector3(0.006, 0, 0.006)
			TownKit.tri(st, foot - side, foot + side, top, Vector3(0.7, 0.7, 0), green)
			if what in [0, 4]:                               # spikes of little bells
				for b in 11:
					var a := b * 2.4
					var out := Vector3(cos(a), 0.35, sin(a)).normalized()
					TownKit.leaf(st, top - Vector3(0, 0.020 * b - 0.03, 0), out, (Vector3.UP + out).normalized(), 0.040 + 0.0035 * b, dye.lightened(0.10 - 0.02 * b))
			else:
				TownKit.flower(st, top, Vector3(rng.randf_range(-0.4, 0.4), 1.0, rng.randf_range(-0.4, 0.4)).normalized(), rng.randf_range(0.065, 0.095), dye, 8 if what == 1 else 5)
	_leafy(root, st)


## Water in a hollow: stones and reeds round it, and leaves that float.
func _pond(root: Node3D, p: PackedVector2Array, level: float, rng: RandomNumberGenerator) -> void:
	var ring := p.slice(0, -1)
	var wide: Array[PackedVector2Array] = Geometry2D.offset_polygon(ring, 0.5, Geometry2D.JOIN_ROUND)
	var water := SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	water.set_normal(Vector3.UP)
	for part in wide:
		if Geometry2D.is_polygon_clockwise(part):
			continue
		var order := Geometry2D.triangulate_polygon(part)
		for i in range(0, order.size(), 3):
			var t := [part[order[i]], part[order[i + 1]], part[order[i + 2]]]
			if (t[1] - t[0]).cross(t[2] - t[0]) < 0.0:
				t.reverse()
			for q: Vector2 in t:
				water.add_vertex(Vector3(q.x, level, q.y))
	var mi := MeshInstance3D.new()
	mi.mesh = water.commit()
	mi.material_override = ShaderMaterial.new()
	mi.material_override.shader = Shade.of(WATER)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

	var parts := []
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	var long := Drawn.length(p)
	var s := 0.0
	while s < long:
		var here := Drawn.along(p, s)
		var out := Vector2(here[1].y, -here[1].x)
		if Geometry2D.is_point_in_polygon(here[0] + out * 0.2, p):
			out = -out
		var stand := sin(s * 0.9 + rng.seed) + sin(s * 0.37) * 0.6
		if stand > 0.75:                                      # reeds, in stands
			for k in 16:
				var at: Vector2 = here[0] + out * rng.randf_range(-0.5, 0.15) + here[1] * rng.randf_range(-0.25, 0.25)
				var foot := _on(at, -0.03)
				var way := Vector3(rng.randf_range(-0.22, 0.22), 1, rng.randf_range(-0.22, 0.22)).normalized()
				var tall := rng.randf_range(0.6, 1.15)
				_blade(st, foot, way, tall, 0.034, [Color("7f9a55"), Color("6c8a4c"), Color("97a862")][k % 3])
				if k % 8 == 0:
					TownKit.tube(st, foot, foot + Vector3.UP * tall, 0.007, 0.006, Color("8c9a5e"), 4)
					TownKit.tube(st, foot + Vector3.UP * tall, foot + Vector3.UP * (tall + 0.15), 0.022, 0.018, Color("7a5238"), 6)
			s += 0.32
			continue
		var r := rng.randf_range(0.16, 0.33)
		var at: Vector2 = here[0] + out * rng.randf_range(0.0, 0.16)
		var top := maxf(Island.height(at.x, at.y), level) + rng.randf_range(0.02, 0.10)
		var dye: Color = CottageKit.STONES[rng.randi() % 5]
		parts.append([TownStone.slab(r, 0.34, dye, 8, 0.2, rng.randi()), Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12)), Vector3(at.x, top - 0.34, at.y))])
		if rng.randf() < 0.35:
			var small: Vector2 = at + out * (r + 0.12)
			parts.append([TownStone.slab(r * 0.45, 0.14, dye.lightened(0.05), 7, 0.2, rng.randi()), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), _on(small, -0.06))])
		s += r * 1.7
	_join(root, parts)
	_leafy(root, st)

	var box := Rect2(p[0], Vector2.ZERO)
	for q in p:
		box = box.expand(q)
	var room := 0
	for go in 60:
		var at := box.position + Vector2(rng.randf() * box.size.x, rng.randf() * box.size.y)
		if room >= clampi(int(box.get_area() / 9.0), 1, 7):
			break
		var far := Drawn.distance(p, at)
		if far < 0.55 or far > 1.7 or not Geometry2D.is_point_in_polygon(at, p):
			continue
		room += 1
		var lily := MeshInstance3D.new()
		lily.mesh = BoatHouse.lilies(rng.randf_range(0.30, 0.48), 0.0, 2 + rng.randi() % 3)
		lily.material_override = _leaves
		lily.position = Vector3(at.x, level + 0.012, at.y)
		lily.rotation.y = rng.randf() * TAU
		lily.scale = Vector3.ONE * rng.randf_range(1.0, 1.35)
		lily.visibility_range_end = 90.0
		root.add_child(lily)
	var area := 0.0
	for i in p.size() - 1:
		area += p[i].cross(p[i + 1]) / 2.0
	if absf(area) > 18.0:                                     # room enough for ducks, and for a family where it's wide
		var ducks := PondDucks.new()
		ducks.ring = ring
		ducks.many = 2 if absf(area) < 45.0 else 5
		ducks.position.y = level
		root.add_child(ducks)


## Paints the ground bare along every stroke of earth there is, and puts the rest back as it was.
func _wear() -> void:
	var data: Terrain3DData = Island.data
	if data == null:
		return
	for at: Vector2i in _worn:
		data.set_control(Vector3(at.x, 0, at.y), _worn[at])
	var had := not _worn.is_empty()
	_worn.clear()
	var noise := FastNoiseLite.new()
	noise.frequency = 0.3
	var within := {}
	for line: Dictionary in Drawn.lines.values():
		if line.kind == "pond":                               # and there's no grass under water
			var ring := Drawn.points(line)
			for i in range(0, line.was.size() - 2, 3):
				var at := Vector2(line.was[i], line.was[i + 1])
				if Geometry2D.is_point_in_polygon(at, ring):
					within[Vector2i(at)] = 9.0
		if line.kind != "earth":
			continue
		for p in Drawn.points(line):
			for x in range(floori(p.x) - 3, floori(p.x) + 5):
				for z in range(floori(p.y) - 3, floori(p.y) + 5):
					var inside := Drawn.wide(line) / 2.0 - 0.05 + noise.get_noise_2d(x, z) * 0.7 - p.distance_to(Vector2(x, z))
					within[Vector2i(x, z)] = maxf(inside, within.get(Vector2i(x, z), -9.0) as float)
	for cell: Vector2i in within:
		var much := clampf(0.5 + within[cell] / 1.6, 0.0, 1.0)
		if much <= 0.0:
			continue
		var at := Vector3(cell.x, 0, cell.y)
		_worn[cell] = data.get_control(at)
		data.set_control_auto(at, false)
		if data.get_control_blend(at) > 0.5:
			data.set_control_base_id(at, data.get_control_overlay_id(at))
		data.set_control_overlay_id(at, Biomes.Tex.PATH)
		data.set_control_blend(at, much)
	if had or not _worn.is_empty():
		data.update_maps(Terrain3DRegion.TYPE_CONTROL)


## Ivy up a wall: from the ground to as high as she drew it, round the windows and the doors. Where the wall is
## gone it creeps over the ground.
func _ivy(root: Node3D, p: PackedVector2Array, line: Dictionary, rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	var space := get_world_3d().direct_space_state
	var eye := Vector2(line.from[0], line.from[1])
	var long := Drawn.length(p)
	var luck := FastNoiseLite.new()
	luck.seed = rng.seed
	luck.frequency = 0.5
	var s := 0.0
	var row := 0
	while s <= long:
		var here := Drawn.along(p, s)
		var side := Vector2(-here[1].y, here[1].x)
		if (eye - here[0]).dot(side) < 0.0:
			side = -side
		var out := Vector3(side.x, 0, side.y)
		var along := Vector3(here[1].x, 0, here[1].y)
		var foot := _on(here[0])
		var tall: float = line.tall * (0.80 + 0.45 * luck.get_noise_1d(s)) * clampf(0.45 + minf(s, long - s) * 0.9, 0.0, 1.0)
		var last := Vector3.INF
		var y := 0.06
		var climbs := false
		while y < tall:
			var ray := PhysicsRayQueryParameters3D.create(foot + out + Vector3(0, y, 0), foot - out + Vector3(0, y, 0), 1)
			var hit := space.intersect_ray(ray)
			y += 0.12
			var key: String = hit.collider.get_meta("piece_key", "") if not hit.is_empty() else ""
			climbs = climbs or key != ""
			if key == "" or _opens(key, hit.position) or (hit.position - foot).dot(out) < -0.2:     # not something further in
				last = Vector3.INF
				continue
			var n: Vector3 = hit.normal
			var on: Vector3 = hit.position + n * 0.025 + along * sin(y * 4.0 + s * 5.0) * 0.07
			if row % 3 == 0:
				if last != Vector3.INF and last.distance_to(on) < 0.4:
					TownKit.tri(st, last - along * 0.012, last + along * 0.012, on, n, Color("6d5240"))
				last = on
			for k in 5 if y < tall * 0.75 else 3:
				var way := (along * rng.randf_range(-1.0, 1.0) + Vector3(0, rng.randf_range(-0.9, 0.35), 0) + n * 0.30).normalized()
				TownKit.leaf(st, on + along * rng.randf_range(-0.12, 0.12) + Vector3(0, rng.randf_range(-0.08, 0.08), 0) + n * rng.randf_range(0.0, 0.05), way, (n + Vector3(rng.randf_range(-0.3, 0.3), 0.35, rng.randf_range(-0.3, 0.3))).normalized(), rng.randf_range(0.13, 0.22), GREENS[rng.randi() % 4].darkened(0.14 - 0.16 * y / tall))
			if rng.randf() < 0.025:
				TownKit.flower(st, on + n * 0.08, n, 0.055, Color("fbf4ea"))
		if not climbs:
			for k in 7:
				var at := _on(here[0] + side * rng.randf_range(-0.3, 0.4) + here[1] * rng.randf_range(-0.1, 0.1), 0.03)
				TownKit.leaf(st, at, Vector3(rng.randf_range(-1, 1), 0.3, rng.randf_range(-1, 1)).normalized(), Vector3.UP, rng.randf_range(0.11, 0.19), GREENS[rng.randi() % 4].darkened(0.1))
		s += 0.13
		row += 1
	_leafy(root, st)


## A round tower one can go up in, with a lantern on every floor.
static func tower(line: Dictionary) -> Node3D:
	var t := TowerCharm.shape(line)
	var made := t.build()
	t.leaf(made, t.doors[0])
	var top: float = t.outline[-1][0]
	TownStone.spire(made, Vector3(0, top + 0.2, 0), t.outline[-1][1] + 0.42, t.outline[-1][1] * 1.75, 16, TowerCharm.LOOKS[int(line.look)][2], 0.0, 0.34)
	for k in t.floors.size():
		var ceiling: float = (t.floors[k + 1] if k < t.floors.size() - 1 else top) - 0.45
		made.add_child(ShopInteriors.lantern(Vector3(0, ceiling - 0.42, 0), 1.2))
		var glow := OmniLight3D.new()
		glow.light_color = Color("ffd9a0")
		glow.light_energy = 0.9
		glow.omni_range = float(line.r) + 0.8
		glow.omni_attenuation = 0.8
		glow.distance_fade_enabled = true
		glow.distance_fade_begin = 22.0
		glow.distance_fade_length = 8.0
		glow.position = Vector3(0, ceiling - 0.75, 0)
		made.add_child(glow)
	made.position = Vector3(line.points[0][0], float(line.level), line.points[0][1])
	return made


## Whether this spot of a piece is a window or a door, with its frame.
static func _opens(key: String, at: Vector3) -> bool:
	var piece: Dictionary = Structures.pieces.get(key, {})
	var type := String(piece.get("type", ""))
	if not type.begins_with("wall_"):
		return false
	var here := Structures.piece_transform(key, int(piece.dir)).affine_inverse() * at
	var half: float = {"wall_window_wide": 1.3, "wall_door_double": 1.0}.get(type, 0.7) + 0.16
	return absf(here.x) < half and here.y < 2.6 and (here.y > 0.82 or type.begins_with("wall_door"))
