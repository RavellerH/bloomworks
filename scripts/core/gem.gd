class_name Gem
## Crystals, for wherever one grows: six uneven sides, a point off its middle, and a stone's own inside
## (gem.gdshader). A handful of shapes, shared by all of them.

const SHAPES := 5

static var _meshes := {}
static var _paints := {}


static func paint(tint: Color, glow := 0.6) -> ShaderMaterial:
	var key := "%s_%.2f" % [tint.to_html(false), glow]
	if not _paints.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://scripts/core/gem.gdshader")
		mat.set_shader_parameter("tint", tint)
		mat.set_shader_parameter("glow", glow)
		_paints[key] = mat
	return _paints[key]


## One crystal, as wide and as tall as that, about its own middle. `double` has a point below as well.
static func shard(wide: float, tall: float, tint: Color, shape := 0, glow := 0.6, double := false) -> MeshInstance3D:
	var it := MeshInstance3D.new()
	it.mesh = mesh(shape, double)
	it.scale = Vector3(wide, tall, wide)
	it.material_override = paint(tint, glow)
	return it


## A metre across and a metre tall, about its middle; or standing on the ground, two metres across (`rooted`).
static func mesh(shape: int, double := false, rooted := false) -> ArrayMesh:
	var key := [shape % SHAPES, double, rooted]
	if _meshes.has(key):
		return _meshes[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 71 + shape % SHAPES
	var rings: Array = [[], [], []]
	var low := 0.30 if double else 0.0
	for i in 6:
		var a := TAU * i / 6.0 + rng.randf_range(-0.17, 0.17)
		var out := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.80, 1.0)
		rings[0].append(out * (0.90 if double else 0.84) + Vector3.UP * low * rng.randf_range(0.75, 1.2))
		rings[1].append(out + Vector3.UP * lerpf(low, 0.62, 0.35))
		rings[2].append(out * 0.90 + Vector3.UP * rng.randf_range(0.60, 0.80))
	var tip := Vector3(rng.randf_range(-0.24, 0.24), 1.0, rng.randf_range(-0.24, 0.24))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var j := (i + 1) % 6
		var tone := rng.randf()
		for k in 2:   # the seams across a side are no edges
			_face(st, [rings[k][i], rings[k][j], rings[k + 1][j]], [Vector3(1, 1, 1), Vector3(0, 1, 1), Vector3(0, 1, 1)], tone, rooted)
			_face(st, [rings[k][i], rings[k + 1][j], rings[k + 1][i]], [Vector3(0, 1, 1), Vector3(1, 1, 1), Vector3(0, 1, 1)], tone, rooted)
		_face(st, [rings[2][i], rings[2][j], tip], [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)], rng.randf(), rooted)
		if double:
			_face(st, [rings[0][j], rings[0][i], Vector3(-tip.x, 0, -tip.z) * 0.6], [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)], rng.randf(), rooted)
	_meshes[key] = st.commit()
	return _meshes[key]


## Corners, and how far each is from the edges that show: r, g and b are nought along one of them each.
static func _face(st: SurfaceTool, corners: Array, edges: Array, tone: float, rooted: bool) -> void:
	var normal: Vector3 = (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
	var flip := normal.dot((corners[0] + corners[1] + corners[2]) / 3.0 - Vector3(0, 0.45, 0)) < 0.0
	if flip:
		normal = -normal
	for n: int in ([0, 2, 1] if flip else [0, 1, 2]):
		var p: Vector3 = corners[n]
		st.set_normal(normal)
		st.set_color(Color(edges[n].x, edges[n].y, edges[n].z, tone))
		st.set_uv(Vector2(0, p.y))
		st.add_vertex(p if rooted else Vector3(p.x * 0.5, p.y - 0.5, p.z * 0.5))
