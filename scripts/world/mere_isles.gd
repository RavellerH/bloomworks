class_name MereIsles
extends Node3D
## Everything that stands on the water of the Mirrormere, and everything's reflection. What is built with
## put() is built twice: once standing, and once hanging under the water, on the layer the light from below
## falls on. With `twin` off it has no reflection, or nothing but one.

const MODELS := "res://assets/sites/%s.glb"
const DOOR := Vector3(8, 0, 128)
const LETTERS := Vector3(-46, 0, 74)
const RIBBON := Vector3(-94, 0, -22)
const MUSIC := Vector3(92, 0, -6)
const GOWN := Vector3(0, 0, -128)
const MOON := Vector3.ZERO
const SOLID := ["mere_nest", "mere_door", "mere_arch", "mere_willow", "mere_spool", "mere_box", "mere_stage", "mere_gown", "mere_lamp", "mere_wheel"]

const STAND := """shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, fog_disabled;
uniform float life = 0.0;            // how much of its colour has come back
uniform float night = 0.0;
uniform vec3 haze : source_color = vec3(0.93, 0.91, 0.95);
uniform float side = 1.0;            // -1 for what hangs under the water
instance uniform float lit = 0.0;    // a lamp that somebody has walked by
varying float far;
varying float tall;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	far = distance(w, CAMERA_POSITION_WORLD);
	tall = abs(w.y - 640.0);
}
void fragment() {
	vec3 own = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2))   /* smoothed edges can go below nothing */;
	float grey = dot(own, vec3(0.30, 0.59, 0.11));
	vec3 asleep = mix(vec3(0.40, 0.39, 0.50), vec3(0.70, 0.685, 0.755), smoothstep(0.10, 0.85, grey));
	own *= 0.80;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.6);
	vec3 sheen = 0.5 + 0.5 * cos(6.2832 * (vec3(0.0, 0.33, 0.62) + rim * 0.9 + n.y * 0.22 + 0.1));
	vec3 c = mix(asleep, own, life);
	ALBEDO = mix(c, c * 0.74 + sheen * 0.24, 0.20 + 0.30 * rim);
	ROUGHNESS = 0.42;
	SPECULAR = 0.55;
	float mist = 1.0 - exp(-max(far - 26.0, 0.0) * 0.0078);
	EMISSION = (mix(sheen, vec3(1.0, 0.93, 0.95), 0.62) * rim * 0.24 + c * 0.05) * mix(1.0, 0.75, night);
	EMISSION += vec3(1.0, 0.62, 0.30) * lit * (0.42 + 0.30 * rim) * smoothstep(1.5, 2.5, tall);
	EMISSION = mix(EMISSION, haze * (side > 0.0 ? 1.0 : 0.94), mist);
	ALBEDO *= 1.0 - mist;
	SPECULAR *= 1.0 - mist;
}
void light() {
	float wrap = clamp(dot(NORMAL, LIGHT) * 0.62 + 0.38, 0.0, 1.0);
	float soft = mix(wrap, smoothstep(0.18, 0.62, wrap), 0.45) * mix(0.55, 1.0, ATTENUATION);
	DIFFUSE_LIGHT += LIGHT_COLOR * soft * ATTENUATION / PI;
	vec3 h = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += LIGHT_COLOR * pow(max(dot(NORMAL, h), 0.0), 34.0) * 0.16 * ATTENUATION;
}"""
const SHINE := """shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform float life = 0.0;
uniform float night = 0.0;
uniform vec3 haze : source_color = vec3(0.93, 0.91, 0.95);
uniform float side = 1.0;
uniform float lead = 0.0;            // panes set in gold, for the great dress
instance uniform float lit = 0.0;    // a lamp that somebody has walked by
varying float far;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	far = distance(at, CAMERA_POSITION_WORLD);
}
vec2 spot(vec2 c) { return fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.5); }
void fragment() {
	vec3 own = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2))   /* smoothed edges can go below nothing */;
	float grey = dot(own, vec3(0.30, 0.59, 0.11));
	float bar = 0.0;
	if (lead > 0.0) {                 // every pane cut into petals, no two of quite the same colour
		vec2 q = vec2(atan(at.x + 620.0, at.z + 748.0) * 9.0, abs(at.y - 640.0) * 1.15);
		vec2 cell = floor(q);
		vec2 near = vec2(9.0);
		vec2 whose = vec2(0.0);
		for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			float d = length(c + 0.18 + 0.64 * spot(c) - q);
			if (d < near.x) { near.y = near.x; near.x = d; whose = c; } else if (d < near.y) { near.y = d; }
		} }
		vec2 luck = spot(whose + 5.0);
		own = mix(own, mix(own.brg, own.gbr, step(0.5, luck.y)), luck.x * 0.34);
		own = mix(own, vec3(1.0, 0.90, 0.80), 0.18 + 0.34 * luck.y);
		own *= 0.82 + 0.30 * smoothstep(0.75, 0.0, near.x);
		bar = smoothstep(0.075, 0.035, near.y - near.x) * lead;
	}
	vec3 pane = mix(vec3(0.86, 0.86, 0.93) * (0.72 + 0.28 * grey), mix(own, vec3(1.0), 0.16), life);
	float edge = pow(clamp(1.0 - abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.6);
	float drift = 0.88 + 0.12 * sin(at.x * 0.9 + at.y * 1.7 + at.z * 0.8 + TIME * 0.7);
	vec3 c = mix(pane * drift, vec3(1.0, 0.99, 0.97), edge * 0.45);
	c *= mix(1.0, 1.7, night * life);
	c = mix(c, vec3(1.0, 0.80, 0.50) * (1.25 + 0.10 * sin(TIME * 1.7 + at.x)), lit);
	c = mix(c, mix(vec3(0.60, 0.59, 0.68), vec3(0.72, 0.50, 0.22), life), bar);
	ALBEDO = mix(c, haze, (1.0 - exp(-max(far - 26.0, 0.0) * 0.0078)) * mix(1.0, 0.45, night));
}"""

