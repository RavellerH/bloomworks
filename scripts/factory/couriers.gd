class_name Couriers
extends Node3D
## Draws what goes about on the ground, the water and the rails with the factory's goods: pumpkin
## carriages, lily rafts and moonrail trains, and the rails between the posts. Where each one is comes
## from Factory (its trip along its way); models from tools/blender/make_sites.py.

const MODELS := "res://assets/sites/%s.glb"
## How far to the right of the way each keeps, so that two can pass.
const KEEPS_RIGHT := {"carriage": 1.15, "raft": 1.9, "rail": 0.0}
const ROAD_CLEAR := 2.7     # metres to either side of a road where nothing tall stands
const RAIL_CLEAR := 3.4
const COUPLED := 2.32       # metres from one rail car to the next
const WHEELS := [Vector3(-0.68, 0.46, 0.85), Vector3(0.68, 0.46, 0.85), Vector3(-0.68, 0.46, -0.80), Vector3(0.68, 0.46, -0.80)]
const WATER := Island.SEA_LEVEL
## Where the witch sits on each, and where her hips are.
const SEATS := {"carriage": [Vector3(0, 0.62, 0.70), Vector3(0, 1.20, 0.68)], "raft": [Vector3(0, 0.12, 0.45), Vector3(0, 0.64, 0.42)], "rail": [Vector3(0, 0.34, -0.72), Vector3(0, 0.82, -0.76)]}

static var out_with_her := Vector2i.MAX   # the stop whose carriage the witch is driving

static var _here: Couriers
var _going: Dictionary = {}     # stop -> its carriage, raft or train
var _curves: Dictionary = {}    # [from, to] -> [the way, Curve3D]
var _rails: Dictionary = {}     # [post, post] -> its rails
var _stale := false
var _opened := 0


func _ready() -> void:
	_here = self
	Factory.machine_added.connect(func(_c: Vector2i): _stale = true)
	Factory.machine_removed.connect(func(_c: Vector2i): _stale = true)
	Factory.rails_changed.connect(func(): _stale = true)
	Factory.road_added.connect(func(): _stale = true)


static func piece(name: String) -> Node3D:
	return ShopInteriors.furnish((load(MODELS % name) as PackedScene).instantiate(), Transform3D(), 1, true)


static func vehicle(kind: String) -> Node3D:
	var root := Node3D.new()
	match kind:
		"carriage":
			root.add_child(piece("pumpkin_carriage"))
			for i in WHEELS.size():
				var wheel := piece("carriage_wheel")
				wheel.name = "Wheel%d" % i
				wheel.position = WHEELS[i]
				root.add_child(wheel)
			var pony := piece("cloud_pony")
			pony.name = "Pony"
			pony.position = Vector3(0, 0, 2.35)
			root.add_child(pony)
			_loaded(root, [Vector3(0, 0.80, -1.12)])
		"raft":
			root.add_child(piece("lily_raft"))
			_loaded(root, [Vector3(-0.1, 0.22, -0.72), Vector3(0.1, 0.22, -1.14)])
		"rail":
			for i in 3:
				var car := piece("moonrail_engine" if i == 0 else "moonrail_car")
				car.name = "Car%d" % i
				car.position.z = -COUPLED * i
				root.add_child(car)
				if i > 0:
					_loaded(car, [Vector3(0, 0.34, 0.42), Vector3(0, 0.34, -0.42)])
	return root


static func _loaded(on: Node3D, spots: Array) -> void:
	for at: Vector3 in spots:
		var load := piece("cargo_load")
		load.position = at
		load.rotation.y = at.z * 2.0
		load.add_to_group("cargo_load")
		on.add_child(load)


static func show_load(on: Node3D, full: bool) -> void:
	for node: Node3D in on.find_children("*", "Node3D", true, false):
		if node.is_in_group("cargo_load"):
			node.visible = full


