class_name CloudIsles
extends Node3D
## What Cloudmere is made of: the rock and grass of its islands, the floor of cloud, bridges of light, the
## school and everything round it, and the people. Models from tools/blender/cloud_sites.py, after the
## pictures in docs/PROMPT_KOTA_AWAN.md.

const MODELS := "res://assets/sites/%s.glb"
const SEA := preload("res://scripts/world/cloud_sea.gdshader")
const ISLES := Cloudmere.ISLES
const BRIDGES := ["terrace", "cherry", "garden", "tower"]
const SCHOOL := Vector3(1.0, 0, -13.0)
const GOLD := Color("ffd873")
const VIOLET := Color("7a5fb8")
## Where water runs off the edge, as angles.
const FALLS := {"court": [1.28, 0.95, 2.3], "terrace": [1.9, 0.75], "cherry": [1.75], "garden": [1.2], "tower": [1.4]}
const FALL := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float bright = 1.0;
float hash(float n) { return fract(sin(n * 91.7) * 4375.5); }
float strand(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(hash(i), hash(i + 1.0), f); }
void fragment() {
	float run = strand(UV.x * 14.0) * 3.0;
	float foam = strand(UV.y * 9.0 - TIME * 1.7 + run) * 0.6 + strand(UV.x * 22.0 + 7.0) * 0.4;
	ALBEDO = mix(vec3(0.62, 0.84, 0.95), vec3(1.0), smoothstep(0.35, 0.75, foam)) * bright;
	ALPHA = smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.84, UV.x) * smoothstep(1.0, 0.25, UV.y) * (0.62 + foam * 0.3);
}"""
const GLOWING := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	float edge = smoothstep(0.30, 0.5, abs(UV.x - 0.5));
	float run = 0.5 + 0.5 * sin(UV.y * 40.0 - TIME * 2.4);
	ALBEDO = mix(vec3(1.0, 0.70, 0.26), vec3(1.0, 0.86, 0.50), edge) * (0.92 + 0.14 * run);
	ALPHA = 0.62 + 0.3 * edge + 0.08 * run;
}"""

var anims: AnimationLibrary
var own: Node3D                  # her broom, till she takes it
var _tone: ShaderMaterial
var _loose: ShaderMaterial
var _water := _paint(FALL)
var _panes := StandardMaterial3D.new()
var _lamps: Array[OmniLight3D] = []
var _hoops: Array[Node3D] = []
var _anims: Array[AnimationPlayer] = []
var _riders: Node3D
var _far := Academy.new()


func _ready() -> void:
	_sea()
	for id: String in ISLES:
		_isle(ISLES[id][0], ISLES[id][1], ISLES[id][2], id)
	for i in 9:   # crumbs, with flowers on them
		var a := i * 2.4 + 0.5
		var far := 74.0 + 17.0 * (i % 4)
		var at := Vector3(cos(a) * far, -16.0 + 7.0 * ((i * 5) % 6), sin(a) * far)
		if Geometry3D.get_closest_point_to_segment(at, ISLES.terrace[0], Cloudmere.ring_at(4)).distance_to(at) > 16.0:
			_isle(at, 2.2 + 0.7 * (i % 3), 20 + i, "")
	_bridges()
	_school()
	_court()
	_terrace()
	_corners()
	Solid.each(self, _lawn)
	_people()
	_puffs()
	add_child(_far)
	tint()


## How high one stands over a point: on the nearest of the isles.
func _lawn(x: float, z: float) -> float:
	var y := 0.0
	var near := INF
	for isle: Array in ISLES.values():
		var off := Vector2(x - isle[0].x, z - isle[0].z).length() - float(isle[1])
		if off < near:
			near = off
			y = isle[0].y
	return y


func _process(delta: float) -> void:
	_riders.rotation.y -= delta * 0.13


func show_up(on: bool) -> void:
	if visible == on:
		return
	visible = on
	set_process(on)
	for anim in _anims:
		anim.active = on


## The rings from `next` on, and whether her broom still hangs there.
func show_hoops(next: int, broom: bool) -> void:
	for i in _hoops.size():
		_hoops[i].visible = i >= next
		_hoops[i].scale = Vector3.ONE * (1.0 if i == next else 0.82)
	own.visible = broom


func head_talks(on: bool) -> void:
	_anims[0].play(&"ual/Idle_Talking" if on else &"ual/Idle", 0.35)


