class_name SettlerThings
extends Node3D
## What the newcomers leave about the place once they've settled: Corwin's clock with a door for everybody,
## Mirelle's two stools, Linnea's nine baskets hung on nothing, and Sunniva's table with more chairs than
## people. Each shows when its owner has told her the last of it ("settled:<id>").

var _paint: ShaderMaterial
var _left := {}                    # id -> what's there
var _look := 0.0


func _ready() -> void:
	_paint = TownGrowth._material(TownKit.PAINT)
	var d: Array = Town.door("guild")
	_leave("corwin", d[0] + d[1] * 2.0 - d[1].cross(Vector3.UP) * 5.9, atan2(d[1].x, d[1].z), _clock)
	_leave("mirelle", Vector3(-8.4, 0, -86.6), 1.2, _stools)
	_leave("linnea", Vector3(0, 0, -74.6), 0.0, _baskets)
	_leave("sunniva", Vector3(-15.0, 0, -86.6), PI / 2.0, _supper)


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.7
	var h := Town.hour()
	_paint.set_shader_parameter("night", smoothstep(17.6, 19.6, h) if h > 12.0 else 1.0 - smoothstep(5.0, 6.6, h))
	for id: String in _left:
		var there: bool = StoryState.has_flag("settled:" + id)
		if _left[id].visible != there:
			_left[id].visible = there
			for body: StaticBody3D in _left[id].find_children("*", "StaticBody3D", true, false):
				body.collision_layer = 1 if there else 0


func _leave(id: String, where: Vector3, yaw: float, draw: Callable) -> void:
	var on := Node3D.new()
	on.position = where
	on.rotation.y = yaw
	add_child(on)
	_left[id] = on
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	draw.call(st, on)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _paint
	mi.set_instance_shader_parameter("tall", 60.0)
	mi.set_instance_shader_parameter("bob", 0.6 if id == "linnea" else 0.0)
	on.add_child(mi)
	on.visible = false
	for body: StaticBody3D in on.find_children("*", "StaticBody3D", true, false):
		body.collision_layer = 0


## A clock with no numbers: a small door for everybody, and theirs open if they're in.
func _clock(st: SurfaceTool, on: Node3D) -> void:
	TownKit.kind(st, TownKit.BRASS)
	TownKit.tube(st, Vector3(0, 0, 0), Vector3(0, 1.0, 0), 0.05, 0.04, TownKit.GOLD)
	Masonry.lathe(st, Vector3.ZERO, [[0.0, 0.26], [0.05, 0.26], [0.12, 0.08], [0.2, 0.05]], TownKit.GOLD, 14)
	TownKit.ring(st, Vector3(0, 1.62, 0), 0.62, 0.05, Vector3.BACK, TownKit.GOLD, 36)
	TownKit.kind(st, TownKit.PEARL)
	TownKit.ball(st, Vector3(0, 1.62, 0), Vector3(0.60, 0.60, 0.05), Color("e6d4ee"), 24)
	for row: Array in [[0.46, 14, 0.0], [0.27, 9, 0.2]]:
		for i: int in row[1]:
			var a: float = TAU * i / row[1] + row[2]
			var at := Vector3(sin(a) * row[0], 1.62 + cos(a) * row[0], 0.055)
			TownKit.kind(st, TownKit.GLOW)
			Masonry.box(st, Transform3D(Basis(), at), Vector3(0.075, 0.11, 0.012), Color("ffcf7a"))
			TownKit.kind(st, TownKit.BRASS)
			var open := 1.9 if i % 3 != 0 else 0.0
			Masonry.box(st, Transform3D(Basis(Vector3.UP, -open), at + Vector3(-0.04, 0, 0.014)) * Transform3D(Basis(), Vector3(0.04, 0, 0)), Vector3(0.08, 0.115, 0.010), Color("b8705a"))
	TownKit.kind(st, TownKit.MATTE)
	TownKit.ball(st, Vector3(0, 2.34, 0), Vector3(0.08, 0.08, 0.12), Color("8fc4e8"), 10)
	TownKit.ball(st, Vector3(0, 2.44, 0.09), Vector3.ONE * 0.055, Color("8fc4e8"), 10)
	TownKit.tri(st, Vector3(0, 2.34, -0.08), Vector3(0.05, 2.39, -0.26), Vector3(-0.05, 2.39, -0.26), Vector3.UP, Color("6aa4d0"))
	TownKit.kind(st, TownKit.BRASS)
	TownKit.tube(st, Vector3(0, 2.44, 0.13), Vector3(0, 2.43, 0.19), 0.016, 0.002, TownKit.GOLD, 5)
	_solid(on, Vector3(0.6, 2.2, 0.5), Vector3(0, 1.1, 0))