## Turns the wheels and lets the pony trot, for something going `speed` metres a second.
static func liven(node: Node3D, kind: String, speed: float, delta: float) -> void:
	if kind != "carriage":
		return
	var t := Time.get_ticks_msec() * 0.001
	for i in WHEELS.size():
		node.get_node("Wheel%d" % i).rotate_object_local(Vector3.RIGHT, speed * delta / 0.46)
	var pony: Node3D = node.get_node("Pony")
	pony.position.y = 0.10 + 0.07 * sin(t * (7.0 if absf(speed) > 0.5 else 1.8))
	pony.rotation.x = 0.06 * sin(t * 7.0 + 1.0) if absf(speed) > 0.5 else 0.0


## What is under way within earshot: [[where, its stop, its kind], ...].
static func moving(ear: Vector3, reach: float) -> Array:
	var out := []
	for cell: Vector2i in _here._going if _here else {}:
		var m: Dictionary = Factory.machines.get(cell, {})
		var trip: float = m.get("trip", -1.0)
		if trip <= 0.0 or trip == 1.0 or trip == 2.0:
			continue
		var kind: String = Factory.MACHINES[m.type].courier
		var node: Node3D = _here._going[cell] if kind != "rail" else _here._going[cell].get_node("Car0")
		if node.global_position.distance_to(ear) < reach:
			out.append([node.global_position + Vector3(0, 0.6, 0), cell, kind])
	return out


func _curve(from: Vector2i, to: Vector2i) -> Curve3D:
	var there := Factory.way(from, to)
	if there.is_empty():
		return null
	var key := [from, to]
	if not _curves.has(key) or _curves[key][0] != there[0]:
		_curves[key] = [there[0], curve_of(there[0])]
	return _curves[key][1]


static func curve_of(path: PackedVector3Array) -> Curve3D:
	var curve := Curve3D.new()
	curve.bake_interval = 0.5
	for i in path.size():
		var lean := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]) / 6.0
		curve.add_point(path[i], -lean, lean)
	return curve


## A place on a way, `d` metres along it, going straight on past either end: [where, which way].
static func along(curve: Curve3D, d: float) -> Array:
	var long := curve.get_baked_length()
	var on := clampf(d, 0.0, long)
	var a := curve.sample_baked(maxf(on - 0.9, 0.0), true)
	var b := curve.sample_baked(minf(on + 0.9, long), true)
	var ahead := (b - a).normalized() if a.distance_to(b) > 0.01 else Vector3.BACK
	return [curve.sample_baked(on, true) + ahead * (d - on), ahead]


## Puts a carriage, raft or train `d` metres along a way; `back` when it is coming home.
static func set_on(node: Node3D, kind: String, curve: Curve3D, d: float, back: bool) -> void:
	if kind == "rail":
		node.global_transform = Transform3D()
		for i in 3:
			var car := along(curve, d + COUPLED * (1 - i))
			(node.get_node("Car%d" % i) as Node3D).transform = Transform3D(Basis.looking_at(-car[1]), car[0])
		return
	var at := along(curve, d)
	var ahead: Vector3 = -at[1] if back else at[1]
	var goal := Basis.looking_at(-ahead)
	node.global_position = at[0] + ahead.cross(Vector3.UP).normalized() * KEEPS_RIGHT[kind]
	if kind == "raft":
		node.global_position.y = WATER + 0.03 * sin(Time.get_ticks_msec() * 0.0017 + node.global_position.x)
	node.global_basis = node.global_basis.orthonormalized().slerp(goal, 0.14) if node.has_meta("set") else goal
	node.set_meta("set", true)


