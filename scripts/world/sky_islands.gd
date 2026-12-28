class_name SkyIslands
extends Node3D
## Floating islands: grassy domed tops on long rocky roots. `top()` is the walkable height, shared
## by the mesh, building and resource patches.

## id: centre (x, z), top height, radius, what grows there.
const LIST := {
	"sky_gate": {"center": Vector2(140, -410), "y": 70.0, "radius": 20.0, "resource": "aether_mote"},
	"sky_cotton": {"center": Vector2(230, -380), "y": 95.0, "radius": 15.0, "resource": "cloudcotton"},
	"sky_star": {"center": Vector2(320, -345), "y": 120.0, "radius": 17.5, "resource": "star_ore"},
	"sky_mote": {"center": Vector2(375, -275), "y": 85.0, "radius": 12.5, "resource": "aether_mote"},
	"sky_west": {"center": Vector2(-335, -325), "y": 75.0, "radius": 10.0, "resource": "star_ore"},
}
const RINGS := 10
const SPOKES := 48
const ROOT_RINGS := 9
const ROUND := 132             # and as it is seen
const LEVELS := 26


static func _edge(id: String, a: float) -> float:
	var seed := float(hash(id) % 100) * 0.1
	return LIST[id].radius * (1.0 + 0.12 * sin(3.0 * a + seed) + 0.06 * sin(7.0 * a + seed * 2.0))


## Walkable height over (x, z), or NAN off every island.
static func top(x: float, z: float) -> float:
	for id in LIST:
		var off: Vector2 = Vector2(x, z) - LIST[id].center
		var t: float = off.length() / _edge(id, off.angle())
		if t <= 1.0:
			return LIST[id].y + 1.6 * (1.0 - t * t)
	return NAN


## Ground under (x, z): an island's top when there is one, else the terrain.
static func ground(x: float, z: float) -> float:
	var y := top(x, z)
	return Island.height(x, z) if is_nan(y) else y


func _ready() -> void:
	var turf := ShaderMaterial.new()
	turf.shader = load("res://scripts/world/sky_turf.gdshader")
	turf.set_shader_parameter("ground_map", load("res://assets/textures/ground.png"))
	for id: String in LIST:
		var own := turf
		if id == "sky_west":        # eleven years of one person going to and fro
			own = turf.duplicate()
			own.set_shader_parameter("camp", Vector4(LIST[id].center.x - 3.6, LIST[id].center.y + 0.7, 4.3, 0.72))
		_show(_top_mesh(id), own)
		_show(_rock_mesh(id), Rock.paint(0.10, 1.7, 0.55))
		var green := _show(_hanging(id), TreeKit.material("leaf", 0.004, false))
		green.position = _middle(id)          # leaves sway by how high they are above their own middle
		green.visibility_range_end = 420.0
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = _island_mesh(id).create_trimesh_shape()
		body.add_child(shape)
		add_child(body)


func _middle(id: String) -> Vector3:
	return Vector3(LIST[id].center.x, LIST[id].y, LIST[id].center.y)


