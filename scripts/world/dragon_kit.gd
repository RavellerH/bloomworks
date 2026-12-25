class_name DragonKit
## What every dragon is made of: the hide (dragon_hide.gdshader), the eyes, crests and claws. The alpha of a
## colour says which part of the hide it is.

const BACK := Color(0.325, 0.380, 0.698, 1.0)
const SIDE := Color(0.514, 0.569, 0.847, 1.0)
const BELLY := Color(1.0, 0.914, 0.776, 0.75)
const CREST := Color(0.910, 0.541, 0.651, 0.0)
const WING := Color(0.640, 0.678, 0.941, 0.5)
const HEM := Color(0.910, 0.541, 0.651, 0.5)
const HORN := Color(1.0, 0.945, 0.824, 0.25)
const TIP := Color(0.784, 0.651, 0.565, 0.25)


static func hide(growing := false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/world/dragon_grow.gdshader" if growing else "res://scripts/world/dragon_hide.gdshader")
	return mat


## An eye that looks along `ahead`.
static func eye(radius: float, ahead: Vector3, iris: Color, slit := 1.0, wide := 0.66) -> MeshInstance3D:
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 32
	mesh.rings = 18
	ball.mesh = mesh
	ball.basis = Basis.looking_at(ahead, Vector3.UP)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/world/dragon_eye.gdshader")
	mat.set_shader_parameter("iris", iris)
	mat.set_shader_parameter("slit", slit)
	mat.set_shader_parameter("wide", wide)
	ball.material_override = mat
	return ball


## A horn, a claw or a whisker: from point to point, as thick as `thick` says at each.
static func horn(st: SurfaceTool, points: Array, thick: Array, root := HORN, tip := HORN, sides := 10) -> void:
	var rings := []
	for i in points.size():
		var c := root.lerp(tip, i / float(points.size() - 1))
		rings.append([points[i], thick[i], thick[i], c, c])
	Loft.skin(st, rings, sides, true, 0.2)


## A blade of crest on a line of her back: it stands on `at`, leans `back`, and is drawn on both sides.
static func blade(st: SurfaceTool, at: Vector3, back: Vector3, up: Vector3, tall: float, long: float, dye := CREST) -> void:
	var rows := []
	var steps := 5
	for i in steps + 1:
		var t := i / float(steps)
		var lean := back * (long * 0.75 * t * t) + up * (tall * sin(t * PI * 0.5))
		var half := long * 0.5 * (1.0 - pow(t, 1.6))
		var c := dye.lerp(dye.lightened(0.35), t)
		rows.append([[at + lean - back * half, c, Vector2(0.0, t * 2.0)], [at + lean + back * half * 0.8, c, Vector2(2.0, t * 2.0)]])
	var side := back.cross(up).normalized()
	for i in steps:
		for p: Array in [rows[i][0], rows[i][1], rows[i + 1][0], rows[i][1], rows[i + 1][1], rows[i + 1][0]]:
			st.set_normal(side)
			st.set_color(p[1])
			st.set_uv(p[2])
			st.add_vertex(p[0])


## An eye in its socket, looking along `ahead`: the lids are the hide's own colour, and look() moves them.
static func socket(radius: float, ahead: Vector3, iris: Color, skin: Color, mat: Material, slit := 1.0, wide := 0.66) -> Node3D:
	var it := eye(radius, ahead, iris, slit, wide)
	for low: bool in [false, true]:
		var lid := MeshInstance3D.new()
		lid.mesh = _lid(radius * (1.06 if low else 1.10), skin)
		lid.material_override = mat
		it.add_child(lid)
		if low:
			lid.rotation = Vector3(-0.62, 0, PI)
	look(it, 1.0)
	return it


## 1 is wide awake, 0 asleep.
static func look(it: Node3D, open: float) -> void:
	it.get_child(0).rotation.x = lerpf(-0.60, 0.88, open)


## Half a ball of hide, standing up on its rim, the rim a little thick.
static func _lid(radius: float, skin: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		for k in 24:
			for q: Vector2i in [Vector2i(i, k), Vector2i(i + 1, k), Vector2i(i, k + 1), Vector2i(i + 1, k), Vector2i(i + 1, k + 1), Vector2i(i, k + 1)]:
				var up := PI * 0.5 * q.x / 9.0
				var a := TAU * q.y / 24.0
				var n := Vector3(sin(up) * cos(a), cos(up), sin(up) * sin(a))
				st.set_normal(n)
				st.set_color(skin.darkened(0.30 * smoothstep(0.86, 1.0, q.x / 9.0)))
				st.set_uv(Vector2(q.y * 0.75, q.x * 0.62))
				st.add_vertex(n * radius * (1.0 + 0.05 * smoothstep(0.7, 1.0, q.x / 9.0)))
	st.index()
	return st.commit()


## A sail between three points, its far edge drawn in a little, like cloth on a line.
static func sail(st: SurfaceTool, root: Vector3, a: Vector3, b: Vector3, rib: int, sag := 0.35, n := 10, dye := WING, hem := HEM) -> void:
	skin_between(st, func(u: float, v: float) -> Vector3:
		var p := root.lerp(a.lerp(b, u).lerp(root, 0.16 * sin(u * PI)), v)
		p.y -= sag * sin(u * PI) * sin(v * PI * 0.8)
		return p, rib, n, dye, hem)


## The skin between two fingers: `where` says where it is, across (0 to 1) and outward (0 to 1).
static func skin_between(st: SurfaceTool, where: Callable, rib: int, n: int, dye := WING, hem := HEM) -> void:
	for i in n:
		for j in n:
			var middle: Vector3 = (where.call((j + 1.0) / n, (i + 0.5) / n) - where.call(j / float(n), (i + 0.5) / n)).cross(where.call((j + 0.5) / n, (i + 1.0) / n) - where.call((j + 0.5) / n, i / float(n)))
			for q: Vector2 in [Vector2(j, i), Vector2(j, i + 1), Vector2(j + 1, i), Vector2(j + 1, i), Vector2(j, i + 1), Vector2(j + 1, i + 1)]:
				var u := q.x / n
				var v := q.y / n
				var across: Vector3 = where.call(minf(u + 0.05, 1.0), maxf(v, 0.05)) - where.call(maxf(u - 0.05, 0.0), maxf(v, 0.05))
				var along: Vector3 = where.call(u, minf(v + 0.05, 1.0)) - where.call(u, maxf(v - 0.05, 0.0))
				var normal := across.cross(along).normalized()
				st.set_normal(-normal if normal.dot(middle) < 0.0 else normal)
				st.set_uv(Vector2(rib + u, v))
				st.set_color(dye.lerp(hem, smoothstep(0.45, 1.0, v) * 0.75))
				st.add_vertex(where.call(u, v))
