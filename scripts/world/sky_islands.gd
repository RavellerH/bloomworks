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
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.85
	for id in LIST:
		var mi := MeshInstance3D.new()
		mi.mesh = _island_mesh(id)
		mi.material_override = mat
		add_child(mi)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = mi.mesh.create_trimesh_shape()
		body.add_child(shape)
		add_child(body)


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