func _show(mesh: Mesh, paint: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = paint
	add_child(mi)
	return mi


## The meadow, over the edge and a little way under: the sod hangs there. COLOR.r is how far out.
func _top_mesh(id: String) -> ArrayMesh:
	var c: Vector2 = LIST[id].center
	var rows := []
	for i in 19:
		var row := []
		for j in ROUND:
			var a := TAU * j / ROUND
			var out := _edge(id, a)
			var ragged := 0.5 + 0.5 * sin(a * 31.0) * sin(a * 47.0 + 1.0)
			var t := minf(i / 15.0, 1.0) * 0.999
			var p := c + Vector2.from_angle(a) * out * t
			var y := top(p.x, p.y)
			if i > 15:
				var under := i - 15
				p = c + Vector2.from_angle(a) * (out + [0.0, 0.22, 0.26, -0.10][under])
				y = LIST[id].y - [0.0, 0.16, 0.50, 0.75][under] * (0.7 + 0.8 * ragged)
			row.append([Vector3(p.x, y, p.y), Color(t if i <= 15 else [0.0, 0.90, 0.97, 1.0][i - 15], 0, 0)])
		rows.append(row)
	return _skin(rows, true)


## The rock under it: ribs and clefts, ledges, and what hangs lower than the rest.
func _rock_mesh(id: String) -> ArrayMesh:
	var c: Vector2 = LIST[id].center
	var r: float = LIST[id].radius
	var noise := FastNoiseLite.new()
	noise.seed = hash(id)
	noise.frequency = 0.085
	noise.fractal_octaves = 4
	var depth := r * 1.45
	var lean := Vector2.from_angle(float(hash(id) % 628) * 0.01) * r * 0.10
	var warm := Color("a08d86")
	var cool := Color("77718c")
	var deep := Color("56506c")
	var rows := []
	for i in LEVELS + 1:
		var s := float(i) / LEVELS
		var row := []
		for j in ROUND:
			var a := TAU * j / ROUND
			var way := Vector2.from_angle(a)
			var here := Vector3(way.x * r, -s * depth * 0.62, way.y * r)
			var rib := 1.0 - absf(noise.get_noise_3d(here.x * 1.5, here.y * 0.28, here.z * 1.5)) * 3.2          # sharp outside, cleft between
			var crag := noise.get_noise_3dv(here * 2.1 + Vector3(40, 0, 0))
			var step := s * 7.0 + noise.get_noise_2d(way.x * r * 0.6, way.y * r * 0.6) * 2.0
			var ledge := smoothstep(0.0, 0.35, step - floorf(step)) - 0.6
			var grown := smoothstep(0.0, 0.14, s)
			var reach := (_edge(id, a) - 0.25) * pow(1.0 - s, 0.68) * (1.0 + grown * (rib * 0.17 - 0.08 + crag * 0.16 + ledge * 0.055))
			var hang := depth * pow(s, 1.12) * (1.0 + 0.13 * sin(a * 3.0 + r) + 0.20 * crag)
			var p := c + way * maxf(reach, 0.0) + lean * s * s
			var layer := 0.5 + 0.5 * sin(s * 23.0 + noise.get_noise_2d(way.x * r, way.y * r) * 6.0)
			var dye := cool.lerp(warm, layer * 0.75).lerp(deep, smoothstep(0.35, 1.0, s) * 0.75).darkened(clampf(0.30 - rib * 0.30, 0.0, 0.35))
			dye = Color("6f8450").lerp(dye, smoothstep(0.0, 0.17, s + crag * 0.20 + ledge * 0.03))          # moss runs down from the edge
			row.append([Vector3(p.x, LIST[id].y - 0.45 - hang, p.y), dye])
		rows.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_faces(st, rows)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id) + 3
	for k in int(r * 0.7):          # needles of it, and crumbs that go along
		var a := k * 2.4 + rng.randf()
		var far := rng.randf_range(0.16, 0.46) * r
		var low: float = LIST[id].y - depth * pow(1.0 - pow(far / r, 1.47), 1.12) * 0.72
		var tall := rng.randf_range(0.16, 0.30) * r
		Rock.add(st, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.12, 0.12), rng.randf() * TAU, rng.randf_range(-0.12, 0.12))).scaled(Vector3(tall * 0.26, tall, tall * 0.26)), Vector3(c.x + cos(a) * far, low, c.y + sin(a) * far)), Rock.cuts(k + 5, 15), cool.lerp(deep, rng.randf()), 7)
	for k in 7:
		var a := k * 2.4 + float(hash(id) % 7)
		var far := r * rng.randf_range(0.95, 1.45)
		var size := rng.randf_range(0.035, 0.085) * r
		Rock.add(st, Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())).scaled(Vector3(size, size * 1.3, size)), Vector3(c.x + cos(a) * far, LIST[id].y - depth * rng.randf_range(0.35, 0.85), c.y + sin(a) * far)), Rock.cuts(k + 60), cool.lerp(warm, rng.randf()), 7)
	st.index()
	st.generate_normals()
	return st.commit()