## Two stools, and a ribbon on one of them.
func _stools(st: SurfaceTool, on: Node3D) -> void:
	for s: float in [-1.0, 1.0]:
		var at := Vector3(0.48 * s, 0, 0.0)
		TownKit.kind(st, TownKit.MATTE)
		for i in 3:
			var a := TAU * i / 3.0 + 0.4
			TownKit.tube(st, at + Vector3(cos(a) * 0.20, 0, sin(a) * 0.20), at + Vector3(cos(a) * 0.12, 0.42, sin(a) * 0.12), 0.022, 0.026, Color("8a5a48"))
		Masonry.lathe(st, at + Vector3(0, 0.42, 0), [[0.0, 0.20], [0.03, 0.22], [0.06, 0.21], [0.10, 0.12], [0.11, 0.0]], Color("d8688f") if s < 0.0 else Color("f4d9a8"), 16)
	for s: float in [-1.0, 1.0]:
		TownKit.tri(st, Vector3(-0.48, 0.38, 0.22), Vector3(-0.48 + 0.16 * s, 0.46, 0.25), Vector3(-0.48 + 0.15 * s, 0.31, 0.25), Vector3.BACK, Color("7a4fa0"))
		TownKit.tri(st, Vector3(-0.48, 0.38, 0.22), Vector3(-0.48 + 0.09 * s, 0.10, 0.27), Vector3(-0.48 + 0.02 * s, 0.12, 0.26), Vector3.BACK, Color("8f62b8"))
	_solid(on, Vector3(1.5, 0.5, 0.45), Vector3(0, 0.25, 0))


