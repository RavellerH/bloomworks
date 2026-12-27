class_name WildWings
extends Node3D
## Everything small that flies over the island by itself: gulls at the coast, swallows round the tower,
## a hawk above the peak, cranes over the marsh, ducks on the lake, butterflies, dragonflies, and
## fireflies after dark. Their way through the air is worked out by the graphics card. Only the birds
## that sit on the ground (GroundBirds) are looked after here, and only near the witch.

## Metres: how long, how wide with wings out, how deep the wing is; how pointed (0 to 1), how long the tail
## and how far it is forked, how long the neck. Then the colours: back, belly, wingtip, bill.
const KINDS := {
	"gull": [0.42, 1.15, 0.17, 0.72, 0.10, 0.0, 0.0, Color("aab4c2"), Color("fbfaf6"), Color("3c4048"), Color("e8b04a")],
	"swallow": [0.19, 0.36, 0.055, 0.85, 0.09, 0.75, 0.0, Color("2c3a5e"), Color("f4e3cf"), Color("20283e"), Color("33302e")],
	"hawk": [0.55, 1.40, 0.30, 0.30, 0.20, 0.0, 0.0, Color("7a5638"), Color("dcc6a2"), Color("3e2c20"), Color("d9b355")],
	"crane": [0.80, 1.90, 0.32, 0.38, 0.10, 0.0, 0.55, Color("f4f3ee"), Color("ffffff"), Color("33343a"), Color("b9a878")],
	"duck": [0.44, 0.80, 0.15, 0.55, 0.08, 0.0, 0.05, Color("8a7358"), Color("cdbda2"), Color("3f5f78"), Color("e0a03c")],
	"sparrow": [0.15, 0.24, 0.07, 0.40, 0.06, 0.1, 0.0, Color("8b6747"), Color("e9dcc6"), Color("4f3a2a"), Color("5b4a3a")],
	"robin": [0.15, 0.24, 0.07, 0.40, 0.06, 0.0, 0.0, Color("7d7058"), Color("de8048"), Color("55493a"), Color("4a4038")],
	"dove": [0.30, 0.56, 0.13, 0.45, 0.11, 0.0, 0.0, Color("c9bccb"), Color("ecdfe4"), Color("8f8498"), Color("7a6a70")],
}
## Who circles where: kind, middle, how many, how wide, m/s, how far apart, wingbeats a second, how much of it is gliding, bank.
const ROUNDS := [
	["gull", Vector3(-290, 21, 208), 13, 34.0, 6.5, Vector2(24, 12), 2.1, 0.75],
	["gull", Vector3(-405, 20, 405), 11, 52.0, 6.5, Vector2(26, 12), 2.1, 0.75],
	["swallow", Vector3(0, 25, -96), 22, 28.0, 11.0, Vector2(26, 15), 6.5, 0.45],
	["swallow", Vector3(14, 11, 0), 10, 28.0, 11.0, Vector2(22, 9), 6.5, 0.45],
	["hawk", Vector3(110, 91, -165), 2, 62.0, 7.5, Vector2(20, 18), 1.3, 0.92],
	["hawk", Vector3(-250, 74, 10), 1, 66.0, 7.5, Vector2(10, 8), 1.3, 0.92],
	["crane", Vector3(-10, 21, 200), 9, 48.0, 8.0, Vector2(0, 0), 1.25, 0.30],
]
const DUCKS := [[Vector2(-126, 24), 6, 9.0], [Vector2(-96, 50), 4, 6.0]]
const SITTING := [["dove", Vector2(9, -77), 8], ["sparrow", Vector2(14, 12), 7], ["robin", Vector2(262, 70), 5], ["sparrow", Vector2(228, 104), 7], ["robin", Vector2(-58, 60), 4], ["sparrow", Vector2(230, 220), 6]]
## kind, middle, how far round, how many little clouds of them
const FLITTING := [
	["butterfly", Vector2(270, 85), 95.0, 14], ["butterfly", Vector2(20, 18), 38.0, 5], ["butterfly", Vector2(-70, 40), 40.0, 3], ["butterfly", Vector2(235, 245), 60.0, 3],
	["dragonfly", Vector2(-15, 225), 85.0, 9], ["dragonfly", Vector2(-100, 25), 62.0, 5],
	["firefly", Vector2(-15, 225), 95.0, 10], ["firefly", Vector2(25, 20), 50.0, 5], ["firefly", Vector2(285, -120), 95.0, 7], ["firefly", Vector2(270, 85), 80.0, 5]]
