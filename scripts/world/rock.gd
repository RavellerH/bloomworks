class_name Rock
extends RefCounted
## Loose stone: lumps cut by a few flat faces, and the paint they share with the walls of the mountain.

static var _paints := {}


static func paint(size := 0.22, rough := 1.5, damp := 0.6) -> ShaderMaterial:
	var key := [size, rough, damp]
	if not _paints.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://scripts/world/rock.gdshader")
		mat.set_shader_parameter("stone_map", load("res://assets/textures/rock.png"))
		mat.set_shader_parameter("size", size)
		mat.set_shader_parameter("rough", rough)
		mat.set_shader_parameter("damp", damp)
		_paints[key] = mat
	return _paints[key]


## The faces a stone is cut by: [which way it looks, how far out it lies].
static func cuts(seed: int, count := 13) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out := []
	for i in count:
		var y := 1.0 - 2.0 * (i + 0.5) / count
		var a := i * 2.39996 + rng.randf_range(-0.5, 0.5)
		out.append([Vector3(cos(a) * sqrt(1.0 - y * y), y + rng.randf_range(-0.2, 0.2), sin(a) * sqrt(1.0 - y * y)).normalized(), rng.randf_range(0.70, 1.0)])
	return out


## How far out its skin is, that way.
static func reach(faces: Array, way: Vector3) -> float:
	var r := 1.12
	for f: Array in faces:
		var lean: float = way.dot(f[0])
		if lean > 0.05:
			r = minf(r, f[1] / lean)
	return r


## A stone about 1 m to the middle of each face.
static func add(st: SurfaceTool, at: Transform3D, faces: Array, colour: Color, rings := 12) -> void:
	var sides := rings * 2
	var on := func(i: int, k: int) -> Vector3:
		var b := i * PI / rings
		var a := k * TAU / sides
		var way := Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a))
		return at * (way * reach(faces, way))
	var rows := []
	for i in rings + 1:
		rows.append(range(sides + 1).map(func(k: int) -> Vector3: return on.call(i, k % sides)))
	for i in rings:
		for k in sides:
			for v: Vector3 in [rows[i][k], rows[i + 1][k + 1], rows[i][k + 1], rows[i][k], rows[i + 1][k], rows[i + 1][k + 1]]:
				st.set_color(colour)
				st.add_vertex(v)


static func mesh(seed: int, colour: Color, rings := 8) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	add(st, Transform3D(), cuts(seed), colour, rings)
	st.index()
	st.generate_normals()
	return st.commit()