## Nine baskets, hung on nothing.
func _baskets(st: SurfaceTool, _on: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var dyes := [[Color("b69af0"), Color("d4c0ff")], [Color("ffb0cc"), Color("fff0f6")], [Color("ffe08a"), Color("fff6d8")]]
	for i in 9:
		var at := Vector3((i % 3 - 1) * 2.1 + rng.randf_range(-0.4, 0.4), 4.1 + rng.randf_range(-0.35, 0.8), (int(i / 3.0) - 1) * 2.2 + rng.randf_range(-0.4, 0.4))
		TownKit.kind(st, TownKit.MATTE)
		Masonry.lathe(st, at, [[-0.02, 0.0], [0.0, 0.10], [0.10, 0.24], [0.22, 0.30], [0.25, 0.31], [0.26, 0.26], [0.24, 0.0]], Color("b9875a"), 12)
		TownKit.kind(st, TownKit.BRASS)
		TownKit.ring(st, at + Vector3(0, 0.25, 0), 0.31, 0.018, Vector3.UP, TownKit.GOLD, 18)
		TownKit.kind(st, TownKit.MATTE)
		for k in 26:
			var a := rng.randf() * TAU
			var r := rng.randf_range(0.02, 0.27)
			var out := Vector3(cos(a), 0.0, sin(a))
			var way := (out * r * 2.4 + Vector3(0, rng.randf_range(0.2, 1.0), 0)).normalized()
			TownKit.leaf(st, at + Vector3(0, 0.24, 0) + out * r, way, (Vector3.UP + out).normalized(), rng.randf_range(0.16, 0.28), TownKit.LEAF[k % 4])
			if k % 2 == 0:
				TownKit.flower(st, at + Vector3(0, 0.36 + rng.randf() * 0.10, 0) + out * r, (Vector3.UP + out * 0.8).normalized(), rng.randf_range(0.06, 0.10), dyes[i % 3][int(k / 2.0) % 2])
		for k in 4:
			var a := TAU * k / 4.0 + rng.randf()
			var out := Vector3(cos(a), 0, sin(a))
			TownKit.garland(st, at + out * 0.30 + Vector3(0, 0.22, 0), at + out * 0.36 - Vector3(0, 0.55 + rng.randf() * 0.35, 0), 0.0, out, dyes[i % 3], rng, 0.05)


## A long table, her mother's cloth, and more chairs than there are people.
func _supper(st: SurfaceTool, on: Node3D) -> void:
	TownKit.kind(st, TownKit.MATTE)
	Masonry.box(st, Transform3D(Basis(), Vector3(0, 0.74, 0)), Vector3(3.2, 0.05, 0.92), Color("fff8f0"))
	for s: float in [-1.0, 1.0]:
		var n := Vector3(0, 0, s)
		Masonry.quad(st, Vector3(-1.6, 0.76, 0.46 * s), Vector3(1.6, 0.76, 0.46 * s), Vector3(1.6, 0.52, 0.48 * s), Vector3(-1.6, 0.52, 0.48 * s), Color("fff4ea"))
		TownKit.lace(st, Vector3(-1.6, 0.53, 0.485 * s), Vector3(1.6, 0.53, 0.485 * s), 0.14, n, Color("ffffff"))
		for i in 9:
			TownKit.flower(st, Vector3(-1.44 + 0.36 * i, 0.64, 0.482 * s), n, 0.055, [Color("d86a8a"), Color("6a8fd0"), Color("e8a84a")][i % 3])
		for x: float in [-1.45, 1.45]:
			TownKit.tube(st, Vector3(x, 0, 0.36 * s), Vector3(x, 0.74, 0.36 * s), 0.035, 0.035, Color("8a5a48"))
		for i in 4:
			var at := Vector3(-1.2 + 0.8 * i, 0, 0.86 * s)
			var dye: Color = [Color("b87a5a"), Color("8aa0c8"), Color("c890a8"), Color("8fae82")][(i + (0 if s < 0.0 else 2)) % 4]
			var dark := dye.darkened(0.2)
			Masonry.box(st, Transform3D(Basis(), at + Vector3(0, 0.44, 0)), Vector3(0.42, 0.04, 0.40), dye)
			for q: Vector2 in [Vector2(-0.18, -0.17), Vector2(0.18, -0.17), Vector2(-0.18, 0.17), Vector2(0.18, 0.17)]:
				TownKit.tube(st, at + Vector3(q.x, 0, q.y), at + Vector3(q.x, 0.44, q.y), 0.018, 0.018, dark, 6)
			for q: float in [-0.18, 0.18]:
				TownKit.tube(st, at + Vector3(q, 0.44, 0.18 * s), at + Vector3(q, 0.92, 0.22 * s), 0.018, 0.018, dark, 6)
			Masonry.box(st, Transform3D(Basis(), at + Vector3(0, 0.84, 0.215 * s)), Vector3(0.40, 0.14, 0.025), dye)
			if s > 0.0 and i == 2:
				Masonry.box(st, Transform3D(Basis(), at + Vector3(0, 0.49, 0)), Vector3(0.38, 0.07, 0.36), Color("ff9cc0"))
			Masonry.lathe(st, Vector3(at.x, 0.765, 0.28 * s), [[0.0, 0.10], [0.015, 0.13], [0.016, 0.0]], Color("c8dcf0"), 14)
	Masonry.lathe(st, Vector3(-0.5, 0.765, 0), [[0.0, 0.10], [0.10, 0.17], [0.17, 0.19], [0.18, 0.0]], Color("d08a5a"), 14)
	Masonry.lathe(st, Vector3(0.55, 0.765, 0), [[0.0, 0.07], [0.12, 0.09], [0.22, 0.05], [0.26, 0.07]], Color("8fb4d8"), 12)
	for i in 7:
		var a := i * 0.9
		TownKit.flower(st, Vector3(0.55 + 0.07 * cos(a), 1.08 + 0.03 * (i % 2), 0.07 * sin(a)), Vector3(cos(a), 1.4, sin(a)).normalized(), 0.06, [Color("ff9cc6"), Color("fff0b0"), Color("c8b0ff")][i % 3])
	TownKit.kind(st, TownKit.GLOW)
	for x: float in [-1.1, 0.05, 1.2]:
		TownKit.ball(st, Vector3(x, 0.84, 0), Vector3(0.05, 0.07, 0.05), Color("ffe0a0"), 8)
	_solid(on, Vector3(3.2, 0.9, 2.2), Vector3(0, 0.45, 0))


func _solid(on: Node3D, size: Vector3, where: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.position = where
	body.add_child(shape)
	on.add_child(body)