const EACH := 18
const GROWN := {"gull": 2.1, "swallow": 3.0, "hawk": 1.8, "crane": 1.7, "duck": 1.6}      # as big as this they can be made out from below

const BIRD := """shader_type spatial;
render_mode cull_disabled;
uniform vec3 back : source_color;
uniform vec3 belly : source_color;
uniform vec3 tip : source_color;
uniform vec3 bill : source_color;
uniform float round_ = 0.0;      // metres; 0 when somebody else moves them
uniform float speed = 6.0;
uniform vec2 apart = vec2(0.0);
uniform float beat = 2.0;
uniform float glide = 0.5;
uniform float lean = 0.45;
uniform float shoulder = 0.05;
uniform float grown = 1.0;
uniform float swims = 0.0;
varying vec4 part;
varying float belly_side;

vec3 way(float t, vec4 own) {
	float r = round_ + (own.g - 0.5) * apart.x;
	return vec3(cos(t) * r * (1.0 + 0.22 * sin(t * 0.5 + own.r * 6.0)), (own.b - 0.5) * apart.y + sin(t * 1.3 + own.r * 9.0) * apart.y * 0.22, sin(t) * r * 0.82 + cos(t * 0.5 + own.r * 3.0) * r * 0.18);
}

void vertex() {
	part = COLOR;
	belly_side = NORMAL.y;
	vec4 own = INSTANCE_CUSTOM;
	float fold = round_ > 0.0 ? swims : own.a;
	float out_ = max(abs(VERTEX.x) - shoulder, 0.0) * step(0.001, part.g);
	float side = sign(VERTEX.x);
	float busy = mix(1.0, smoothstep(glide * 2.0 - 1.2, glide * 2.0 - 0.8, sin(TIME * 0.7 + own.r * 31.0)), step(0.01, glide));
	float a = (sin(TIME * beat * TAU + own.r * 40.0 - part.g * 0.9) * 0.62 * busy + 0.12) * (1.0 - fold);
	vec3 open_ = vec3(side * (min(abs(VERTEX.x), shoulder) + out_ * cos(a)), VERTEX.y + out_ * sin(a), VERTEX.z);
	vec3 shut = vec3(side * (min(abs(VERTEX.x), shoulder) * 1.18 + out_ * 0.04), VERTEX.y * 0.8 - VERTEX.z * 0.12 * step(0.001, part.g), VERTEX.z * 0.9 + out_ * 0.62);
	VERTEX = mix(open_, shut, fold) * grown;
	if (round_ > 0.0) {
		float t = TIME * speed / round_ + own.r * TAU;
		vec3 here = way(t, own);
		vec3 ahead = normalize(way(t + 0.03, own) - here);
		vec3 right = normalize(cross(ahead, vec3(0.0, 1.0, 0.0)));
		vec3 up = normalize(cross(right, ahead) + right * lean);
		right = normalize(cross(ahead, up));
		mat3 turn = mat3(right, up, -ahead);
		VERTEX = here + turn * VERTEX;
		VERTEX.y += swims * sin(TIME * 1.6 + own.r * 20.0) * 0.012;
		NORMAL = turn * NORMAL;
	}
}

void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;     // as it was modelled, whichever side is seen
	vec3 c = mix(back, belly, part.r);
	c = mix(c, tip, part.b);
	c = mix(c, bill, 1.0 - part.a);
	c *= 0.86 + 0.14 * smoothstep(0.2, 0.6, fract(part.g * 9.0));
	ALBEDO = c;
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
	BACKLIGHT = c * 0.4;
}"""