var paints := {}                   # isle -> its materials: [standing, shining, and both again for under the water]
var isle := "sea"                  # whose colours the next things take
var nests: Array = []              # [where, which way one looks from it]
var lamps: Array = []              # [where, its shining parts, whether it is lit]
const TUNE := [0, 4, 7, 9, 12, 16, 19, 21, 24]   # the notes there are in them


static func spread(node: Node3D, bits: int) -> void:
	for part: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false):
		part.layers = bits
		if bits != 1:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## What a thing looks like from under the water: itself, upside down.
static func under(node: Node3D, on: Node3D, height := 0.0) -> Node3D:
	var twin: Node3D = node.duplicate(Node.DUPLICATE_USE_INSTANTIATION | Node.DUPLICATE_GROUPS)
	for body in twin.find_children("*", "CollisionObject3D", true, false):
		body.free()
	for lamp in twin.find_children("*", "Light3D", true, false):
		lamp.free()
	for part: MeshInstance3D in twin.find_children("*", "MeshInstance3D", true, false):
		if part.has_meta("below"):
			part.material_override = part.get_meta("below")
	twin.transform = Transform3D(Basis.from_scale(Vector3(1, -1, 1)), Vector3(0, height * 2.0, 0)) * node.transform
	spread(twin, MirrorGirl.BELOW)
	on.add_child(twin)
	return twin


func _paint(whose: String) -> Array:
	if not paints.has(whose):
		paints[whose] = []
		for code: String in [STAND, SHINE, STAND, SHINE]:
			var paint := ShaderMaterial.new()
			paint.shader = _shader(code)
			paint.set_shader_parameter("side", 1.0 if paints[whose].size() < 2 else -1.0)
			paints[whose].append(paint)
	return paints[whose]