## The clouds keep the colours of the hour (as DayNightEnvironment has them), and at night the windows are lit.
func tint() -> void:
	var height := sin((Town.hour() - 6.0) / 24.0 * TAU)
	var day := smoothstep(-0.12, 0.25, height)
	var low := pow(1.0 - absf(height), 5.0) * smoothstep(-0.2, 0.05, height)
	_tone.set_shader_parameter("light", Color("5b6aa0").lerp(Color("f0dccb"), day).lerp(Color("f2b88e"), low * 0.7))
	_tone.set_shader_parameter("shade", Color("222b52").lerp(Color("a59ccb"), day).lerp(Color("8a6496"), low * 0.6))
	_tone.set_shader_parameter("blush", Color("3b4076").lerp(Color("e8a9a8"), day).lerp(Color("e88474"), low * 0.7))
	_tone.set_shader_parameter("horizon", Color("2d3b60").lerp(Color("c3d3e6"), day).lerp(Color("e6a890"), low * 0.6))
	_far.tint(Color("2d3b60").lerp(Color("c3d3e6"), day).lerp(Color("e6a890"), low * 0.6), day)
	_loose.set_shader_parameter("light", Color("5f6da4").lerp(Color("f0dfd4"), day).lerp(Color("f2c0a0"), low * 0.6))
	_loose.set_shader_parameter("shade", Color("333d6a").lerp(Color("c4aecb"), day).lerp(Color("a87898"), low * 0.6))
	_water.set_shader_parameter("bright", lerpf(0.34, 1.0, day))
	_panes.albedo_color = Color(2.3, 1.25, 0.42).lerp(Color(0.95, 0.95, 0.95), day)
	for lamp in _lamps:
		lamp.light_energy = 1.7 * (1.0 - day)
		lamp.visible = day < 0.97


func _stand(model: String, at: Vector3, yaw := 0.0, size := 1.0) -> Node3D:
	var node := ShopInteriors.furnish((load(MODELS % model) as PackedScene).instantiate(), Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at), 1, true)
	add_child(node)
	return node


## Something solid; with a `tag` she can use it (see Cloudmere.use).
func _wall(size: Vector3, at: Vector3, yaw := 0.0, tag := "") -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	body.rotation.y = yaw
	if tag != "":
		body.collision_layer = 3
		body.set_meta("cloud", tag)
	add_child(body)


func _drum(r: float, high: float, at: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = r
	shape.shape.height = high
	body.add_child(shape)
	body.position = at + Vector3(0, high / 2.0, 0)
	add_child(body)


func _show(mesh: Mesh, paint: Material, at := Vector3.ZERO, shadow := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.position = at
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


static func _paint(code: String) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = Shade.of(code)
	return paint


# ---- clouds ----

func _sea() -> void:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.frequency = 0.03
	noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	var picture := noise.get_seamless_image(256, 256, true)
	picture.generate_mipmaps()
	_tone = ShaderMaterial.new()
	_tone.shader = SEA
	_tone.set_shader_parameter("bumps", ImageTexture.create_from_image(picture))
	var w := Cloudmere.way()
	var middle: Vector3 = ISLES.terrace[0] + w * 88.0
	_tone.set_shader_parameter("gap", Vector4(middle.x, middle.z, 58.0, 27.0))
	_tone.set_shader_parameter("gap_way", Vector2(w.x, w.z))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spokes := 200
	var rings := 105
	for i in rings + 1:
		var t := float(i) / rings
		var r := 230.0 * t + 2300.0 * pow(t, 5.0)
		for j in spokes:
			st.add_vertex(Vector3(cos(TAU * j / spokes) * r, 0, sin(TAU * j / spokes) * r))
	for i in rings:
		for j in spokes:
			var k := (j + 1) % spokes
			for v: int in [i * spokes + j, i * spokes + k, (i + 1) * spokes + j, i * spokes + k, (i + 1) * spokes + k, (i + 1) * spokes + j]:
				st.add_index(v)
	var sea := _show(st.commit(), _tone, Vector3(0, Cloudmere.CLOUDS - 18.0, 0))
	sea.custom_aabb = AABB(Vector3(-2600, -20, -2600), Vector3(5200, 50, 5200))


## Loose cloud: round the roots of the islands, and here and there on the floor.
func _puffs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var puffs := []
	for id: String in ISLES:
		var isle: Array = ISLES[id]
		for k in 5:
			var a := TAU * k / 5.0 + rng.randf()
			var w := rng.randf_range(26, 40)
			puffs.append([isle[0] + Vector3(cos(a), 0, sin(a)) * isle[1] * rng.randf_range(0.7, 1.3) - Vector3(0, rng.randf_range(24, 34), 0), Vector2(w, w * 0.42), 0.75])
	for k in 34:
		var a := rng.randf() * TAU
		var far := rng.randf_range(110, 330)
		var w := rng.randf_range(50, 110)
		puffs.append([Vector3(cos(a) * far, Cloudmere.CLOUDS + rng.randf_range(4, 18), sin(a) * far), Vector2(w, w * 0.36), 0.8])
	_loose = ShaderMaterial.new()
	_loose.shader = Mist.SHADER
	var quad := QuadMesh.new()
	quad.material = _loose
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = puffs.size()
	for i in puffs.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(puffs[i][1].x, puffs[i][1].y, 1.0)), puffs[i][0]))
		mm.set_instance_custom_data(i, Color(rng.randf(), puffs[i][2], 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-400, -80, -400), Vector3(800, 120, 800))
	add_child(node)