const FLIT := """shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform float beat = 9.0;
uniform float dart = 0.0;
uniform float awake = 1.0;
varying vec3 tint;
varying float edge;
void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	float t = TIME * mix(0.55, 0.42, dart) + own.a * 60.0;
	float hold = floor(t);
	vec3 a = fract(sin(vec3(hold, hold + 7.0, hold + 13.0) * 12.9898 + own.a * 91.0) * 43758.5453) - 0.5;
	vec3 b = fract(sin(vec3(hold + 1.0, hold + 8.0, hold + 14.0) * 12.9898 + own.a * 91.0) * 43758.5453) - 0.5;
	float go = mix(smoothstep(0.0, 1.0, fract(t)), smoothstep(0.55, 0.85, fract(t)), dart);
	vec3 reach = vec3(3.4, 1.1, 3.4) * mix(1.0, 1.3, dart);
	vec3 here = mix(a, b, go) * reach;
	here += vec3(sin(TIME * 2.3 + own.a * 50.0), sin(TIME * 5.1 + own.a * 20.0) * 0.8, cos(TIME * 1.9 + own.a * 30.0)) * mix(0.16, 0.02, dart);
	vec2 d = normalize((b - a).xz + vec2(0.001));
	float flap = sin(TIME * beat * TAU + own.a * 30.0);
	float up = mix(0.35 + flap * 0.95, flap * 0.35, dart) * step(0.004, abs(VERTEX.x));
	vec3 v = vec3(VERTEX.x * cos(up), VERTEX.y + abs(VERTEX.x) * sin(up), VERTEX.z) * awake;
	VERTEX = here + vec3(-d.y * v.x - d.x * v.z, v.y, d.x * v.x - d.y * v.z);
	NORMAL = vec3(0.0, 1.0, 0.0);
	tint = own.rgb;
	edge = COLOR.r;
}
void fragment() {
	ALBEDO = mix(tint, vec3(0.10, 0.07, 0.09), edge);
	BACKLIGHT = tint * 0.45 * (1.0 - edge);
	ROUGHNESS = mix(0.75, 0.25, step(0.5, dart));
}"""