const SHAFTS := [Color("ff9cbc"), Color("ffd98a"), Color("9fe6c8"), Color("b79cf0"), Color("9cc8ff"), Color("ffb48a")]
var _shafts: Array[MeshInstance3D] = []


const SILK := """shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, fog_disabled;
uniform float grow = 1.0;
uniform float life = 1.0;
uniform float night = 0.0;
uniform float sway = 0.0;
uniform vec3 tint : source_color = vec3(1.0, 0.62, 0.74);
uniform vec3 haze : source_color = vec3(0.95, 0.94, 0.955);
varying float far;
void vertex() {
	VERTEX += NORMAL * sin(UV.x * 26.0 - TIME * 0.9) * sway * smoothstep(0.0, 0.2, UV.x);
	far = distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
}
void fragment() {
	if (UV.x > grow) { discard; }
	float turn = clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0);
	float fold = 0.5 + 0.5 * sin(UV.y * 9.0 + sin(UV.x * 31.0) * 1.3);
	vec3 c = mix(tint * 0.70, mix(tint, vec3(1.0), 0.50), pow(turn, 0.7) * 0.75 + fold * 0.25);
	c += pow(turn, 9.0) * 0.18;
	c = mix(mix(vec3(0.66, 0.65, 0.73), vec3(0.94, 0.93, 0.96), turn), c, life);
	c = mix(c, vec3(0.86, 0.66, 0.34), smoothstep(0.045, 0.03, min(UV.y, 1.0 - UV.y)) * life * 0.8);
	c *= mix(1.0, 0.72, night);
	ALBEDO = mix(c, haze, (1.0 - exp(-max(far - 26.0, 0.0) * 0.0060)) * mix(1.0, 0.7, night));
}"""


## A band of ribbon through these points, `wide` across the way `side` says.
static func silk(points: Array, wide: float, side: Vector3, twist := 0.0) -> MeshInstance3D:
	var curve := Curve3D.new()
	for i in points.size():
		var ahead: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		curve.add_point(points[i], -ahead, ahead)
	var many := maxi(int(curve.get_baked_length() / 0.6), 4)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in many + 1:
		var t := float(i) / many
		var at := curve.sample_baked(t * curve.get_baked_length())
		var on := curve.sample_baked(minf(t + 0.01, 1.0) * curve.get_baked_length())
		var dir := (on - at).normalized() if on.distance_to(at) > 0.001 else (at - curve.sample_baked((t - 0.01) * curve.get_baked_length())).normalized()
		var across := (side - dir * side.dot(dir)).normalized().rotated(dir, twist * t)
		for w in 5:
			var v := w / 4.0
			st.set_uv(Vector2(t, v))
			st.set_normal(dir.cross(across))
			st.add_vertex(at + across * (v - 0.5) * wide)
		if i < many:
			for w in 4:
				var a := i * 5 + w
				for k in [a, a + 5, a + 1, a + 1, a + 5, a + 6]:
					st.add_index(k)
	var it := MeshInstance3D.new()
	it.mesh = st.commit()
	var paint := ShaderMaterial.new()
	paint.shader = _shader(SILK)
	it.material_override = paint
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	it.extra_cull_margin = 6.0
	it.add_to_group("mere_silk")
	return it


## Light one can see, slanting from a window to the floor.
func _shaft(from: Vector3, to: Vector3, tint: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dir := (to - from).normalized()
	for turn in 3:
		var side := dir.cross(Vector3.UP).normalized().rotated(dir, turn * PI / 3.0)
		var four := [[from - side * 0.9, Vector2(0, 0)], [from + side * 0.9, Vector2(1, 0)], [to + side * 1.9, Vector2(1, 1)], [to - side * 1.9, Vector2(0, 1)]]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_uv(four[i][1])
			st.add_vertex(four[i][0])
	var ray := MeshInstance3D.new()
	ray.mesh = st.commit()
	var paint := ShaderMaterial.new()
	paint.shader = _shader("""shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color;
uniform float much = 0.0;
void fragment() {
	float across = sin(UV.x * PI);
	float mote = 0.82 + 0.18 * sin(UV.x * 21.0 + TIME * 0.5) * sin(UV.y * 9.0 - TIME * 0.3);
	ALBEDO = tint * across * across * smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.45, UV.y) * mote * 0.20 * much;
}""")
	paint.set_shader_parameter("tint", tint)
	ray.material_override = paint
	ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ray)
	return ray


