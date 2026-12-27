class_name PondDucks
extends Node3D
## Ducks on a pond of hers: they paddle about, turn round before the edge, rest, and look under the water now and then.

const DRAKE := {"head": Color("2f5e4c"), "neck": Color("e9e4d8"), "breast": Color("7a4a38"), "body": Color("b9b2a6"), "back": Color("8a7a6a"), "tail": Color("3a3634"), "bill": Color("d9b04a")}
const DUCK := {"head": Color("8d6f52"), "neck": Color("967859"), "breast": Color("a07f5e"), "body": Color("97775a"), "back": Color("6f563f"), "tail": Color("7d634a"), "bill": Color("c98a4a")}

static var _made := {}

var ring := PackedVector2Array()
var many := 2
var _all := []
var _t := 0.0


func _ready() -> void:
	var middle := Vector2.ZERO
	for p in ring:
		middle += p / ring.size()
	for k in many:
		var mi := MeshInstance3D.new()
		mi.mesh = _mesh(k % 2 == 1)
		mi.scale = Vector3.ONE * (1.0 if k < 2 else 0.5)
		mi.visibility_range_end = 70.0
		add_child(mi)
		var at := middle + Vector2.from_angle(k * 2.4) * 0.5
		_all.append({"node": mi, "at": at, "way": k * 2.0, "to": k * 2.0, "wait": k * 1.7, "speed": 0.0, "dips": 0.0})
	_process(0.0)


func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if delta > 0.0 and eye and eye.global_position.distance_squared_to(_all[0].node.global_position) > 5000.0:
		return
	_t += delta
	for k in _all.size():
		var d: Dictionary = _all[k]
		d.wait -= delta
		if d.wait <= 0.0:
			d.wait = randf_range(2.0, 6.0)
			d.rest = randf() < 0.35
			d.to = d.way + randf_range(-1.3, 1.3)
			if d.rest and randf() < 0.4:
				d.dips = 2.2
		if k >= 2 and d.at.distance_to(_all[0].at) > 0.9:      # the little ones keep up with the first
			d.to = (_all[0].at - d.at).angle()
			d.rest = false
		var ahead: Vector2 = d.at + Vector2.from_angle(d.way) * 0.75
		if not Geometry2D.is_point_in_polygon(ahead, ring) or _near_edge(ahead) < 0.45:
			var inward := Vector2.ZERO
			for p in ring:
				inward += p / ring.size()
			d.to = (inward - d.at).angle()
			d.rest = false
		for other: Dictionary in _all:
			if other != d and other.at.distance_to(ahead) < 0.45:
				d.to = (d.at - other.at).angle()
		d.dips = maxf(d.dips - delta, 0.0)
		d.way = lerp_angle(d.way, d.to, minf(delta * 1.3, 1.0))
		d.speed = lerpf(d.speed, 0.0 if d.get("rest", false) else 0.34, minf(delta * 1.5, 1.0))
		var next: Vector2 = d.at + Vector2.from_angle(d.way) * d.speed * delta
		if _near_edge(next) > 0.3 or _near_edge(next) > _near_edge(d.at):
			d.at = next
		var node: MeshInstance3D = d.node
		node.position = Vector3(d.at.x, sin(_t * 2.1 + k * 2.0) * 0.006, d.at.y)
		var dip: float = sin(clampf(d.dips / 2.2, 0.0, 1.0) * PI)
		node.rotation = Vector3(0, -d.way + PI / 2.0, 0)
		node.rotate_object_local(Vector3.RIGHT, dip * 0.9 + sin(_t * 2.1 + k) * 0.02)
		node.rotate_object_local(Vector3.BACK, sin(_t * 5.0 + k) * 0.03 * d.speed / 0.34)


func _near_edge(p: Vector2) -> float:
	var out := INF
	for i in ring.size():
		out = minf(out, p.distance_to(Geometry2D.get_closest_point_to_segment(p, ring[i], ring[(i + 1) % ring.size()])))
	return out


