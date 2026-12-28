class_name FishKit
extends RefCounted
## What a fish is made of: a body turned along x with its nose at -X, thin rayed fins and two eyes. About as long as
## one metre; Fishing.KINDS says how big it really is, and what it looks like.

const SKIN := """shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 back : source_color; uniform vec3 side : source_color; uniform vec3 belly : source_color; uniform vec3 mark : source_color;
uniform int pattern = 0; uniform float glow = 0.0; uniform float fine = 34.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(hash(i), hash(i+vec2(1,0)), f.x), mix(hash(i+vec2(0,1)), hash(i+vec2(1,1)), f.x), f.y); }
instance uniform float lively = 1.0;
void vertex() { float k = smoothstep(-0.15, 0.6, VERTEX.x); VERTEX.z += sin(TIME * (3.0 + lively * 5.0) - VERTEX.x * 5.0) * 0.10 * k * k * lively; }
void fragment() {
	float up = UV.y; // 1 at the back, 0 at the belly
	vec3 c = mix(belly, side, smoothstep(0.12, 0.42, up)); c = mix(c, back, smoothstep(0.55, 0.92, up));
	vec2 q = vec2(UV.x * fine, UV.y * fine * 0.42);
	float row = floor(q.x); vec2 s = vec2(fract(q.x), fract(q.y + 0.5 * mod(row, 2.0)) - 0.5);
	float d = length(vec2(s.x * 0.9, s.y * 1.25));
	float edge = smoothstep(0.42, 0.62, d) * smoothstep(0.17, 0.24, UV.x) * smoothstep(0.96, 0.88, UV.x);
	vec3 lit = vec3(0.0);
	if (pattern == 1) { vec2 g = vec2(UV.x * 46.0, UV.y * 20.0); float h = hash(floor(g)); float star = smoothstep(0.30, 0.0, length(fract(g) - 0.5)) * step(0.86, h); lit += mark * star * 2.6 * smoothstep(0.2, 0.5, up); }
	if (pattern == 2) { float w = smoothstep(0.55, 0.1, up) * smoothstep(0.16, 0.34, UV.x) * smoothstep(0.80, 0.55, UV.x); lit += mark * w * (0.7 + 0.5 * noise(UV * 14.0)); }
	if (pattern == 3) { float n = noise(vec2(UV.x * 5.5 + 2.0, UV.y * 2.6)); float m = smoothstep(0.50, 0.56, n) * smoothstep(0.30, 0.5, up); c = mix(c, mark, m); lit += mark * m * glow; }
	if (pattern == 4) { float b = smoothstep(0.10, 0.0, abs(up - 0.52 - 0.02 * sin(UV.x * 20.0))); lit += mark * b * 0.55; }
	if (pattern == 5) { float n = noise(vec2(UV.x * 9.0, UV.y * 5.0)); c = mix(c, mark, smoothstep(0.48, 0.7, n) * 0.75 * smoothstep(0.35, 0.7, up)); }
	if (pattern == 6) { float b = smoothstep(0.35, 0.65, sin(UV.x * 40.0 + 1.5 * sin(up * 6.0)) * 0.5 + 0.5); c = mix(c, mark, b * smoothstep(0.35, 0.7, up) * 0.8); }
	if (pattern == 7) { vec2 g = vec2(UV.x * 30.0, UV.y * 13.0); float h = hash(floor(g)); c = mix(c, mark, smoothstep(0.34, 0.16, length(fract(g) - 0.5 - 0.26 * vec2(sin(h * 91.0), cos(h * 57.0))) * (0.8 + 0.7 * fract(h * 17.0))) * step(0.60, h) * smoothstep(0.34, 0.5, up) * 0.85); }
	float gill = smoothstep(0.012, 0.0, abs(length(vec2((UV.x - 0.10) * 2.1, (up - 0.48) * 0.62)) - 0.235)) * step(0.17, UV.x);
	float shimmer = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	c *= 1.0 - 0.30 * edge - 0.42 * gill;
	ALBEDO = c + shimmer * 0.22 * vec3(0.7 + 0.3 * sin(UV.x * 12.0), 0.8, 1.0);
	METALLIC = 0.18; ROUGHNESS = mix(0.30, 0.5, edge); SPECULAR = 0.65;
	EMISSION = lit + shimmer * c * 0.15;
}"""
const FIN := """shader_type spatial;
render_mode cull_disabled;
uniform vec3 dye : source_color; uniform vec3 tip : source_color; uniform float glow = 0.0; uniform float rays = 13.0;
instance uniform float lively = 1.0;
void vertex() { float k = smoothstep(-0.15, 0.6, VERTEX.x); VERTEX.z += sin(TIME * (3.0 + lively * 5.0) - VERTEX.x * 5.0) * 0.10 * k * k * lively; }
void fragment() {
	float ray = pow(0.5 + 0.5 * cos(UV.x * rays * 6.2832), 5.0);
	vec3 c = mix(dye, tip, smoothstep(0.25, 1.0, UV.y));
	ALBEDO = c * (0.82 + 0.3 * ray);
	ROUGHNESS = 0.45; SPECULAR = 0.5;
	BACKLIGHT = c * 0.6;
	EMISSION = c * glow * (0.35 + ray * 0.5);
	ALPHA = mix(0.95, 0.42, smoothstep(0.1, 1.0, UV.y)) + ray * 0.3;
}"""
static var _made := {}