static var _shaders := {}

static func _shader(code: String) -> Shader:
	if not _shaders.has(code):
		_shaders[code] = Shader.new()
		_shaders[code].code = code
	return _shaders[code]


## How much colour there is on each isle, and what the distance fades to.
func colour(life: Dictionary, night: float, haze: Color) -> void:
	for whose: String in paints:
		for paint: ShaderMaterial in paints[whose]:
			paint.set_shader_parameter("life", float(life.get(whose, 0.0)))
			paint.set_shader_parameter("night", night)
			paint.set_shader_parameter("haze", haze)
	for band: MeshInstance3D in get_tree().get_nodes_in_group("mere_silk"):
		for key: Array in [["life", maxf(float(life.get("ribbon", 0.0)), 0.12)], ["night", night], ["haze", haze]]:
			band.material_override.set_shader_parameter(key[0], key[1])
	for ray in _shafts:
		ray.material_override.set_shader_parameter("much", 0.25 + 0.75 * float(life.get("dress", 0.0)))


func put(model: String, at: Vector3, yaw := 0.0, size := 1.0, twin := true) -> Node3D:
	var node := ShopInteriors.furnish((load(MODELS % model) as PackedScene).instantiate(), Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at), 1, true)
	add_child(node)
	for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var shines := part.name == "Glow"
		part.material_override = _paint(isle)[1 if shines else 0]
		part.set_meta("below", _paint(isle)[3 if shines else 2])
	if model in SOLID:
		for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			var body := StaticBody3D.new()
			var shape := CollisionShape3D.new()
			shape.shape = part.mesh.create_trimesh_shape()
			body.add_child(shape)
			part.add_child(body)
	if twin:
		under(node, self)
	return node


## A cushioned shell to sit down in, looking toward `to`.
func nest(at: Vector3, to: Vector3) -> void:
	var out := (to - at).slide(Vector3.UP).normalized()
	put("mere_nest", at, atan2(out.x, out.z))
	nests.append([at, out])
	_warm(at + Vector3(0, 1.7, 0) - out * 0.4, 6.0, 0.9)


func _warm(at: Vector3, reach: float, much: float, tint := Color("ffd9a6")) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.light_color = tint
	lamp.omni_range = reach
	lamp.light_energy = much
	lamp.position = at
	lamp.light_cull_mask = 1 | MirrorGirl.BELOW
	add_child(lamp)
	return lamp


## Lamps wake as she goes by, each with a note of its own.
func pass_by(p: Vector3) -> void:
	for i in lamps.size():
		var lamp: Array = lamps[i]
		if lamp[2] or Vector2(p.x - lamp[0].x, p.z - lamp[0].z).length() > 6.5:
			continue
		lamp[2] = true
		Sound.play("lamp", -9.0, pow(2.0, (TUNE[(i * 2 + i / 3) % TUNE.size()] - 12) / 12.0))
		var glow := _warm(lamp[0] + Vector3(0, 2.3, 0), 6.5, 0.0, Color("ffd296"))
		var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		tw.tween_property(glow, "light_energy", 0.9, 1.4)
		tw.tween_method(func(v: float):
			for part: MeshInstance3D in lamp[1]:
				part.set_instance_shader_parameter("lit", v), 0.0, 1.0, 1.4)
		return


