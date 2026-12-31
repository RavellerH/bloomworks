class_name TownWonders
extends Node3D
## The last thing that each place comes to: one wonder apiece, over what TownGrowth has put on it. They're
## for looking at. Some keep hours (petals that open, a room that goes up at bedtime), and one of the lamps
## walks her home.

const BOOK := """shader_type spatial;
render_mode diffuse_burley, cull_disabled;
varying float page;
void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	page = UV2.x;
	float a = TIME * mix(0.14, 0.24, c.r) + c.g * 6.28;
	float r = 6.6 + c.b * 2.0;
	vec3 at = vec3(cos(a) * r, 3.0 + c.b * 6.5 + sin(TIME * 0.7 + c.g * 20.0) * 0.5, sin(a) * r);
	vec3 f = vec3(-sin(a), 0.0, cos(a));
	vec3 s = vec3(cos(a), 0.0, sin(a));
	float beat = sin(TIME * (5.0 + c.r * 2.0) + c.g * 30.0) * 0.6 + 0.35;
	vec3 v = VERTEX;
	v.y += abs(v.x) * beat;
	v.x *= 0.92;
	NORMAL = normalize(vec3(-sign(v.x) * beat * 0.7, 1.0, 0.0));
	NORMAL = normalize(s * NORMAL.x + vec3(0.0, 1.0, 0.0) * NORMAL.y);
	VERTEX = at + s * v.x + vec3(0.0, v.y, 0.0) + f * v.z;
}
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 0.8;
	EMISSION = ALBEDO * 0.10;
}"""
const RISE := """shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform float night = 0.0;
varying float shy;
void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	float t = fract(TIME * 0.075 + c.r);
	float a = c.g * 6.28 + t * 3.0;
	float turn = TIME * 1.2 + c.b * 9.0;
	mat2 m = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn)));
	vec3 v = VERTEX * smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.8, 1.0, t));
	v.xz = m * v.xz;
	NORMAL.xz = m * NORMAL.xz;
	VERTEX = v + vec3(cos(a) * (0.2 + t * 1.5), t * 5.5, sin(a) * (0.2 + t * 1.5));
	shy = t;
}
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 0.7;
	EMISSION = ALBEDO * mix(0.12, 0.7, night);
}"""
## A piece of sky, with the right stars in it: by day only a few clouds go by.
const SKY := """shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
uniform float night = 0.0;
float luck(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float soft(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(luck(i), luck(i + vec2(1, 0)), f.x), mix(luck(i + vec2(0, 1)), luck(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float a = TIME * 0.012;
	vec2 q = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * p;
	float stars = 0.0;
	for (int k = 0; k < 2; k++) {
		vec2 g = q * (9.0 + float(k) * 8.0) + float(k) * 7.3;
		vec2 c = floor(g);
		vec2 at = vec2(luck(c + 3.1), luck(c + 8.7)) * 0.6 + 0.2;
		float size = pow(luck(c + 1.7), 3.0);
		stars += smoothstep(0.10 + 0.14 * size, 0.0, length(fract(g) - at)) * step(0.45, luck(c)) * (0.65 + 0.35 * sin(TIME * (1.0 + 2.0 * luck(c + 5.0)) + luck(c) * 40.0));
	}
	float milk = soft(q * 3.0 + 4.0) * smoothstep(0.55, 0.0, abs(q.x * 0.8 + q.y * 0.6));
	vec3 dark = mix(vec3(0.030, 0.022, 0.10), vec3(0.16, 0.09, 0.30), milk) + vec3(1.0, 0.93, 0.80) * stars;
	float cloud = smoothstep(0.52, 0.80, soft(q * 3.5 + TIME * 0.02) * 0.6 + soft(q * 8.0) * 0.4);
	vec3 light = mix(vec3(0.42, 0.68, 0.95), vec3(1.0), cloud);
	ALBEDO = mix(light, dark, night);
	ALPHA = (1.0 - smoothstep(0.78, 1.0, d)) * mix(0.16 + cloud * 0.35, 0.90, night);
}"""
const CURTAIN := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform float night = 0.0;
void fragment() {
	float w = sin(UV.x * 9.0 + TIME * 0.6) * 0.5 + sin(UV.x * 23.0 - TIME * 0.9) * 0.3;
	float fold = 0.55 + 0.45 * sin(UV.x * 34.0 + w * 2.0 + UV.y * 1.5);
	float up = smoothstep(0.0, 0.25, 1.0 - UV.y) * smoothstep(1.0, 0.55, 1.0 - UV.y);
	float side = smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x);
	vec3 c = mix(vec3(1.0, 0.66, 0.82), vec3(0.62, 0.82, 1.0), 0.5 + 0.5 * sin(UV.x * 5.0 + TIME * 0.25));
	ALBEDO = c * fold * up * side * mix(0.10, 0.42, night);
}"""

var _paint: ShaderMaterial
var _glass: StandardMaterial3D
var _by_night: Array[ShaderMaterial] = []
var _petals := {}                  # id -> pivots, with how far each opens in its "far"
var _open := {}                    # id -> how far open, 0 to 1
var _bubble: Node3D
var _up := 0.0
var _bell: Node3D
var _listen := 2.0
var _walker: Node3D
var _gown: Array[StandardMaterial3D] = []
var _dancers: Node3D
var _steam: CPUParticles3D


func _init(paint: ShaderMaterial) -> void:
	_paint = paint
	_glass = StandardMaterial3D.new()
	_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass.albedo_color = Color(0.80, 0.93, 1.0, 0.34)
	_glass.roughness = 0.08
	_glass.metallic_specular = 0.7
	_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_glass.rim_enabled = true
	_glass.rim = 0.6


static func night() -> float:
	var h := Town.hour()
	return smoothstep(17.6, 19.6, h) if h > 12.0 else 1.0 - smoothstep(5.0, 6.6, h)


func forget(id: String) -> void:
	_petals.erase(id)
	match id:
		"inn": _bubble = null
		"store": _bell = null
		"tailor": _dancers = null
		"cafe": _steam = null
		"lamps": _walker = null


func _process(delta: float) -> void:
	var dark := night()
	for mat in _by_night:
		mat.set_shader_parameter("night", dark)
	for id: String in _petals:
		var want := dark if id == "observatory" else 1.0 - dark
		if id == "lab" and Weather.amount("rain") > 0.2:
			want = 0.0
		_open[id] = move_toward(_open.get(id, want), want, delta * 0.12)
		for pivot: Node3D in _petals[id]:
			pivot.rotation.x = lerpf(0.0, pivot.get_meta("far"), smoothstep(0.0, 1.0, _open[id]))
	if _bubble:
		var h := Town.hour()
		_up = move_toward(_up, 1.0 if h >= 20.5 or h < 5.5 else 0.0, delta * 0.08)
		_bubble.position.y = _bubble.get_meta("low") + smoothstep(0.0, 1.0, _up) * 7.5 + sin(Time.get_ticks_msec() * 0.0006) * 0.12
	if _dancers:
		_dancers.rotation.y -= delta * 0.35
		for one: Node3D in _dancers.get_children():
			one.rotation.y += delta * 1.5
		if not _gown.is_empty() and _her():
			_gown[0].albedo_color = _worn()
	if _bell:
		_bell.rotation.x = sin(Time.get_ticks_msec() * 0.004) * 0.35 * maxf(_bell.get_meta("left", 0.0), 0.0)
		_bell.set_meta("left", _bell.get_meta("left", 0.0) - delta * 0.3)
		_listen -= delta
		if _listen <= 0.0 and _her():
			_listen = 2.0
			_look_about()
	if _steam:
		_steam.color = (Color("c89a78", 0.5) if Weather.amount("rain") > 0.2 else Color("ffffff", 0.4)).lerp(Color("55597c", 0.3), night())
	if _walker and _her():
		_go_along(delta, dark)


## The colour of the witch's gown just now, for the form that copies it.
func _worn() -> Color:
	return Color(_her().wardrobe.look.skirt[1])


func _her() -> CharacterBody3D:
	return get_tree().get_first_node_in_group("player")


## One of the lamps comes along with her, after dark, at a polite distance.
func _go_along(delta: float, dark: float) -> void:
	var player := _her()
	var p := player.global_position
	var about := dark > 0.5 and Vector2(p.x, p.z + 108.0).length() < 72.0 and p.y < 30.0
	_walker.visible = about
	if not about:
		_walker.global_position = Vector3(3.6, 3.7, -68)
		return
	var behind: Vector3 = p + player._model.global_basis.z * 1.7 + player._model.global_basis.x * 1.1 + Vector3(0, 2.0 + sin(Time.get_ticks_msec() * 0.0013) * 0.12, 0)
	var off := behind - _walker.global_position
	if off.length() > 0.25:
		_walker.global_position += off * minf(delta * (0.9 if off.length() < 6.0 else 1.8), 1.0)


# ---- one for each ----

## Puts up the wonder of a place on `root`, which is where TownGrowth hangs whatever it has on.
func put_up(id: String, root: Node3D, f: Dictionary) -> void:
	match id:
		"bakery": _oven(root, f)
		"cafe": _teapot(root, f)
		"tailor": _waltz(root, f)
		"hats": _hat_tree(root, f)
		"apothecary": _bloom(id, root, f.xf.origin + Vector3(0, f.top - 0.6, 0), 8, 2.5, 0.95, Color("d8f4e4"))
		"inn": _room(root, f)
		"store": _finding_bell(root, f)
		"books": _shelves(root, f)
		"lab": _bench(root, f)
		"guild": _little_town(root, f)
		"observatory": _bloom(id, root, f.xf.origin + Vector3(0, 10.7, 0), 12, 5.0, 1.05, Color("c8d0ff"), 3.5)
		"gate": _light(root)
		"lamps": _companion(root)
		"market": _little_sky(root)


func _mesh(st: SurfaceTool, on: Node3D, mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat if mat else _paint
	if mat == null:
		mi.set_instance_shader_parameter("tall", 60.0)
	on.add_child(mi)
	return mi


static func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _shader(code: String) -> ShaderMaterial:
	var mat := TownGrowth._material(code)
	if "uniform float night" in code:
		_by_night.append(mat)
	return mat


func _swarm(mesh: Mesh, many: int, code: String, on: Node3D, at: Vector3, box: AABB) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = many
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = many
	for i in many:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, Color(rng.randf(), (i + rng.randf() * 0.6) / many, rng.randf(), 0))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _shader(code)
	mmi.position = at
	mmi.custom_aabb = box
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(mmi)


## Biscuits the shape of whatever you were wishing for, on their way up out of the chimney.
func _oven(root: Node3D, f: Dictionary) -> void:
	var at: Vector3 = f.xf * Vector3(-f.w * 0.55, f.top - 1.9, f.d * 0.42)
	var st := _begin()
	TownKit.kind(st, TownKit.MATTE)
	Masonry.lathe(st, at + Vector3(0, -0.8, 0), [[0.0, 1.05], [0.9, 1.12], [1.0, 1.22], [1.1, 1.12], [1.5, 1.0], [1.85, 0.74], [2.05, 0.40], [2.1, 0.34], [2.9, 0.30], [2.95, 0.40], [3.1, 0.40], [3.101, 0.0]], Color("e8a890"), 20)
	TownKit.kind(st, TownKit.GLOW)
	for i in 5:                                    # the door of it: a star
		var a := TAU * i / 5.0
		var z: Vector3 = f.xf.basis.z
		var x: Vector3 = f.xf.basis.x
		var mid := at + Vector3(0, 0.15, 0) + z * 1.15
		var p := func(ang: float, r: float) -> Vector3: return mid + x * sin(ang) * r + Vector3(0, cos(ang) * r, 0)
		TownKit.tri(st, mid, p.call(a, 0.62), p.call(a + TAU / 10.0, 0.27), z, Color("ffcf7a"))
		TownKit.tri(st, mid, p.call(a - TAU / 10.0, 0.27), p.call(a, 0.62), z, Color("ffcf7a"))
	_mesh(st, root)
	var bis := _begin()
	TownKit.kind(bis, TownKit.MATTE)
	for s: float in [-1.0, 1.0]:
		for i in 5:
			var a := TAU * i / 5.0
			var up := Vector3(0, 0.045 * s, 0)
			TownKit.tri(bis, up * 1.6, Vector3(sin(a), 0, cos(a)) * 0.24 + up, Vector3(sin(a + TAU / 10.0), 0, cos(a + TAU / 10.0)) * 0.12 + up, Vector3(0, s, 0), Color("f0b870"))
			TownKit.tri(bis, up * 1.6, Vector3(sin(a - TAU / 10.0), 0, cos(a - TAU / 10.0)) * 0.12 + up, Vector3(sin(a), 0, cos(a)) * 0.24 + up, Vector3(0, s, 0), Color("ffe0ae"))
	_swarm(bis.commit(), 12, RISE, root, at + Vector3(0, 2.3, 0), AABB(Vector3(-3, -1, -3), Vector3(6, 9, 6)))


## A teapot over the roof, on nothing at all.
func _teapot(root: Node3D, f: Dictionary) -> void:
	var at: Vector3 = f.xf.origin + Vector3(0, f.top + 2.7, 0)
	if root.has_node("Emblem"):
		root.get_node("Emblem").visible = false
	var mi := MeshInstance3D.new()
	mi.mesh = TownKit.emblem("cafe")
	mi.material_override = _paint
	mi.position = at + Vector3(0, 0.6, 0)
	mi.scale = Vector3.ONE * 2.7
	mi.set_instance_shader_parameter("spin", 0.12)
	mi.set_instance_shader_parameter("bob", 1.6)
	mi.set_instance_shader_parameter("tall", 60.0)
	root.add_child(mi)
	_steam = CPUParticles3D.new()
	_steam.amount = 26
	_steam.lifetime = 5.0
	_steam.preprocess = 5.0
	_steam.position = at + Vector3(0, 2.4, 0)
	_steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_steam.emission_sphere_radius = 0.5
	_steam.direction = Vector3.UP
	_steam.spread = 14.0
	_steam.gravity = Vector3(0.12, 0.10, 0)
	_steam.initial_velocity_min = 0.5
	_steam.initial_velocity_max = 0.9
	_steam.scale_amount_min = 0.7
	_steam.scale_amount_max = 1.8
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.25, Color(1, 1, 1, 1))
	_steam.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 1.1
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	var round_ := GradientTexture2D.new()
	round_.fill = GradientTexture2D.FILL_RADIAL
	round_.fill_from = Vector2(0.5, 0.5)
	round_.fill_to = Vector2(1.0, 0.5)
	round_.gradient = Gradient.new()
	round_.gradient.set_color(0, Color(1, 1, 1, 0.55))
	round_.gradient.set_color(1, Color(1, 1, 1, 0))
	mat.albedo_texture = round_
	quad.material = mat
	_steam.mesh = quad
	root.add_child(_steam)


## Three dressmaker's forms, waltzing round over the shop.
func _waltz(root: Node3D, f: Dictionary) -> void:
	_dancers = Node3D.new()
	_dancers.position = f.xf.origin + Vector3(0, f.top + 1.7, 0)
	root.add_child(_dancers)
	_gown = []
	for i in 3:
		var one := Node3D.new()
		var a := TAU * i / 3.0
		one.position = Vector3(cos(a), 0, sin(a)) * 3.1
		one.rotation.y = a
		_dancers.add_child(one)
		var skirt := _begin()
		skirt.set_smooth_group(0)
		Masonry.lathe(skirt, Vector3.ZERO, [[0.0, 0.95], [0.04, 0.96], [0.30, 0.80], [0.65, 0.48], [0.95, 0.20], [1.02, 0.19], [1.25, 0.27], [1.45, 0.29], [1.56, 0.22], [1.58, 0.0]], Color.WHITE, 26)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = [Color("b79af0"), Color("ff9cc0"), Color("8fc4f0")][i]
		mat.roughness = 0.75
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_gown.append(mat)
		_mesh(skirt, one, mat)
		var st := _begin()
		TownKit.kind(st, TownKit.MATTE)
		TownKit.lace(st, Vector3(-0.5, 0.0, 0), Vector3(0.5, 0.0, 0), 0.0, Vector3.BACK, TownKit.LACE)
		TownKit.kind(st, TownKit.PEARL)
		Masonry.lathe(st, Vector3(0, 1.56, 0), [[0.0, 0.20], [0.06, 0.09], [0.24, 0.075], [0.25, 0.0]], TownKit.PEARLY, 12)
		TownKit.kind(st, TownKit.BRASS)
		TownKit.ball(st, Vector3(0, 1.86, 0), Vector3.ONE * 0.075, TownKit.GOLD, 10)
		TownKit.ring(st, Vector3(0, 0.99, 0), 0.20, 0.022, Vector3.UP, TownKit.GOLD, 20)
		for k in 10:
			var q := TAU * k / 10.0
			TownKit.flower(st, Vector3(cos(q) * 0.94, 0.10, sin(q) * 0.94), Vector3(cos(q), 0.4, sin(q)).normalized(), 0.12, Color("fff6fa"))
		TownKit.flower(st, Vector3(0.10, 1.40, 0.26), Vector3(0.2, 0.2, 1).normalized(), 0.11, Color("fff0b0"))
		_mesh(st, one)


## A tree on the ridge that hats grow on.
func _hat_tree(root: Node3D, f: Dictionary) -> void:
	var foot: Vector3 = f.xf * Vector3(f.w * 0.45, f.top - 1.6, 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 43
	var st := _begin()
	TownKit.kind(st, TownKit.MATTE)
	var bark := Color("8a5f4c")
	var last := foot
	for k in range(1, 7):
		var p := foot + Vector3(sin(k * 0.9) * 0.22, k * 0.62, cos(k * 1.1) * 0.16)
		TownKit.tube(st, last, p, 0.30 - 0.035 * (k - 1), 0.30 - 0.035 * k, bark, 9)
		last = p
	var ends := []
	for i in 8:
		var a := TAU * i / 8.0 + 0.2
		var from := foot + Vector3(0, 2.0 + 0.24 * (i % 4), 0)
		var mid := from + Vector3(cos(a) * 0.8, 0.45, sin(a) * 0.8)
		var tip := from + Vector3(cos(a) * 1.55, 1.05 + 0.35 * (i % 2), sin(a) * 1.55)
		TownKit.tube(st, from, mid, 0.12, 0.08, bark, 7)
		TownKit.tube(st, mid, tip, 0.08, 0.04, bark, 7)
		ends.append(tip)
		for k in 16:
			var out := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.4, 1), rng.randf_range(-1, 1)).normalized()
			TownKit.leaf(st, mid.lerp(tip, rng.randf()) + out * 0.12, out, (out + Vector3.UP).normalized(), rng.randf_range(0.28, 0.46), TownKit.LEAF[k % 4])
	var dyes := [Color("ff9cc0"), Color("a98ad8"), Color("ffd27a"), Color("8fc4f0"), Color("f2f0ff"), Color("e87a8a"), Color("9fd8b0"), Color("c8a0e8")]
	for i in ends.size():
		var at: Vector3 = ends[i] + Vector3(0, 0.02, 0)
		var s := 0.42 + 0.06 * (i % 3)
		TownKit.kind(st, TownKit.MATTE)
		if i % 2 == 0:                              # a pointed one
			Masonry.lathe(st, at, [[0.0, s * 1.25], [0.03, s * 1.27], [0.07, s * 0.62], [0.40, s * 0.34], [0.75, s * 0.12], [0.95, 0.0]], dyes[i], 16)
		else:                                       # one for a picnic
			Masonry.lathe(st, at, [[0.0, s * 1.35], [0.03, s * 1.37], [0.06, s * 0.66], [0.26, s * 0.62], [0.34, s * 0.40], [0.36, 0.0]], dyes[i], 16)
		Masonry.lathe(st, at + Vector3(0, 0.065, 0), [[0.0, s * 0.66], [0.10, s * 0.60]], dyes[(i + 3) % 8], 16)
		TownKit.flower(st, at + Vector3(cos(i) * s * 0.66, 0.14, sin(i) * s * 0.66), Vector3(cos(i), 0.3, sin(i)).normalized(), 0.13, dyes[(i + 4) % 8])
	_mesh(st, root)


## Glass petals, in a ring, that open and shut.
func _bloom(id: String, root: Node3D, at: Vector3, many: int, long: float, far: float, tint: Color, out := 0.0) -> void:
	_petals[id] = []
	var glass := _glass.duplicate()
	glass.albedo_color = Color(tint, 0.42)
	var st := _begin()
	var rim := _begin()
	TownKit.kind(rim, TownKit.BRASS)
	var wide := long * 0.62 * sin(PI / many) * 1.9
	var rows := []
	for r in 9:
		var t := r / 8.0
		var w := wide * sin(PI * pow(t * 0.90 + 0.08, 0.72))
		var bulge := sin(t * PI * 0.9) * long * 0.20
		rows.append([Vector3(-w, t * long, bulge * 0.72), Vector3(0, t * long, bulge), Vector3(w, t * long, bulge * 0.72)])
	for r in 8:
		for s in 2:
			Masonry.quad(st, rows[r][s], rows[r + 1][s], rows[r + 1][s + 1], rows[r][s + 1], Color.WHITE)
		for s: int in [0, 1, 2]:
			TownKit.tube(rim, rows[r][s], rows[r + 1][s], 0.028, 0.028, TownKit.GOLD, 5)
	var petal := st.commit()
	var brass := rim.commit()
	for ring in 2:
		for i in many:
			var a := TAU * (i + 0.5 * ring) / many
			var arm := Node3D.new()
			arm.position = at
			arm.rotation.y = a
			root.add_child(arm)
			var pivot := Node3D.new()
			pivot.position = Vector3(0, -0.12 * ring, long * (0.20 + 0.10 * ring) if out == 0.0 else out + 0.25 * ring)
			pivot.scale = Vector3.ONE * (1.0 - 0.16 * ring)
			pivot.set_meta("far", far + 0.36 * ring)
			arm.add_child(pivot)
			for one: Array in [[petal, glass], [brass, _paint]]:
				var mi := MeshInstance3D.new()
				mi.mesh = one[0]
				mi.material_override = one[1]
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if one[1] == _paint:
					mi.set_instance_shader_parameter("tall", 60.0)
				pivot.add_child(mi)
			_petals[id].append(pivot)


## A bed in a glass bubble. It goes up at bedtime.
func _room(root: Node3D, f: Dictionary) -> void:
	_bubble = Node3D.new()
	_bubble.position = f.xf.origin + Vector3(f.w * 0.5, f.top + 1.5, 0)
	_bubble.set_meta("low", f.xf.origin.y + f.top + 1.5)
	root.add_child(_bubble)
	var st := _begin()
	TownKit.kind(st, TownKit.MATTE)
	Masonry.lathe(st, Vector3(0, -0.92, 0), [[0.0, 0.0], [0.0, 1.30], [0.10, 1.36], [0.101, 0.0]], Color("a8745a"), 26)
	Masonry.lathe(st, Vector3(0, -0.81, 0), [[0.0, 1.15], [0.012, 1.15], [0.013, 0.0]], Color("e8b0c8"), 24)
	Masonry.box(st, Transform3D(Basis(), Vector3(0, -0.56, 0)), Vector3(0.95, 0.20, 1.55), Color("8a5a48"))
	Masonry.box(st, Transform3D(Basis(), Vector3(0, -0.38, 0)), Vector3(0.90, 0.18, 1.50), Color("fff8f0"))
	Masonry.box(st, Transform3D(Basis(), Vector3(0, -0.32, 0.22)), Vector3(0.98, 0.16, 1.08), Color("a890e0"))
	TownKit.ball(st, Vector3(0, -0.22, -0.56), Vector3(0.32, 0.11, 0.20), Color("ffffff"), 10)
	TownKit.kind(st, TownKit.BRASS)
	TownKit.ring(st, Vector3(0, -0.80, 0), 1.42, 0.05, Vector3.UP, TownKit.GOLD, 34)
	TownKit.ring(st, Vector3.ZERO, 1.62, 0.028, Vector3.RIGHT, TownKit.GOLD, 34)
	TownKit.ring(st, Vector3.ZERO, 1.62, 0.028, Vector3.BACK, TownKit.GOLD, 34)
	TownKit.finial(st, Vector3(0, 1.60, 0), 0.7)
	TownKit.kind(st, TownKit.GLOW)
	TownKit.ball(st, Vector3(0.72, -0.28, -0.42), Vector3(0.10, 0.13, 0.10), Color("ffe0a0"), 9)
	_mesh(st, _bubble)
	var glass := _begin()
	TownKit.ball(glass, Vector3.ZERO, Vector3.ONE * 1.60, Color.WHITE, 24)
	_mesh(glass, _bubble, _glass).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _finding_bell(root: Node3D, f: Dictionary) -> void:
	var at: Vector3 = f.xf * Vector3(-f.w * 0.5, f.top + 0.2, 0)
	var st := _begin()
	TownKit.kind(st, TownKit.BRASS)
	for s: float in [-1.0, 1.0]:
		TownKit.tube(st, at + Vector3(0, -1.6, 0.9 * s), at + Vector3(0, 1.6, 0.55 * s), 0.07, 0.05, TownKit.GOLD, 8)
	TownKit.tube(st, at + Vector3(0, 1.6, -0.6), at + Vector3(0, 1.6, 0.6), 0.06, 0.06, TownKit.GOLD, 8)
	TownKit.ball(st, at + Vector3(0, 1.78, 0), Vector3.ONE * 0.13, TownKit.ROSE_GOLD, 10)
	_mesh(st, root)
	_bell = Node3D.new()
	_bell.position = at + Vector3(0, 1.52, 0)
	_bell.rotation.y = 0.0
	root.add_child(_bell)
	var b := _begin()
	TownKit.kind(b, TownKit.BRASS)
	Masonry.lathe(b, Vector3(0, -1.18, 0), [[0.0, 0.62], [0.06, 0.64], [0.14, 0.56], [0.40, 0.42], [0.80, 0.34], [1.02, 0.20], [1.12, 0.08], [1.18, 0.0]], TownKit.GOLD, 22)
	TownKit.ring(b, Vector3(0, -0.86, 0), 0.47, 0.025, Vector3.UP, TownKit.ROSE_GOLD, 24)
	TownKit.kind(b, TownKit.GLOW)
	TownKit.ball(b, Vector3(0, -1.20, 0), Vector3.ONE * 0.13, TownKit.LIGHT, 10)
	TownKit.kind(b, TownKit.MATTE)
	for i in 6:
		var a := TAU * i / 6.0
		TownKit.flower(b, Vector3(cos(a) * 0.55, -1.04, sin(a) * 0.55), Vector3(cos(a), 0.2, sin(a)).normalized(), 0.13, Color("ffc4da"))
	_mesh(b, _bell)


## Rings, if she's near something that nobody's found.
func _look_about() -> void:
	var p := _her().global_position
	if p.distance_to(_bell.global_position) > 90.0:
		return
	var spots: Dictionary = Finds.spots()
	for id: String in spots:
		if not Finds.taken.has(id) and p.distance_to(spots[id]) < 20.0:
			_bell.set_meta("left", 1.0)
			_listen = 45.0
			Sound.at("shop_bell", _bell.global_position, -2.0)
			return


func _shelves(root: Node3D, f: Dictionary) -> void:
	var st := _begin()
	for s: float in [-1.0, 1.0]:
		TownKit.kind(st, TownKit.MATTE)
		Masonry.quad(st, Vector3(0, 0.03, -0.30), Vector3(0.42 * s, 0.05, -0.30), Vector3(0.42 * s, 0.05, 0.30), Vector3(0, 0.03, 0.30), Color("fff6e0"))
		Masonry.quad(st, Vector3(0, 0.0, -0.33), Vector3(0.46 * s, 0.01, -0.33), Vector3(0.46 * s, 0.01, 0.33), Vector3(0, 0.0, 0.33), Color("8a5fae"))
	Masonry.box(st, Transform3D(Basis(), Vector3(0, -0.01, 0)), Vector3(0.09, 0.05, 0.66), Color("e9b872"))
	_swarm(st.commit(), 11, BOOK, root, f.xf.origin, AABB(Vector3(-10, 0, -10), Vector3(20, 14, 20)))


## A deck on the lab's roof that folds out like a flower, a bench, and two stools.
func _bench(root: Node3D, f: Dictionary) -> void:
	var at: Vector3 = f.xf.origin + Vector3(0, f.top + 0.15, 0)
	var st := _begin()
	TownKit.kind(st, TownKit.BRASS)
	Masonry.lathe(st, at + Vector3(0, -1.4, 0), [[0.0, 0.5], [0.5, 0.35], [1.2, 0.6], [1.35, 1.25], [1.44, 1.3], [1.45, 0.0]], TownKit.GOLD, 24)
	TownKit.kind(st, TownKit.MATTE)
	Masonry.box(st, Transform3D(Basis(), at + Vector3(0, 0.78, 0)), Vector3(1.5, 0.07, 0.6), Color("a8745a"))
	for s: float in [-1.0, 1.0]:
		Masonry.box(st, Transform3D(Basis(), at + Vector3(0.66 * s, 0.40, 0)), Vector3(0.08, 0.75, 0.5), Color("8a5a48"))
		Masonry.lathe(st, at + Vector3(0.40 * s, 0.05, 0.78), [[0.0, 0.17], [0.42, 0.15], [0.44, 0.22], [0.50, 0.22], [0.52, 0.0]], [Color("e87a8a"), Color("8fc4f0")][int(s > 0.0)], 14)
	TownKit.kind(st, TownKit.GLOW)
	for i in 4:
		TownKit.ball(st, at + Vector3(-0.52 + 0.30 * i, 0.93 + 0.05 * (i % 2), 0), Vector3(0.07, 0.11, 0.07), [Color("9fe8ff"), Color("ffc4de"), Color("ffe08a"), Color("b8ffd0")][i], 9)
	_mesh(st, root)
	if root.has_node("Emblem"):
		root.get_node("Emblem").position.y += 1.5
	_bloom("lab", root, at + Vector3(0, -0.05, 0), 9, 2.0, 1.32, Color("ffd9b0"))


## All of Moonwell on a table, a hundredth of the size.
func _little_town(root: Node3D, f: Dictionary) -> void:
	var d: Array = Town.door("guild")
	var out: Vector3 = d[1]
	var xf := Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), Vector3(d[0]) + out * 2.6 + out.cross(Vector3.UP) * 6.0)
	var on := Node3D.new()
	on.transform = xf
	root.add_child(on)
	var st := _begin()
	TownKit.kind(st, TownKit.BRASS)
	Masonry.lathe(st, Vector3.ZERO, [[0.0, 0.42], [0.06, 0.42], [0.14, 0.14], [0.45, 0.10], [0.72, 0.16], [0.80, 0.72], [0.84, 0.86]], TownKit.GOLD, 28)
	TownKit.ring(st, Vector3(0, 0.86, 0), 0.88, 0.03, Vector3.UP, TownKit.GOLD, 40)
	TownKit.kind(st, TownKit.MATTE)
	Masonry.lathe(st, Vector3(0, 0.84, 0), [[0.0, 0.86], [0.015, 0.86], [0.016, 0.0]], Color("9fcf7a"), 32)
	var small := 1.0 / 68.0
	var mid := Vector3(0, 0, -114.0)
	for tier: Array in [[1, 3.0, Vector3(0, 0, -140), 0.56], [2, 6.0, Vector3(0, 0, -156), 0.36]]:
		var c: Vector3 = (tier[2] - mid) * small
		Masonry.lathe(st, Vector3(c.x, 0.85, c.z), [[0.0, tier[3]], [tier[1] * small, tier[3] * 0.97], [tier[1] * small + 0.001, 0.0]], Color("b4d88a") if tier[0] == 1 else Color("c4e09a"), 28)
	var c0 := (Town.PLAZA - mid) * small
	Masonry.lathe(st, Vector3(c0.x, 0.855, c0.z), [[0.0, 0.23], [0.004, 0.23], [0.005, 0.0]], Color("ecd0a4"), 24)
	Masonry.lathe(st, Vector3(c0.x, 0.858, c0.z), [[0.0, 0.055], [0.02, 0.05], [0.021, 0.02], [0.07, 0.0]], Color("c8b8d8"), 12)
	for b: String in Town.BUILDINGS:
		var it: Dictionary = Town.BUILDINGS[b]
		var c := (Town.center(b) - mid) * small
		var size := Vector3(it.size.x * Town.TILE, it.storeys * 3.0, it.size.y * Town.TILE) * small
		var y: float = 0.856 + Town.center(b).y * small
		var wall: Color = [Color("fff0dc"), Color("f4d8c8"), Color("dfe4f4")][absi(b.hash()) % 3]
		var roof: Color = [Color("d8604a"), Color("5f86c8"), Color("b0566a")][absi(b.hash()) % 3]
		Masonry.box(st, Transform3D(Basis(), Vector3(c.x, y + size.y / 2.0, c.z)), size, wall)
		var top := y + size.y
		var hx := size.x * 0.58
		var hz := size.z * 0.58
		for s: float in [-1.0, 1.0]:
			Masonry.quad(st, Vector3(c.x - hx, top, c.z + hz * s), Vector3(c.x + hx, top, c.z + hz * s), Vector3(c.x + hx * 0.2, top + size.x * 0.42, c.z), Vector3(c.x - hx * 0.2, top + size.x * 0.42, c.z), roof)
			Masonry.quad(st, Vector3(c.x + hx * s, top, c.z - hz), Vector3(c.x + hx * s, top, c.z + hz), Vector3(c.x + hx * 0.2 * s, top + size.x * 0.42, c.z), Vector3(c.x + hx * 0.2 * s, top + size.x * 0.42, c.z), roof.darkened(0.12))
	TownKit.kind(st, TownKit.GLOW)
	for post: Vector3 in TownGrowth.POSTS:
		var c := (post - mid) * small
		if Vector2(c.x, c.z).length() < 0.80:
			TownKit.ball(st, Vector3(c.x, 0.90 + post.y * small, c.z), Vector3.ONE * 0.009, Color("ffe08a"), 5)
	_mesh(st, on)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = 0.85
	shape.shape.height = 0.95
	shape.position.y = 0.48
	body.add_child(shape)
	on.add_child(body)


func _light(root: Node3D) -> void:
	var quad := MeshInstance3D.new()
	quad.mesh = QuadMesh.new()
	quad.mesh.size = Vector2(7.6, 9.5)
	quad.position = Vector3(0, 9.6, -61.4)
	quad.material_override = _shader(CURTAIN)
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(quad)
	for s: float in [-1.0, 1.0]:
		var side := quad.duplicate()
		side.position = Vector3(16.2 * s, 11.0, -64.5)
		side.mesh = QuadMesh.new()
		side.mesh.size = Vector2(7.0, 6.0)
		root.add_child(side)


func _companion(root: Node3D) -> void:
	_walker = Node3D.new()
	root.add_child(_walker)
	var mi := MeshInstance3D.new()
	mi.mesh = TownKit.tulip()
	mi.material_override = _paint
	mi.rotation.x = PI
	mi.scale = Vector3.ONE * 0.62
	mi.position.y = 0.35
	mi.set_instance_shader_parameter("tall", 60.0)
	_walker.add_child(mi)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffd49a")
	lamp.light_energy = 1.5
	lamp.omni_range = 6.5
	_walker.add_child(lamp)
	_walker.visible = false


func _little_sky(root: Node3D) -> void:
	var quad := MeshInstance3D.new()
	quad.mesh = PlaneMesh.new()
	quad.mesh.size = Vector2(17, 17)
	quad.position = Town.PLAZA - root.position + Vector3(0, 9.2, 0)
	quad.material_override = _shader(SKY)
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(quad)
	var st := _begin()
	TownKit.kind(st, TownKit.BRASS)
	TownKit.ring(st, quad.position, 7.4, 0.05, Vector3.UP, TownKit.GOLD, 60)
	TownKit.kind(st, TownKit.GLOW)
	for i in 12:
		var a := TAU * i / 12.0
		TownKit.ball(st, quad.position + Vector3(cos(a), 0, sin(a)) * 7.4, Vector3.ONE * 0.10, TownKit.LIGHT if i % 3 else Color("ffd6e8"), 7)
	_mesh(st, root)


## Beds along both sides of the ridge, and a beehive. TownGrowth calls this for every house in turn.
func roof_garden(st: SurfaceTool, f: Dictionary, luck: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 300 + luck
	var along: Vector3 = f.along
	var half: float = f.w if along.x != 0.0 else f.d
	var deep: float = f.d if along.x != 0.0 else f.w
	var side := Vector3(0, 0, 1) if along.x != 0.0 else Vector3(1, 0, 0)
	var gable: bool = f.roof in ["", "roof_auto"]
	var reach := half * (0.86 if gable else 0.25)
	for s: float in [-1.0, 1.0]:
		for row: float in [0.22, 0.52]:
			var y: float = lerpf(f.top, f.h, row) + 0.16
			for k in int(reach * 2.0 / 0.30):
				var at: Vector3 = along * (-reach + k * 0.30 + rng.randf() * 0.1) + side * s * row * deep + Vector3(0, y, 0)
				TownKit.kind(st, TownKit.MATTE)
				for q in 3:
					var way: Vector3 = f.xf.basis * (side * s * rng.randf_range(-0.2, 0.9) + along * rng.randf_range(-0.7, 0.7) + Vector3(0, 1, 0)).normalized()
					TownKit.leaf(st, f.xf * at, way, (way + Vector3.UP).normalized(), rng.randf_range(0.26, 0.46), TownKit.LEAF[(k + q) % 4])
				if k % 2 == 0:
					TownKit.flower(st, f.xf * (at + Vector3(0, 0.30, 0)), (f.xf.basis * (side * s * 0.7 + Vector3.UP)).normalized(), rng.randf_range(0.12, 0.20), TownGrowth.DYES.houses[rng.randi() % 5])
	var hive: Vector3 = f.xf * (along * half * (0.55 if gable else 0.0) + Vector3(0, f.top - 0.05, 0))
	TownKit.kind(st, TownKit.MATTE)
	Masonry.lathe(st, hive, [[0.0, 0.30], [0.10, 0.36], [0.16, 0.33], [0.24, 0.37], [0.32, 0.32], [0.40, 0.33], [0.50, 0.24], [0.56, 0.22], [0.66, 0.08], [0.68, 0.0]], Color("f0c060"), 14)
	Masonry.box(st, Transform3D(f.xf.basis, hive + f.xf.basis * side * 0.35 + Vector3(0, 0.12, 0)), Vector3(0.10, 0.10, 0.04) if along.x != 0.0 else Vector3(0.04, 0.10, 0.10), Color("6a4030"))