## Creepers down the rock, and roots out of the sod.
func _hanging(id: String) -> ArrayMesh:
	var r: float = LIST[id].radius
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id) + 9
	var st := TreeKit.begin()
	for k in int(r * 2.6):
		var a := TAU * k / int(r * 2.6) + rng.randf_range(-0.12, 0.12)
		var way := Vector3(cos(a), 0, sin(a))
		var p := Vector3(0, -0.35, 0) + way * (_edge(id, a) + 0.12)
		var long := rng.randi_range(1, 7) if k % 3 else rng.randi_range(5, 11)
		var size := rng.randf_range(0.26, 0.46)
		for n in long:
			TreeKit.puff(st, rng, p, size * lerpf(1.0, 0.45, float(n) / long), p - way + Vector3(0, -0.6, 0), Color("466f3a").srgb_to_linear(), Color("86ab58").srgb_to_linear(), 4, Vector3(1.0, 1.15, 1.0))
			p += Vector3(rng.randf_range(-0.12, 0.12), -size * 1.1, rng.randf_range(-0.12, 0.12)) - way * (0.02 + 0.025 * n)
	return TreeKit.finish(st)


func _skin(rows: Array, smooth: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0 if smooth else -1)
	_faces(st, rows)
	st.index()
	st.generate_normals()
	return st.commit()


func _faces(st: SurfaceTool, rows: Array) -> void:
	for i in rows.size() - 1:
		for j in ROUND:
			var k := (j + 1) % ROUND
			for v: Array in [rows[i][j], rows[i + 1][j], rows[i][k], rows[i][k], rows[i + 1][j], rows[i + 1][k]]:
				st.set_color(v[1])
				st.add_vertex(v[0])


## What one stands on and bumps into: the same shape, much plainer.
func _island_mesh(id: String) -> ArrayMesh:
	var c: Vector2 = LIST[id].center
	var r: float = LIST[id].radius
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var grass := Color("5a9a38")
	var dirt := Color("7a5a3e")
	var rock := Color("7a7290")
	var deep := Color("5d5773")
	# Grid of points: top rings from the centre out, then root rings hanging down to a tip.
	var rows: Array = []
	for i in RINGS + 1:
		var t := float(i) / RINGS
		var row := []
		for j in SPOKES:
			var a := TAU * j / SPOKES
			var p := c + Vector2.from_angle(a) * _edge(id, a) * t * 0.999
			row.append([Vector3(p.x, top(p.x, p.y), p.y), grass.lerp(dirt, smoothstep(0.9, 1.0, t))])
		rows.append(row)
	var lip := []
	for j in SPOKES:
		var a := TAU * j / SPOKES
		var p := c + Vector2.from_angle(a) * _edge(id, a) * 1.03
		lip.append([Vector3(p.x, LIST[id].y - 0.6, p.y), dirt])
	rows.append(lip)
	var depth := r * 1.4
	for i in range(1, ROOT_RINGS + 1):
		var s := float(i) / ROOT_RINGS
		var row := []
		for j in SPOKES:
			var a := TAU * j / SPOKES
			var reach := _edge(id, a) * pow(1.0 - s, 0.75) * rng.randf_range(0.85, 1.1)
			var p := c + Vector2.from_angle(a) * reach
			row.append([Vector3(p.x, LIST[id].y - 0.6 - depth * pow(s, 1.25) * rng.randf_range(0.9, 1.1), p.y), rock.lerp(deep, s)])
		rows.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var core := Vector3(c.x, LIST[id].y - depth * 0.3, c.y)
	for i in rows.size() - 1:
		for j in SPOKES:
			var k := (j + 1) % SPOKES
			for tri in [[rows[i][j], rows[i][k], rows[i + 1][j]], [rows[i][k], rows[i + 1][k], rows[i + 1][j]]]:
				var p0: Vector3 = tri[0][0]
				var p1: Vector3 = tri[1][0]
				var p2: Vector3 = tri[2][0]
				# Godot fronts are clockwise: the face's cross product must point into the island.
				if (p1 - p0).cross(p2 - p0).dot((p0 + p1 + p2) / 3.0 - core) > 0.0:
					tri = [tri[0], tri[2], tri[1]]
				for v in tri:
					st.set_color(v[1])
					st.add_vertex(v[0])
	st.generate_normals()
	return st.commit()