func _way(from: Vector3, to: Vector3, first: float, last: float, apart := 13.0) -> void:
	var dir := (to - from).normalized()
	var side := dir.cross(Vector3.UP)
	var far := from.distance_to(to) - last
	var k := 0
	var d := first
	while d < far:
		var w := 1.0 if k % 2 == 0 else -1.0
		var at := from + dir * d + side * w * 2.7
		put("mere_lamp", at, atan2(-side.x * w, -side.z * w) - PI / 2.0, 0.9)
		lamps.append([at, [], false])
		for twin in get_children().slice(-2):
			for part in twin.find_children("*", "MeshInstance3D", true, false):
				lamps[-1][1].append(part)
		d += apart
		k += 1


func _ready() -> void:
	put("mere_door", DOOR)
	put("mere_arch", DOOR + Vector3(-3, 0, -13), 0.2)
	put("mere_stage", MOON)
	nest(DOOR + Vector3(7, 0, -9), MOON)
	_way(DOOR + Vector3(-3, 0, -13), MOON, 8.0, 14.0)
	_way(MOON, GOWN, 16.0, 18.0)
	_way(MOON, RIBBON + Vector3(68, 0, 0), 16.0, 4.0)
	_way(MOON, MUSIC, 16.0, 18.0)
	_way(DOOR + Vector3(-3, 0, -13), LETTERS, 14.0, 10.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	for i in 40:
		var a := rng.randf() * TAU
		put("mere_boat", Vector3(cos(a), 0, sin(a)) * rng.randf_range(20.0, 150.0), rng.randf() * TAU, rng.randf_range(0.8, 1.5))
	isle = "letters"
	put("mere_willow", LETTERS)
	nest(LETTERS + Vector3(8.5, 0, -4), GOWN)
	_flowers(rng, LETTERS, 5.0, 12.0, 46)
	_warm(LETTERS + Vector3(0, 5, 0), 12.0, 0.9, Color("d6f3e6"))
	isle = "ribbon"
	put("mere_spool", RIBBON, PI / 2.0)
	nest(RIBBON + Vector3(9, 0, 10), MOON)
	_flowers(rng, RIBBON, 7.0, 12.0, 16)
	isle = "music"
	put("mere_box", MUSIC, -PI / 2.0)
	nest(MUSIC + Vector3(-15, 0, 9), MOON)
	_flowers(rng, MUSIC, 12.0, 16.0, 18)
	_warm(MUSIC + Vector3(0, 6, 0), 16.0, 1.1, Color("ffdcb0"))
	isle = "dress"
	for paint: ShaderMaterial in _paint(isle):
		paint.set_shader_parameter("lead", 1.0)
	put("mere_gown", GOWN)
	isle = "bloom"
	nest(GOWN + Vector3(15, 0, 9), MOON)
	_flowers(rng, GOWN + Vector3(0, 0, 4), 14.5, 19.0, 30)
	_warm(GOWN + Vector3(0, 8, 0), 17.0, 1.5, Color("ffe2c0"))
	for k in 8:   # what the panes let fall across the floor
		var a := (k * 6 + 3) * TAU / 48.0
		if absf(wrapf(a + PI / 2.0, -PI, PI)) < 0.5:
			continue
		_shafts.append(_shaft(GOWN + Vector3(cos(a) * 7.6, 6.2, -sin(a) * 7.6), GOWN + Vector3(cos(a) * 1.6, 0.2, -sin(a) * 1.6), SHAFTS[(k * 6 + 2) / 6 % 6]))


func _flowers(rng: RandomNumberGenerator, centre: Vector3, near: float, far: float, many: int) -> void:
	for i in many:
		var a := rng.randf() * TAU
		var p := centre + Vector3(cos(a), 0, sin(a)) * rng.randf_range(near, far)
		if nests.any(func(n: Array) -> bool: return n[0].distance_to(p) < 2.8) or (absf(p.x) < 4.5 and p.z < -100.0):
			continue
		put(["mere_rose", "mere_lily", "mere_tulip", "mere_bells"][rng.randi() % 4], p, rng.randf() * TAU, rng.randf_range(0.8, 1.35))