## A whole fish, as long as it is in life.
static func fish(kind: String, lively := 1.0) -> MeshInstance3D:
	var about: Dictionary = Fishing.KINDS[kind]
	var key := kind
	if about.has("seasons") and about.seasons.has(Season.now()):
		key += Season.now()
	if not _made.has(key):
		var shape: Dictionary = about.shape
		if key != kind:
			var dyes: Array = about.seasons[Season.now()]
			shape = shape.duplicate(true)
			shape.skin.merge({"back": dyes[0], "side": dyes[1]}, true)
			shape.fin.merge({"dye": dyes[2], "tip": dyes[3]}, true)
		_made[key] = _make(shape)
	var mi := MeshInstance3D.new()
	mi.mesh = _made[key]
	if kind == "mossback":
		mi.add_child(_moss(about.shape))
	mi.scale = Vector3.ONE * float(Fishing.KINDS[kind].long)
	mi.set_instance_shader_parameter("lively", lively)
	return mi


## What grows on a Mossback.
static func _moss(d: Dictionary) -> MeshInstance3D:
	if not _made.has("moss"):
		var st := Happenings._begun()
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		for k in 46:
			var t := rng.randf_range(0.20, 0.60)
			var a := rng.randf_range(-0.75, 0.75)
			var h := _half(d, t)
			TownKit.ball(st, _mid(d, t) + Vector3(0, cos(a) * h * 0.97, sin(a) * h * 0.72), Vector3(1, 0.55, 1) * rng.randf_range(0.022, 0.045), [Color("6f9a4e"), Color("86ad58"), Color("5b8646")][k % 3], 8)
		var top := _mid(d, 0.36) + Vector3(0, _half(d, 0.36), 0)
		TownKit.tube(st, top, top + Vector3(0.02, 0.10, 0), 0.006, 0.005, Color("5b8646"), 5)
		TownKit.flower(st, top + Vector3(0.02, 0.105, 0), Vector3(-0.3, 0.7, 0.65).normalized(), 0.055, Color("fff4fa"))
		TownKit.leaf(st, top + Vector3(0.01, 0.04, 0), Vector3(0.8, 0.5, 0.2).normalized(), Vector3.UP, 0.07, Color("86ad58"))
		_made["moss"] = st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = _made["moss"]
	mi.material_override = TownGrowth._material(TownKit.PAINT)
	return mi


## Which way it's turned when it swims toward `way`.
static func heading(way: Vector3) -> float:
	return atan2(way.z, -way.x)