func _process(delta: float) -> void:
	if _stale:
		_stale = false
		_lay_rails()
		_open_the_way()
	for cell: Vector2i in _going.keys():
		if not Factory.machines.has(cell):
			_going[cell].queue_free()
			_going.erase(cell)
	for cell: Vector2i in Factory.machines:
		var m: Dictionary = Factory.machines[cell]
		var kind: String = Factory.MACHINES[m.type].get("courier", "broom")
		if kind == "broom":
			continue
		if not _going.has(cell):
			_going[cell] = vehicle(kind)
			add_child(_going[cell])
		var node: Node3D = _going[cell]
		var dest := Factory.link_of(cell)
		var curve := _curve(cell, dest) if dest != cell else null
		var trip: float = m.trip
		node.visible = trip >= 0.0 or not ((Factory.shares(cell) and dest < cell) or cell == out_with_her)
		show_load(node, not m.cargo.is_empty())
		if curve == null:
			node.visible = _park(node, kind, cell, m) and cell != out_with_her
			liven(node, kind, 0.0, delta)
			continue
		var long := curve.get_baked_length()
		var k := maxf(trip, 0.0)
		set_on(node, kind, curve, long * (k if k <= 1.0 else 2.0 - k), k > 1.0)
		liven(node, kind, float(Factory.MACHINES[m.type].pace) if trip > 0.0 and trip != 1.0 else 0.0, delta)


## With nowhere to go yet it stands by its stop. False when there is no place for it.
func _park(node: Node3D, kind: String, cell: Vector2i, m: Dictionary) -> bool:
	var spot := berth(kind, cell)
	if spot == Vector3.INF:
		return false
	if kind == "rail":
		var ahead := Vector3(Factory.DIRS[m.dir].x, 0, Factory.DIRS[m.dir].y)
		var on := Factory.rails_of(cell)
		if not on.is_empty():
			ahead = (Factory.rail_top(on[0]) - spot).normalized()
		set_on(node, kind, curve_of(PackedVector3Array([spot, spot + ahead * 4.0])), 0.0, false)
		return true
	var d: Vector2i = Factory.DIRS[(m.dir + 1) % 4]
	node.global_transform = Transform3D(Basis.looking_at(-Vector3(d.x, 0, d.y)), spot)
	return true


## Where something waits at a stop: on the ground in front of it, or on the nearest water.
static func berth(kind: String, cell: Vector2i) -> Vector3:
	if kind == "rail":
		return Factory.rail_top(cell)
	var c := Factory.cell_to_world(cell)
	if kind == "raft":
		return water_near(c)
	var d: Vector2i = Factory.DIRS[Factory.machines[cell].dir]
	var p := c + Vector3(d.x, 0, d.y) * 3.0
	p.y = Island.height(p.x, p.z)
	if Factory.height_of(cell) - Island.height(c.x, c.z) > 0.6:   # up on a deck
		p.y = maxf(p.y, Factory.height_of(cell))
	return p


static func water_near(c: Vector3) -> Vector3:
	for ring in range(1, 9):
		for k in 12:
			var a := k * TAU / 12.0 + ring
			var p := c + Vector3(cos(a), 0, sin(a)) * ring * 1.5
			if afloat(p):
				return Vector3(p.x, WATER, p.z)
	return Vector3.INF


## Whether there is water enough under a raft, all round.
static func afloat(p: Vector3) -> bool:
	for off: Vector2 in [Vector2.ZERO, Vector2(1.4, 0), Vector2(-1.4, 0), Vector2(0, 1.4), Vector2(0, -1.4)]:
		if Island.height(p.x + off.x, p.z + off.y) > WATER - 0.25:
			return false
	return true