# ---- islands ----

static func _edge(r: float, seed: float, a: float) -> float:
	return r * (1.0 + 0.035 * sin(3.0 * a + seed) + 0.025 * sin(7.0 * a + seed * 2.0))


## Crowns are drawn in plain light, not as the picker shows it.
static func _leaf(html: String) -> Color:
	return Color(html).srgb_to_linear()


static func _near(d: float) -> float:
	return smoothstep(0.9, 0.2, d)


## How much a spot on an island is paved, 0 to 1; `p` is from its middle.
static func _paved(p: Vector2, id: String) -> float:
	if id == "":
		return 0.0
	var heart := Vector2(0, 11)
	if id == "court":
		var best := _near(p.distance_to(heart) - 11.4)
		if p.y > -10.0 and p.y < 2.0:
			best = maxf(best, _near(absf(p.x - 1.0) - 6.5))
		for other: String in BRIDGES:
			var o := Vector2(ISLES[other][0].x, ISLES[other][0].z)
			best = maxf(best, _near(p.distance_to(Geometry2D.get_closest_point_to_segment(p, heart, o)) - 1.5))
		return best
	var middle := Vector2(ISLES[id][0].x, ISLES[id][0].z)
	var path := _near(p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2.ZERO, (heart - middle).normalized() * ISLES[id][1])) - 1.5)
	if id == "cherry":
		return maxf(path * float(p.length() > 5.0), _near(absf(p.length() - 5.2) - 0.9))
	return maxf(path, _near(p.length() - {"terrace": 9.6, "garden": 7.2, "tower": 5.4}[id]))