const GLOW := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float awake = 1.0;
varying float lit;
void vertex() {
	float own = INSTANCE_CUSTOM.a;
	float t = TIME * 0.23 + own * 60.0;
	vec3 here = vec3(sin(t * 1.7 + own * 9.0) * 1.9, 0.25 + sin(t * 2.6 + own * 5.0) * 0.55, cos(t * 1.3 + own * 14.0) * 1.9);
	lit = smoothstep(-0.2, 0.7, sin(TIME * (0.9 + own * 0.5) + own * 80.0)) * awake;
	vec3 at = (MODELVIEW_MATRIX * vec4(here, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(at + VERTEX * (0.6 + 0.4 * lit), 1.0);
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(1.0, 0.86, 0.42) * (smoothstep(0.24, 0.0, d) * 1.6 + pow(max(1.0 - d, 0.0), 3.0) * 0.4) * lit;
}"""

static var _meshes := {}

var player: CharacterBody3D
var groups: Array[GroundBirds] = []
var _day: Array[Node3D] = []        # out in the light, when it isn't raining
var _night: Array[Node3D] = []
var _day_paint: Array[ShaderMaterial] = []
var _night_paint: ShaderMaterial
var _wait := 0.0


func _ready() -> void:
	for r: Array in ROUNDS:
		_round(r[0], r[1], r[2], r[3], {"speed": r[4], "apart": r[5], "beat": r[6], "glide": r[7]}, 420.0 if r[0] != "swallow" else 190.0)
	for d: Array in DUCKS:
		_round("duck", Vector3(d[0].x, Island.SEA_LEVEL + 0.05, d[0].y), d[1], d[2], {"speed": 0.45, "apart": Vector2(7, 0), "beat": 0.0, "glide": 0.0, "lean": 0.0, "swims": 1.0}, 130.0)
	_flitting()
	for s: Array in SITTING:
		var group := GroundBirds.new()
		group.kind = s[0]
		group.home = s[1]
		group.count = s[2]
		group.player = player
		add_child(group)
		groups.append(group)
	_look()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.5
		_look()


static func daylight() -> float:
	var h := Town.hour()
	return smoothstep(5.2, 6.2, h) * smoothstep(19.8, 18.8, h) * (1.0 - Weather.amount("rain"))


func _look() -> void:
	var day := daylight()
	for n in _day:
		n.visible = day > 0.02
	for m in _day_paint:
		m.set_shader_parameter("awake", day)
	var h := Town.hour()
	var night := maxf(smoothstep(19.2, 20.4, h), smoothstep(5.0, 4.0, h)) * (1.0 - Weather.amount("rain"))
	_night_paint.set_shader_parameter("awake", night)
	for n in _night:
		n.visible = night > 0.02


static func paint(kind: String) -> ShaderMaterial:
	var k: Array = KINDS[kind]
	var m := ShaderMaterial.new()
	m.shader = Shade.of(BIRD)
	for i in 4:
		m.set_shader_parameter(["back", "belly", "tip", "bill"][i], k[7 + i])
	m.set_shader_parameter("shoulder", k[0] * 0.10)
	return m


func _round(kind: String, at: Vector3, count: int, wide: float, how: Dictionary, seen: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([kind, at])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = bird(kind)
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, Color(0.3 - absi(i - count / 2) * 0.004, 0.5, 0.5, 0) if how.apart == Vector2.ZERO else Color(rng.randf(), rng.randf(), rng.randf(), 0))
	var paint_ := paint(kind)
	paint_.set_shader_parameter("round_", wide)
	paint_.set_shader_parameter("grown", GROWN[kind])
	for key: String in how:
		paint_.set_shader_parameter(key, how[key])
	if how.apart == Vector2.ZERO:        # a wedge: each a little behind and beside the one in front
		paint_.set_shader_parameter("apart", Vector2(26, 0))
		for i in count:
			mm.set_instance_custom_data(i, Color(0.3 - absi(i - count / 2) * 0.005, 0.5 + (i - count / 2) * 0.075, 0.5, 0))
	var flock := MultiMeshInstance3D.new()
	flock.multimesh = mm
	flock.material_override = paint_
	flock.position = at
	var reach := wide * 1.5 + 14.0
	flock.custom_aabb = AABB(Vector3(-reach, -14, -reach), Vector3(reach * 2.0, 28, reach * 2.0))
	flock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flock.visibility_range_end = seen
	add_child(flock)
	_day.append(flock)


func _flitting() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var paints := {}
	for kind: String in ["butterfly", "dragonfly", "firefly"]:
		var m := ShaderMaterial.new()
		m.shader = Shade.of(GLOW if kind == "firefly" else FLIT)
		if kind == "dragonfly":
			m.set_shader_parameter("dart", 1.0)
			m.set_shader_parameter("beat", 17.0)
		paints[kind] = m
	_day_paint.append_array([paints.butterfly, paints.dragonfly])
	_night_paint = paints.firefly
	var tints := {"butterfly": [Color("f7a8c4"), Color("ffd873"), Color("a9b8ff"), Color("ffffff"), Color("ff9e5e")], "dragonfly": [Color("2f9fb0"), Color("4a6fd0"), Color("c04a50")], "firefly": [Color.WHITE]}
	for f: Array in FLITTING:
		for n in f[3]:
			var at := Vector2.INF
			for go in 12:
				var p: Vector2 = f[1] + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * f[2]
				var wet := Island.height(p.x, p.y) < Island.SEA_LEVEL
				if not wet or f[0] == "dragonfly":
					at = p
					break
			if at == Vector2.INF:
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = _small(f[0])
			mm.instance_count = EACH
			var ground := maxf(Island.height(at.x, at.y), Island.SEA_LEVEL)
			for i in EACH:
				var off := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.3, 5.5)
				var y := maxf(Island.height(at.x + off.x, at.y + off.y), Island.SEA_LEVEL)
				mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (1.0 if f[0] == "firefly" else rng.randf_range(1.2, 1.8))), Vector3(off.x, y - ground + 1.25, off.y)))
				var tint: Color = tints[f[0]][rng.randi() % tints[f[0]].size()]
				mm.set_instance_custom_data(i, Color(tint.srgb_to_linear(), rng.randf()))
			var cloud := MultiMeshInstance3D.new()
			cloud.multimesh = mm
			cloud.material_override = paints[f[0]]
			cloud.position = Vector3(at.x, ground, at.y)
			cloud.custom_aabb = AABB(Vector3(-13, -4, -13), Vector3(26, 9, 26))
			cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cloud.visibility_range_end = 85.0 if f[0] == "firefly" else 60.0
			add_child(cloud)
			(_night if f[0] == "firefly" else _day).append(cloud)


## A bird of one kind, wings out, flying toward -Z. Colour: red how much belly, green how far out along
## the wing, blue the dark of tips and tail, alpha 0 on the bill.
static func bird(kind: String) -> ArrayMesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var k: Array = KINDS[kind]
	var l: float = k[0]
	var neck: float = k[6]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# the body: rings from the tail to the end of the bill [z, y, half width]
	var rings := [[0.36, 0.01, 0.012], [0.26, 0.0, 0.055], [0.12, -0.012, 0.105], [-0.04, -0.018, 0.128], [-0.16, -0.004, 0.108], [-0.25 - neck * 0.2, 0.022, 0.066 - neck * 0.04], [-0.31 - neck * 0.85, 0.036, 0.070 - neck * 0.045], [-0.37 - neck, 0.040, 0.070 - neck * 0.05], [-0.425 - neck, 0.030, 0.045 - neck * 0.03], [-0.44 - neck, 0.026, 0.020], [-0.55 - neck * 1.25, 0.012, 0.003]]
	var around := 10
	for i in rings.size() - 1:
		for j in around:
			for c: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var ring: Array = rings[i + c[0]]
				var a: float = TAU * (j + c[1]) / around
				var n := Vector3(cos(a), sin(a), 0.0)
				st.set_normal(n)
				st.set_color(Color(smoothstep(0.35, -0.25, n.y), 0, 0, 0.0 if i >= rings.size() - 2 else 1.0))
				st.add_vertex(Vector3(n.x * ring[2], ring[1] + n.y * ring[2] * 0.95, ring[0]) * l)
	# the tail, a fan of five feathers
	var tail: float = k[4]
	for f in 5:
		var w0 := (f - 2.5) / 2.5
		var w1 := (f - 1.5) / 2.5
		var end := func(w: float) -> Vector3: return Vector3(w * (0.055 * l + tail * 0.34), 0.012 * l, 0.27 * l + tail * (1.0 - k[5] * (1.0 - absf(w)) - 0.18 * absf(w) * (1.0 - k[5])))
		for v: Array in [[Vector3(w0 * 0.03, 0.012, 0.24) * l, 0.1], [end.call(w0), 0.75], [end.call(w1), 0.75], [Vector3(w0 * 0.03, 0.012, 0.24) * l, 0.1], [end.call(w1), 0.75], [Vector3(w1 * 0.03, 0.012, 0.24) * l, 0.1]]:
			st.set_normal(Vector3.UP)
			st.set_color(Color(0.1, 0, v[1], 1))
			st.add_vertex(v[0])
	# the wings: forward to the wrist, then swept back, with the ends of the feathers along the back edge
	var steps := 9
	var half: float = k[1] * 0.5
	var at := func(t: float, c: float, s: float) -> Vector3:
		var chord: float = k[2] * (1.0 - pow(t, 2.4) * k[3]) * sqrt(maxf(1.0 - pow(t, 7.0), 0.02))
		var front: float = -0.11 * l - k[2] * 0.42 * sin(minf(t / 0.42, 1.0) * PI / 2.0) + maxf(t - 0.42, 0.0) * k[1] * 0.5 * (0.18 + 0.42 * k[3])
		return Vector3(s * (0.07 * l + t * half), 0.035 * l + sin(c * PI) * k[2] * 0.09 - t * t * half * 0.06, front + c * chord)
	for s: float in [-1.0, 1.0]:
		for i in steps:
			for j in 3:
				for c: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
					var t: float = float(i + c[0]) / steps
					var ch: float = (j + c[1]) / 3.0
					var p: Vector3 = at.call(t, ch, s)
					if j + c[1] == 3 and c[0] == 0:         # a notch between one feather and the next
						p.z -= k[2] * 0.10
					st.set_normal(Vector3(0.0, 1.0, -0.3 + ch * 0.6).normalized())
					st.set_color(Color(0.06, 0.02 + t * 0.98, smoothstep(0.62, 0.95, t) * 0.9 + smoothstep(0.5, 1.0, ch) * 0.28, 1))
					st.add_vertex(p)
	_meshes[kind] = st.commit()
	return _meshes[kind]


static func _small(kind: String) -> ArrayMesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if kind == "firefly":
		for v: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_uv(v)
			st.add_vertex(Vector3(v.x - 0.5, v.y - 0.5, 0) * 0.5)
		_meshes[kind] = st.commit()
		return _meshes[kind]
	var wings := [[Vector2(0.0, -0.012), [Vector2(0.018, -0.045), Vector2(0.046, -0.058), Vector2(0.062, -0.046), Vector2(0.058, -0.022), Vector2(0.040, -0.002), Vector2(0.0, 0.004)]],
		[Vector2(0.0, 0.004), [Vector2(0.034, 0.002), Vector2(0.046, 0.018), Vector2(0.038, 0.038), Vector2(0.020, 0.042), Vector2(0.0, 0.016)]]]
	if kind == "dragonfly":
		wings = [[Vector2(0.0, -0.012), [Vector2(0.03, -0.024), Vector2(0.066, -0.024), Vector2(0.072, -0.016), Vector2(0.05, -0.008), Vector2(0.0, -0.006)]],
			[Vector2(0.0, 0.0), [Vector2(0.03, -0.004), Vector2(0.062, 0.002), Vector2(0.064, 0.010), Vector2(0.04, 0.013), Vector2(0.0, 0.006)]]]
	for s: float in [-1.0, 1.0]:
		for w: Array in wings:
			var mid := Vector2.ZERO
			for p: Vector2 in w[1]:
				mid += p / w[1].size()
			for i in w[1].size():
				for v: Array in [[mid, 0.0], [w[1][i], 0.55 if kind == "butterfly" else 0.2], [w[1][(i + 1) % w[1].size()], 0.55 if kind == "butterfly" else 0.2]]:
					st.set_color(Color(v[1], 0, 0))
					st.add_vertex(Vector3(maxf(v[0].x, 0.0045) * s, 0.0, v[0].y) * 1.25)
	var back := 0.085 if kind == "dragonfly" else 0.03
	for q: Array in [[Vector3(-0.0035, 0, -0.03), Vector3(0.0035, 0, -0.03), Vector3(0, 0, back)], [Vector3(0, -0.0035, -0.03), Vector3(0, 0.0035, -0.03), Vector3(0, 0, back)]]:
		for v: Vector3 in q:
			st.set_color(Color(0.15 if kind == "dragonfly" else 0.95, 0, 0))
			st.add_vertex(v * 1.25)
	_meshes[kind] = st.commit()
	return _meshes[kind]