## One duck that floats at y = 0 and looks toward +Z. The body is one skin over rings, so nothing is stuck on but the bill.
static func _mesh(drake: bool) -> ArrayMesh:
	if _made.has(drake):
		return _made[drake]
	var c: Dictionary = DRAKE if drake else DUCK
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [z, y of the middle, half as wide, half as high]
	_skin(st, [[-0.30, 0.125, 0.008, 0.008], [-0.25, 0.105, 0.045, 0.022], [-0.19, 0.075, 0.085, 0.055], [-0.10, 0.045, 0.118, 0.088], [0.0, 0.035, 0.128, 0.102], [0.10, 0.04, 0.115, 0.102], [0.17, 0.06, 0.082, 0.085], [0.21, 0.085, 0.04, 0.05], [0.225, 0.095, 0.004, 0.006]],
		func(z: float, up: float) -> Color: return c.tail if z < -0.21 else c.breast if z > 0.07 else c.back.lerp(c.body, smoothstep(0.75, 0.2, up)), false)
	# the neck and head go up, leaning forward: [y, z of the middle, half as wide, half as deep]
	_skin(st, [[0.07, 0.125, 0.052, 0.062], [0.13, 0.150, 0.040, 0.044], [0.18, 0.158, 0.034, 0.036], [0.205, 0.163, 0.036, 0.041], [0.235, 0.172, 0.042, 0.053], [0.265, 0.174, 0.040, 0.050], [0.29, 0.170, 0.026, 0.032], [0.302, 0.168, 0.004, 0.005]],
		func(y: float, _up: float) -> Color: return c.breast if y < 0.12 else c.neck if y < 0.155 else c.head, true)
	_skin(st, [[0.205, 0.240, 0.021, 0.012], [0.235, 0.236, 0.019, 0.010], [0.265, 0.232, 0.022, 0.006], [0.282, 0.231, 0.016, 0.004], [0.288, 0.231, 0.002, 0.002]], func(_z: float, _up: float) -> Color: return c.bill, false)
	for s: float in [-1.0, 1.0]:
		_skin(st, [[-0.23, 0.115, 0.004, 0.004], [-0.17, 0.10, 0.018, 0.030], [-0.06, 0.085, 0.024, 0.052], [0.05, 0.075, 0.020, 0.048], [0.10, 0.075, 0.003, 0.010]], func(z: float, _up: float) -> Color: return c.back.darkened(0.18) if z < -0.14 else Color("4f6ea6") if z < -0.075 and z > -0.13 else c.back, false, s * 0.108)
		_skin(st, [[0.186, 0.247, 0.006, 0.006], [0.194, 0.247, 0.008, 0.008], [0.202, 0.247, 0.005, 0.005]], func(_z: float, _up: float) -> Color: return Color("17130f"), false, s * 0.040)
	st.index()
	st.generate_normals()
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.62
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, mat)
	_made[drake] = mesh
	return mesh


static func _skin(st: SurfaceTool, rings: Array, dye: Callable, upright: bool, x := 0.0) -> void:
	const SIDES := 14
	var all := []
	for r: Array in rings:
		var one := []
		for k in SIDES:
			var a := TAU * k / SIDES
			var at := Vector3(x + cos(a) * r[2], r[0], r[1] + sin(a) * r[3]) if upright else Vector3(x + cos(a) * r[2], r[1] + sin(a) * r[3], r[0])
			one.append([at, dye.call(r[0], (sin(a) + 1.0) / 2.0)])
		all.append(one)
	for i in all.size() - 1:
		for k in SIDES:
			var a: Array = all[i][k]
			var b: Array = all[i][(k + 1) % SIDES]
			var c: Array = all[i + 1][(k + 1) % SIDES]
			var d: Array = all[i + 1][k]
			for v: Array in ([a, d, c, a, c, b] if not upright else [a, c, d, a, b, c]):
				st.set_color(v[1])
				st.add_vertex(v[0])