## Grass on top, and rock hanging down to a point.
func _isle(at: Vector3, r: float, seed: int, id: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var small := id == ""
	var spokes := 22 if small else 108
	var rows := []
	var tops := 3 if small else int(r / 0.62)
	for i in tops + 1:
		var t := float(i) / tops
		var row := []
		for j in spokes:
			var a := TAU * j / spokes
			var p := Vector2.from_angle(a) * _edge(r, seed, a) * t
			var grass := Color("6fa84c").lerp(Color("93bd5a"), 0.5 + 0.5 * sin(p.x * 0.7 + seed) * cos(p.y * 0.6)).lerp(Color("5f9a48"), smoothstep(0.88, 1.0, t)).darkened(0.2)
			row.append([Vector3(p.x, 0.0, p.y), grass.lerp(Color("cfbbae").lerp(Color("bda7a2"), 0.5 + 0.5 * sin(p.x * 1.9) * sin(p.y * 2.3)), _paved(p, id))])
		rows.append(row)
	var depth := r * (1.9 if small else 1.55)
	var levels := 5 if small else 13
	for i in range(1, levels + 1):
		var s := float(i) / levels
		var row := []
		for j in spokes:
			var a := TAU * j / spokes
			var crag := 0.10 * sin(a * 9.0 + seed + s * 3.0) + 0.07 * sin(a * 17.0 - s * 6.0) + rng.randf_range(-0.03, 0.03)
			var ledge := 0.05 * sin(s * 21.0 + sin(a * 4.0) * 2.0)
			var reach := _edge(r, seed, a) * (pow(1.0 - s, 0.62) * (1.0 + (crag + ledge) * smoothstep(0.0, 0.25, s)) + 0.015)
			var hang := depth * pow(s, 1.15) * (1.0 + 0.10 * sin(a * 3.0 + seed)) + (0.4 if i == 1 else 0.0)
			var rock := Color("d9c4b8").lerp(Color("a18c9c"), smoothstep(0.05, 0.95, s)).lerp(Color("c9a79c"), 0.4 + 0.4 * sin(s * 26.0 + a * 2.0)).darkened(0.16 if crag < -0.05 else 0.0)
			row.append([Vector3(cos(a) * reach, -hang, sin(a) * reach), Color("6d9a4c").lerp(rock, smoothstep(-0.02, 0.11, s + rng.randf_range(-0.05, 0.05)))])
		rows.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows.size() - 1:
		st.set_smooth_group(0 if i < tops else -1)
		for j in spokes:
			var k := (j + 1) % spokes
			for v: Array in [rows[i][j], rows[i + 1][j], rows[i][k], rows[i][k], rows[i + 1][j], rows[i + 1][k]]:
				st.set_color(v[1])
				st.add_vertex(v[0])
	st.generate_normals()
	var node := _show(st.commit(), Palette.vertex_paint(), at, true)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = node.mesh.create_trimesh_shape()
	body.add_child(shape)
	body.position = at
	add_child(body)
	_green(at, r, seed, id)
	if not small:
		_falls(at, r, seed, id)


## Bushes along the rim, creepers down the rock, and flowers.
func _green(at: Vector3, r: float, seed: int, id: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed + 50
	var st := TreeKit.begin()
	var n := int(r * (3.8 if id != "" else 3.0))
	for i in n:
		var a := TAU * i / n + rng.randf_range(-0.1, 0.1)
		var hang := rng.randf_range(0.0, 1.0)
		var p := Vector3(cos(a), 0, sin(a)) * _edge(r, seed, a) * (1.0 - hang * 0.03) - Vector3(0, 0.2 + hang * hang * r * 0.26, 0)
		if hang < 0.45 and _paved(Vector2(p.x, p.z) * 0.96, id) > 0.1:
			continue
		TreeKit.puff(st, rng, p, rng.randf_range(0.45, 0.95) * (1.0 if id != "" else 0.7), p - Vector3(0, 1, 0), _leaf("4f8a48"), _leaf("8cbf58"), 7, Vector3(1.1, 0.85, 1.1))
	if id == "":
		TreeKit.puff(st, rng, Vector3(0, 0.35, 0), r * 0.62, Vector3(0, -0.5, 0), _leaf("5a9450"), _leaf("86b964"), 10, Vector3(1, 0.55, 1))
	_show(TreeKit.finish(st), TreeKit.material("leaf", 0.004, false), at, true)
	if id in ["", "garden"]:
		st = TreeKit.begin()
		for i in 6:
			var p := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (r * 0.42 if id == "" else 9.4) + Vector3(0, 0.75 if id == "" else 0.4, 0)
			TreeKit.puff(st, rng, p, 0.7, p - Vector3(0, 1, 0), _leaf("9474de"), _leaf("d9c6ff"), 9, Vector3(1, 0.75, 1))
		_show(TreeKit.finish(st), TreeKit.material("blossom", 0.004, false), at)


func _falls(at: Vector3, r: float, seed: int, id: String) -> void:
	for a: float in FALLS[id]:
		var wide := 2.6 if id == "court" else 1.9
		var out := Vector3(cos(a), 0, sin(a))
		var side := out.cross(Vector3.UP)
		var long := minf(at.y - Cloudmere.CLOUDS, r * 1.6 + 12.0)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 13:
			var t := k / 12.0
			var p := out * (_edge(r, seed, a) - 1.0 + 2.2 * minf(t * 6.0, 1.0) + t * 0.8) + Vector3(0, 0.06 - maxf(t - 0.10, 0.0) * long, 0)
			for s: float in [0.0, 1.0]:
				st.set_uv(Vector2(s, t))
				st.add_vertex(p + side * (s - 0.5) * wide * (1.0 + t * 0.35))
		for k in 12:
			for v: int in [k * 2, k * 2 + 1, k * 2 + 2, k * 2 + 1, k * 2 + 3, k * 2 + 2]:
				st.add_index(v)
		_show(st.commit(), _water, at)


## Bridges of light, from the paving of the court to each of the others.
func _bridges() -> void:
	var paint := _paint(GLOWING)
	for id: String in BRIDGES:
		var b: Vector3 = ISLES[id][0]
		var flat := Vector3(b.x, 0, b.z - 11.0).normalized()
		var from := _mouth_of_court(id) - flat * 1.2
		var to := b - flat * (_edge(ISLES[id][1], ISLES[id][2], atan2(-flat.z, -flat.x)) - 1.2)
		var side := flat.cross(Vector3.UP)
		var high := from.distance_to(to) * 0.09
		var mid := func(t: float) -> Vector3: return from.lerp(to, t) + Vector3(0, sin(t * PI) * high + 0.03, 0)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var solid := PackedVector3Array()
		var rails := []
		for k in 20:
			var p: Vector3 = mid.call(k / 20.0)
			var q: Vector3 = mid.call((k + 1) / 20.0)
			var quad := [p - side * 1.35, p + side * 1.35, q + side * 1.35, q - side * 1.35]
			var uvs := [Vector2(0, k / 20.0), Vector2(1, k / 20.0), Vector2(1, (k + 1) / 20.0), Vector2(0, (k + 1) / 20.0)]
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_uv(uvs[i])
				st.add_vertex(quad[i])
				solid.append(quad[i])
			for s: float in [-1.35, 1.35]:
				for h: float in [0.45, 0.9]:
					var rail := Palette.cyl(0.035, 0.035, p.distance_to(q) * 1.03, Color("ffe6a0"), Vector3.ZERO, true)
					rail.transform = Transform3D(Basis(Quaternion(Vector3.UP, (q - p).normalized())), (p + q) / 2.0 + side * s + Vector3(0, h, 0))
					rails.append(rail)
				if k % 2 == 0:
					rails.append(Palette.cyl(0.04, 0.05, 0.95, Color("fff0bc"), p + side * s + Vector3(0, 0.47, 0), true))
				_wall(Vector3(0.12, 1.5, p.distance_to(q) * 1.1), (p + q) / 2.0 + side * s + Vector3(0, 0.7, 0), atan2(flat.x, flat.z))
		_show(st.commit(), paint)
		for rail: MeshInstance3D in rails:
			rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(rail)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = ConcavePolygonShape3D.new()
		shape.shape.backface_collision = true
		shape.shape.set_faces(solid)
		body.add_child(shape)
		add_child(body)


## Where the bridge to `id` leaves the court.
func _mouth_of_court(id: String) -> Vector3:
	var flat := Vector3(ISLES[id][0].x, 0, ISLES[id][0].z - 11.0).normalized()
	var p := Vector3(0, 0, 11)
	while p.length() < _edge(ISLES.court[1], ISLES.court[2], atan2(p.z, p.x)):
		p += flat * 0.2
	return p


## Which way the court is from another island.
func _mouth(id: String) -> float:
	return atan2(11.0 - ISLES[id][0].z, -ISLES[id][0].x)


## A balustrade round the edge, but for the angles in `skip`: [middle, half its width].
func _rails(id: String, skip: Array) -> void:
	var at: Vector3 = ISLES[id][0]
	var r: float = ISLES[id][1]
	for a: float in FALLS[id]:
		skip.append([a, 1.0 / r])
	var n := int(TAU * (r - 1.0) / 2.0)
	for i in n:
		var a := TAU * i / n
		if skip.any(func(s: Array) -> bool: return absf(angle_difference(a, s[0])) < s[1]):
			continue
		var p := at + Vector3(cos(a), 0, sin(a)) * (_edge(r, ISLES[id][2], a) - 1.0)
		var node := _stand("cloud_rail", p, -a - PI / 2.0)
		node.scale.x = TAU * (r - 1.0) / n / 2.0 * 1.03
		_wall(Vector3(2.1, 1.4, 0.4), p + Vector3(0, 0.7, 0), -a - PI / 2.0)


# ---- the school and its court ----

func _school() -> void:
	_panes.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_panes.vertex_color_use_as_albedo = true
	_panes.vertex_color_is_srgb = true
	_light_up(_stand("cloud_school", SCHOOL))
	for at: Vector3 in [Vector3(1, 3.5, -3), Vector3(-9, 4, 17), Vector3(9, 4, 17), ISLES.terrace[0] + Vector3(-6, 4, 4), ISLES.tower[0] + Vector3(-4, 4, 4)]:
		var lamp := OmniLight3D.new()
		lamp.position = at
		lamp.light_color = Color("ffc98a")
		lamp.omni_range = 13.0
		add_child(lamp)
		_lamps.append(lamp)
	for box: Array in [[Vector3(34.4, 1.2, 12.6), Vector3(-1, 0.6, -1.0)], [Vector3(9.6, 1.2, 4.0), Vector3(0, 0.6, 5.4)], [Vector3(8.4, 14, 12.6), Vector3(0, 7, 0)], [Vector3(25.6, 10, 8.4), Vector3(-1.2, 5, -1.6)],
			[Vector3(4.9, 26, 4.9), Vector3(7.0, 13, 2.9)], [Vector3(1.2, 1.6, 1.2), Vector3(4.6, 0.8, 11.3)], [Vector3(1.2, 1.6, 1.2), Vector3(-4.6, 0.8, 11.3)]]:
		_wall(box[0], SCHOOL + box[1])
	_wall(Vector3(3.2, 3.4, 0.5), SCHOOL + Vector3(0, 2.9, 7.0), 0.0, "door")
	_drum(1.9, 14.0, SCHOOL + Vector3(-14.9, 0, 2.3))
	for t: Vector3 in [Vector3(12.0, 0, 2.5), Vector3(11.9, 0, -5.5), Vector3(-14.4, 0, -5.5)]:
		_drum(1.1, 11.0, SCHOOL + t)
	var ramp := StaticBody3D.new()   # the steps, for feet
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(8.0, 0.3, 3.9)
	ramp.add_child(shape)
	ramp.position = SCHOOL + Vector3(0, 0.46, 8.95)
	ramp.rotation.x = 0.315
	add_child(ramp)


## Panes of glass that shine when it gets dark.
func _light_up(house: Node3D) -> void:
	for part: MeshInstance3D in house.find_children("Glow", "MeshInstance3D", true, false):
		part.material_override = _panes


func _court() -> void:
	_stand("cloud_court", Vector3(0, 0, 11))
	var skip := [[-PI / 2.0, 1.15]]
	for id: String in BRIDGES:
		var p := _mouth_of_court(id)
		skip.append([atan2(p.z, p.x), 0.085])
	_rails("court", skip)
	_stand("cloud_fountain", Vector3(15.5, 0, 6.5))
	_drum(2.5, 1.2, Vector3(15.5, 0, 6.5))
	var lamps := [Vector3(-10.4, 0, 18.4), Vector3(-4.0, 0, 23.2), Vector3(4.0, 0, 23.2), Vector3(10.4, 0, 18.4), Vector3(-12.5, 0, 9.5), Vector3(10.6, 0, 8.4)]
	for p: Vector3 in lamps:
		_lamp(p, atan2(-p.x, 11.0 - p.z))
	for i in 3:   # flags from lamp to lamp
		var a: Vector3 = lamps[i]
		var b: Vector3 = lamps[i + 1]
		var line := _stand("cloud_bunting", (a + b) / 2.0 + Vector3(0, 3.75, 0), atan2(a.z - b.z, b.x - a.x))
		line.scale.x = a.distance_to(b) / 6.0
	for p: Vector3 in [Vector3(-8.2, 0, -0.6), Vector3(9.8, 0, -0.4), Vector3(-15.0, 0, 10.6), Vector3(14.6, 0, 11.4), Vector3(-15.2, 0, 5.4), Vector3(19.6, 0, 1.0)]:
		_planter(p, p.x * 0.05)
	for b: Array in [[Vector3(-7.4, 0, 21.8), 2.55], [Vector3(7.4, 0, 21.8), -2.55]]:
		_bench(b[0], b[1])
	_blossom(Vector3(-20.0, 0, 7.0), 3.6, 2)
	_blossom(Vector3(23.0, 0, 3.6), 3.2, 6)
	for p: Vector3 in [Vector3(-19.2, 0, -8.0), Vector3(-13.6, 0, -5.8), Vector3(-10.2, 0, -5.6), Vector3(17.2, 0, -7.0), Vector3(20.6, 0, -9.5), Vector3(-22.6, 0, -9.5), Vector3(-21.4, 0, 1.4)]:
		_cypress(p, 3.6 + fposmod(p.x, 1.7))


func _lamp(at: Vector3, yaw: float) -> void:
	_stand("cloud_lamp", at, yaw)
	_drum(0.25, 4.0, at)


func _planter(at: Vector3, yaw: float) -> void:
	_stand("cloud_planter", at, yaw)
	_wall(Vector3(1.6, 1.6, 1.6), at + Vector3(0, 0.6, 0), yaw)


func _bench(at: Vector3, yaw: float) -> void:
	_stand("cloud_bench", at, yaw)
	_wall(Vector3(2.0, 0.55, 0.6), at + Vector3(0, 0.27, 0), yaw)


func _blossom(at: Vector3, high: float, seed: int, puffs := 8) -> void:
	_show(TreeKit.tree(seed, Color("6b4a42"), high, puffs, high * 0.52, high * 0.34, _leaf("ee86b2"), _leaf("ffcfe2"), 16), TreeKit.material("blossom", 0.004, false), at, true)
	_drum(high * 0.09, 3.0, at)


func _cypress(at: Vector3, high: float) -> void:
	var st := TreeKit.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(at.x * 10.0)
	TreeKit.limb(st, [Vector3(0, -0.1, 0), Vector3(0, high * 0.3, 0)], 0.12, 0.10, Color("6b4a3a"), Color("6b4a3a"), 6)
	for k in 6:
		var t := k / 5.0
		TreeKit.puff(st, rng, Vector3(0, high * (0.18 + 0.72 * t), 0), high * 0.17 * (1.05 - t * 0.72), Vector3(0, high * 0.4, 0), _leaf("35704a"), _leaf("6fa85e"), 9, Vector3(1, 1.35, 1))
	_show(TreeKit.finish(st), TreeKit.material("leaf", 0.003, false), at, true)
	_drum(0.35, 3.0, at)


# ---- the other four ----

func _terrace() -> void:
	var t: Vector3 = ISLES.terrace[0]
	var w := Cloudmere.way()
	_stand("cloud_court", t, 0.0, 0.84)
	_rails("terrace", [[_mouth("terrace"), 0.17], [atan2(w.z, w.x), 0.50]])
	var turn := Basis(Vector3.UP, 0.55)
	_stand("cloud_rack", Cloudmere.RACK, 0.55, 1.15)
	_wall(Vector3(3.9, 2.2, 0.9), Cloudmere.RACK + Vector3(0, 1.1, 0), 0.55)
	own = _stand("cloud_own_broom", Cloudmere.RACK + turn * Vector3(1.45, 0, 0.42), 0.55, 1.15)
	_wall(Vector3(1.0, 2.3, 0.9), Cloudmere.RACK + turn * Vector3(1.45, 1.1, 0.5), 0.55, "broom")
	for p: Vector3 in [Vector3(-9.8, 0, 2.5), Vector3(2.5, 0, 9.9)]:
		_lamp(t + p, atan2(-p.x, -p.z))
	for p: Vector3 in [Vector3(5.6, 0, 8.4), Vector3(8.8, 0, 3.6)]:
		_planter(t + p, p.x)
	for i in Cloudmere.RINGS.size():
		var ring := hoop(0.7)
		var before := Cloudmere.ring_at(i - 1) if i > 0 else t + Vector3(0, 1, 0)
		ring.basis = Basis.looking_at(Cloudmere.ring_at(i) - before)
		ring.position = Cloudmere.ring_at(i)
		add_child(ring)
		_hoops.append(ring)


## A ring of light, standing up, with sparks coming off it.
static func hoop(sparks: float) -> Node3D:
	var out := Node3D.new()
	for look: Array in [[0.10, Color(1.35, 1.0, 0.42, 1.0)], [0.26, Color(1.2, 0.72, 0.18, 0.34)]]:
		var torus := TorusMesh.new()
		torus.inner_radius = Cloudmere.WIDE - look[0]
		torus.outer_radius = Cloudmere.WIDE + look[0]
		torus.rings = 48
		torus.ring_segments = 8
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = look[1]
		if look[1].a < 1.0:
			paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.disable_fog = true
		var ring := MeshInstance3D.new()
		ring.mesh = torus
		ring.material_override = paint
		ring.rotation.x = PI / 2.0
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.add_child(ring)
	var motes := CPUParticles3D.new()
	motes.amount = int(34 * sparks)
	motes.lifetime = 2.6
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	motes.emission_ring_axis = Vector3.BACK
	motes.emission_ring_height = 0.2
	motes.emission_ring_radius = Cloudmere.WIDE
	motes.emission_ring_inner_radius = Cloudmere.WIDE - 0.3
	motes.gravity = Vector3(0, 0.12, 0)
	motes.initial_velocity_max = 0.3
	motes.spread = 180.0
	motes.scale_amount_min = 0.5
	var dot := QuadMesh.new()
	dot.size = Vector2(0.11, 0.11)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.albedo_color = GOLD * 1.5
	dot.material = glow
	motes.mesh = dot
	out.add_child(motes)
	return out


func _corners() -> void:
	for id: String in ["cherry", "garden", "tower"]:
		_rails(id, [[_mouth(id), 0.2]])
	var c: Vector3 = ISLES.cherry[0]
	_blossom(c, 6.4, 9, 13)
	for k in 4:
		var a := 0.6 + k * PI / 2.0
		_bench(c + Vector3(cos(a), 0, sin(a)) * 3.4, -a + PI / 2.0)
	var g: Vector3 = ISLES.garden[0]
	_stand("cloud_glasshouse", g, atan2(-g.x, 11.0 - g.z))
	_drum(6.0, 9.0, g)
	_wall(Vector3(2.4, 3.2, 0.5), g + Cloudmere.glass_way() * 6.25 + Vector3(0, 1.6, 0), atan2(Cloudmere.glass_way().x, Cloudmere.glass_way().z), "glass")
	var t: Vector3 = ISLES.tower[0]
	_light_up(_stand("cloud_observatory", t, atan2(-t.x, 11.0 - t.z)))
	_drum(4.2, 9.0, t)
	for p: Vector3 in [Vector3(-9.6, 0, -5.0), Vector3(-10.4, 0, 1.6), Vector3(3.0, 0, -10.6)]:
		_cypress(g + p, 3.4)
	for p: Vector3 in [Vector3(7.4, 0, -4.0), Vector3(5.6, 0, -6.6), Vector3(-2.0, 0, -8.6)]:
		_cypress(t + p, 4.2)


# ---- who is up there ----

func _people() -> void:
	_figure("Celandine", Cloudmere.HEAD, 0.0, Color("4f3a94"), &"ual/Idle", self)
	_wall(Vector3(0.7, 1.8, 0.7), Cloudmere.HEAD + Vector3(0, 0.9, 0), 0.0, "head")
	for i in Cloudmere.FRIENDS.size():
		var f: Array = Cloudmere.FRIENDS[i]
		_figure(f[2], f[0], f[1], VIOLET, &"ual/Idle_Talking" if i != 1 else &"ual/Idle", self)
		_wall(Vector3(0.7, 1.7, 0.7), f[0] + Vector3(0, 0.85, 0), 0.0, "friend:%d" % i)
	_riders = Node3D.new()
	_riders.position = SCHOOL + Vector3(4, 19, 2)
	add_child(_riders)
	for k in 3:   # somebody is always late for something
		var a := k * 1.1
		var seat := Node3D.new()
		seat.position = Vector3(cos(a) * (21.0 + 3.0 * k), sin(k * 2.0) * 3.0, sin(a) * (21.0 + 3.0 * k))
		seat.rotation.y = -a
		_riders.add_child(seat)
		_figure(["Folk_B", "Folk_D", "Folk_A"][k], Vector3(0, -0.45, 0), PI / 2.0, VIOLET, &"ual/Sitting_Idle", seat)
		var broom := ShopInteriors.furnish((load(MODELS % "cloud_own_broom") as PackedScene).instantiate(), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.12, 1.1)), 1, true)
		seat.add_child(broom)