## Trees and bushes make room along every road in use and under the rails, and come back when it goes.
func _open_the_way() -> void:
	var near := {}      # 4 m square -> [[place, how wide, bushes too], ...]
	var ways := []
	for road in Factory.roads:
		if road.by == "carriage" and Factory.machines.has(road.a) and Factory.machines.has(road.b):
			ways.append([road.path, ROAD_CLEAR, true])
	for key: Array in _rails:
		ways.append([_rails[key].get_meta("path"), RAIL_CLEAR, false])
	if hash(ways) == _opened:
		return
	_opened = hash(ways)
	for way: Array in ways:
		for i in way[0].size() - 1:
			for half in 2:
				var p: Vector3 = way[0][i].lerp(way[0][i + 1], half * 0.5)
				near.get_or_add(Vector2i(floori(p.x / 4.0), floori(p.z / 4.0)), []).append([Vector2(p.x, p.z), way[1], way[2]])
	for stand: MultiMeshInstance3D in get_tree().get_nodes_in_group("tall_plants"):
		var bush: bool = stand.get_meta("kind") == "bush"
		var felled: Dictionary = stand.get_meta("felled", {})
		var mm := stand.multimesh
		var box := mm.get_aabb().grow(4.0) if felled.is_empty() else AABB()
		if felled.is_empty() and not near.keys().any(func(k: Vector2i) -> bool: return box.position.x <= k.x * 4.0 + 4.0 and box.end.x >= k.x * 4.0 and box.position.z <= k.y * 4.0 + 4.0 and box.end.z >= k.y * 4.0):
			continue
		for i in mm.instance_count:
			var t: Transform3D = felled[i] if felled.has(i) else mm.get_instance_transform(i)
			var in_the_way := false
			var c := Vector2i(floori(t.origin.x / 4.0), floori(t.origin.z / 4.0))
			for dx in range(-1, 2):
				for dz in range(-1, 2):
					for spot: Array in near.get(c + Vector2i(dx, dz), []):
						if (spot[2] or not bush) and spot[0].distance_to(Vector2(t.origin.x, t.origin.z)) < spot[1]:
							in_the_way = true
			if in_the_way and not felled.has(i) and t.basis.x != Vector3.ZERO:
				felled[i] = t
				mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), t.origin))
			elif not in_the_way and felled.has(i):
				mm.set_instance_transform(i, t)
				felled.erase(i)
		stand.set_meta("felled", felled)


# ---- Rails ----

func _lay_rails() -> void:
	var wanted := {}
	for cell: Vector2i in Factory.machines:
		if Factory.machines[cell].has("rails"):
			for other in Factory.rails_of(cell):
				if cell < other and Factory.machines.has(other):
					wanted[[cell, other]] = Factory.rail_piece(cell, other)
	for key: Array in _rails.keys():
		if not wanted.has(key) or _rails[key].get_meta("path") != wanted[key]:
			_rails[key].queue_free()
			_rails.erase(key)
	for key: Array in wanted:
		if not _rails.has(key):
			_rails[key] = rail_band(wanted[key])
			_rails[key].set_meta("path", wanted[key])
			add_child(_rails[key])


## Two silver rails on sleepers, with a thread of light between them.
static func rail_band(path: PackedVector3Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var sides := []
	for i in path.size():
		sides.append((path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized().cross(Vector3.UP).normalized())
	for rail: Array in [[-0.42, 0.05, 0.09, Color("c9d2f2")], [0.42, 0.05, 0.09, Color("c9d2f2")], [0.0, 0.035, 0.03, Color("fff1b8")]]:
		for i in path.size() - 1:
			_bar(st, path[i] + sides[i] * rail[0], path[i + 1] + sides[i + 1] * rail[0], sides[i], sides[i + 1], rail[1], rail[2], rail[3])
	var gone := 0.0
	for i in range(1, path.size()):
		var step := path[i - 1].distance_to(path[i])
		var ahead := (path[i] - path[i - 1]).normalized() * 0.09
		while gone < step:
			var at := path[i - 1].lerp(path[i], gone / step) - Vector3(0, 0.07, 0)
			_bar(st, at - ahead, at + ahead, sides[i], sides[i], 0.60, 0.07, Color("8a5f42"))
			gone += 0.78
		gone -= step
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Palette.vertex_paint()
	return mi


## A bar from a to b, `w` to either side and `h` deep, its top on the line.
static func _bar(st: SurfaceTool, a: Vector3, b: Vector3, side_a: Vector3, side_b: Vector3, w: float, h: float, color: Color) -> void:
	var down := Vector3(0, -h, 0)
	var ring := [a - side_a * w, a + side_a * w, a + side_a * w + down, a - side_a * w + down, b - side_b * w, b + side_b * w, b + side_b * w + down, b - side_b * w + down]
	st.set_color(color)
	for f: Array in [[0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0], [0, 1, 2, 3], [5, 4, 7, 6]]:
		for v: int in [f[0], f[1], f[2], f[0], f[2], f[3]]:
			st.add_vertex(ring[v])