static func _paint(code: String, looks: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shade.of(code)
	for k: String in looks:
		m.set_shader_parameter(k, looks[k])
	return m


## Half as high as it is there, from nose (0) to tail (1).
static func _half(d: Dictionary, t: float) -> float:
	var h: float = d.hump
	var a := pow(sin(PI * 0.5 * clampf(t / h, 0.0, 1.0)), 0.62) if t < h else pow(cos(PI * 0.5 * clampf((t - h) / (1.0 - h), 0.0, 1.0)), 1.15)
	return maxf(a * d.tall * 0.5, d.tall * d.get("stem", 0.13) * smoothstep(0.0, 0.2, t))


static func _mid(d: Dictionary, t: float) -> Vector3:
	return Vector3((t - 0.45) * d.long, d.get("rise", 0.0) * sin(t * PI), d.bend * pow(maxf(t - 0.25, 0.0), 1.6) + d.get("wave", 0.0) * sin(t * 9.0) * t)


static func _make(d: Dictionary) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	var m := 20
	for i in n + 1:
		var t := pow(i / float(n), 1.15)
		var c := _mid(d, t)
		var h := _half(d, t)
		var way := (_mid(d, t + 0.01) - _mid(d, t - 0.01)).normalized()
		var out := way.cross(Vector3.UP).normalized()
		for k in m + 1:
			var a := TAU * k / m
			var y := cos(a)
			var x := sin(a)
			var fat: float = d.fat * lerpf(1.0, 0.72, smoothstep(0.5, 1.0, t))
			st.set_uv(Vector2(t, 0.5 + 0.5 * y))
			st.add_vertex(c + Vector3.UP * y * h * (1.0 if y > 0.0 else d.get("deep", 1.0)) + out * signf(x) * pow(absf(x), 0.86) * h * fat)
	for i in n:
		for k in m:
			var a := i * (m + 1) + k
			var b := a + m + 1
			for v in [a, a + 1, b, b, a + 1, b + 1]: st.add_index(v)
	st.generate_normals()
	st.set_material(_paint(SKIN, d.skin))
	var mesh := st.commit()
	var fins := SurfaceTool.new()
	fins.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add := func(pts: Array, w: int) -> void:
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		for r in pts.size():
			for q in w:
				s.set_uv(Vector2(q / float(w - 1), r / float(pts.size() - 1)))
				s.add_vertex(pts[r][q])
		for r in pts.size() - 1:
			for q in w - 1:
				var a: int = r * w + q
				var b: int = a + w
				for v in [a, a + 1, b, b, a + 1, b + 1]: s.add_index(v)
		s.generate_normals()
		fins.append_from(s.commit(), 0, Transform3D())
	for f in [[d.get("dorsal", []), 1.0], [d.get("anal", []), -1.0], [d.get("dorsal2", []), 1.0]]:
		if f[0].is_empty(): continue
		var rows := []
		for r in 9:
			var row := []
			var u := r / 8.0
			for q in 26:
				var v := q / 25.0
				var t := lerpf(f[0][0], f[0][1], v)
				var tall: float = f[0][2] * pow(sin(PI * clampf(v * 0.86 + 0.10, 0.0, 1.0)), 0.55) * (1.0 - 0.10 * pow(absf(sin(v * 13.0 * PI)), 2.0) * u)
				row.append(_mid(d, t) + Vector3(f[0][3] * u * tall, f[1] * (_half(d, t) * (0.94 if f[1] > 0 else 0.94 * d.get("deep", 1.0)) + u * tall), 0.05 * sin(v * 7.0 + u * 3.0) * u * tall * 3.0 * d.get("flow", 0.4)))
			rows.append(row)
		add.call(rows, 26)
	var eyes := SurfaceTool.new()
	eyes.begin(Mesh.PRIMITIVE_TRIANGLES)
	var end := _mid(d, 0.985)
	var stem := _half(d, 0.985)
	var rows := []
	var size: float = d.tail[1]
	for r in 11:
		var row := []
		var u := r / 10.0
		for q in 33:
			var v := q / 16.0 - 1.0
			var reach := size
			match d.tail[0]:
				"fork": reach *= 0.48 + 0.62 * pow(absf(v), 1.3)
				"round": reach *= 1.0 - 0.18 * v * v
				"veil": reach *= 1.25 + 0.28 * sin(v * 8.0) - 0.25 * v * v
			var a: float = v * d.tail[2]
			row.append(end + Vector3(cos(a) * reach * u, sin(a) * reach * u + v * stem * (1.0 - u) - (0.30 * size * u * u if d.tail[0] == "veil" else 0.0), d.bend * u * size * 1.6 + 0.10 * size * sin(v * 9.0 + u * 4.0) * u * d.get("flow", 0.4)))
		rows.append(row)
	add.call(rows, 33)
	for s in [-1.0, 1.0]:
		for f in [["pec", 0.27, -0.12, 0.55], ["pel", 0.46, -0.82, 0.25]]:
			var long: float = d.get(f[0], 0.0)
			if long <= 0.0: continue
			var c := _mid(d, f[1]) + Vector3(0, _half(d, f[1]) * f[2], s * _half(d, f[1]) * d.fat * (1.0 if f[0] == "pec" else 0.35))
			rows = []
			for r in 8:
				var row := []
				var u := r / 7.0
				for q in 15:
					var v := q / 14.0 - 0.5
					var a := v * 1.15 - 0.55
					row.append(c + Vector3(cos(a) * long * u * (1.0 - 0.3 * absf(v)), sin(a) * long * u + v * 0.02, s * long * u * f[3] * (1.0 - 0.3 * u)))
				rows.append(row)
			add.call(rows, 15)
		for k in 3 if d.has("whiskers") else 0:
			var root := _mid(d, 0.02) + Vector3(0.008 * k, -0.012 - 0.008 * k, s * 0.022)
			for j in 5:
				var p := root + Vector3(-0.2 - 0.25 * k, -0.35, s * 0.8) * float(d.whiskers) * (j / 5.0) + Vector3(0, -0.012 * j * j * 0.25, 0)
				eyes.append_from(_bead(0.0055 - 0.0007 * j, d.skin.side), 0, Transform3D(Basis(Vector3(2.4, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 3.4)), p))
		var et: float = d.get("eye_at", 0.095)
		var r: float = d.get("eye", 0.022) * d.long
		var at := _mid(d, et) + Vector3(0, _half(d, et) * 0.22, s * _half(d, et) * d.fat * 0.80)
		var out := Vector3(-0.38, 0.20, s).normalized()
		for e in [[r, Color("dcc88c"), Vector3.ZERO], [r * 0.70, Color("17110f"), out * r * 0.47], [r * 0.17, Color.WHITE, (out + Vector3(-0.22, 0.34, 0)).normalized() * r * 1.10]]:
			eyes.append_from(_bead(e[0], e[1]), 0, Transform3D(Basis(), at + e[2]))
	fins.set_material(_paint(FIN, d.fin))
	fins.commit(mesh)
	var wet := StandardMaterial3D.new()
	wet.vertex_color_use_as_albedo = true
	wet.vertex_color_is_srgb = true
	wet.roughness = 0.08
	eyes.set_material(wet)
	eyes.commit(mesh)
	return mesh


static func _bead(r: float, dye: Color) -> ArrayMesh:
	var ball := SphereMesh.new()
	ball.radius = r
	ball.height = r * 2.0
	ball.radial_segments = 18
	ball.rings = 10
	var arrays := ball.get_mesh_arrays()
	var dyes := PackedColorArray()
	dyes.resize(arrays[Mesh.ARRAY_VERTEX].size())
	dyes.fill(dye)
	arrays[Mesh.ARRAY_COLOR] = dyes
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