## Somebody in a school hat, looking along +Z turned by `yaw`.
func _figure(who: String, at: Vector3, yaw: float, cloth: Color, clip: StringName, on: Node3D) -> void:
	var body: Node3D = Baked.person(who)
	body.position = at
	body.rotation.y = yaw
	for spring in body.find_children("*", "VRMSecondary", true, false):
		spring.queue_free()
	var anim: AnimationPlayer = body.get_node("AnimationPlayer")
	anim.add_animation_library(&"ual", anims)
	for part: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		for s in part.mesh.get_surface_count():
			var mat := part.get_active_material(s) as ShaderMaterial
			if mat and who.begins_with("Folk") and ("Wear_main" in mat.resource_name or "Wear_trim" in mat.resource_name):
				var shade := cloth.lightened(0.25) if "main" in mat.resource_name else cloth.darkened(0.25)
				mat = mat.duplicate()
				mat.set_shader_parameter("_Color", mat.get_shader_parameter("_Color") * shade)
				mat.set_shader_parameter("_ShadeColor", mat.get_shader_parameter("_ShadeColor") * shade)
				part.set_surface_override_material(s, mat)
	var hat: Node3D = load("res://assets/characters/witch_hat.glb").instantiate()
	hat.position = Vector3(0, 0.15, 0)
	hat.rotation_degrees.x = -8.0
	for part: MeshInstance3D in hat.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			part.set_surface_override_material(i, Palette.toon(cloth if i == 0 else GOLD))
	body.get_node("GeneralSkeleton/Head").add_child(hat)
	on.add_child(body)
	anim.play(clip)
	anim.seek(randf() * 2.0)
	_anims.append(anim)
