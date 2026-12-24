class_name StarFlock
extends Node3D
## The small ones: seven dragons no longer than a cart, going round and round over something for the fun of
## it; and the slow kind of falling stars that they came down as.

const MANY := 7
const RAIN := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform float now = 0.0;
uniform float show = 1.0;
uniform float tall = 150.0;
varying vec3 tint;
varying float k;
void vertex() {
	vec3 dir = normalize(vec3(0.34, -1.0, 0.22));
	k = fract(INSTANCE_CUSTOM.r + now * (0.014 + INSTANCE_CUSTOM.g * 0.016));
	vec3 head = MODEL_MATRIX[3].xyz + dir * k * tall;
	head.x += sin(now * 0.7 + INSTANCE_CUSTOM.r * 40.0) * 1.2;
	vec3 look = normalize(head - CAMERA_POSITION_WORLD);
	vec3 side = normalize(cross(dir, look));
	vec3 at = head + side * VERTEX.x * 3.4 - dir * (VERTEX.y + 0.42) * 13.0;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	tint = mix(vec3(1.0, 0.82, 0.52), mix(vec3(0.66, 0.82, 1.0), vec3(1.0, 0.70, 0.88), INSTANCE_CUSTOM.b), step(0.4, INSTANCE_CUSTOM.b));
}
void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
	float head = exp(-dot(vec2(p.x * 9.0, (p.y - 0.08) * 60.0), vec2(p.x * 9.0, (p.y - 0.08) * 60.0)) * 3.0);
	float glint = exp(-(abs(p.x) * 26.0 + abs(p.y - 0.08) * 22.0));
	float tail = exp(-abs(p.x) * 34.0 / (1.05 - p.y)) * smoothstep(0.06, 0.12, p.y) * pow(1.0 - p.y, 2.2) * 0.5;
	ALBEDO = (tint * (tail + glint) + vec3(1.0, 0.97, 0.9) * head) * show * smoothstep(0.0, 0.08, k) * smoothstep(1.0, 0.86, k);
}"""

const DOME := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform float show = 0.0;
varying float glow;
varying vec3 tint;
void vertex() {
	vec4 at = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	float big = 5.5 + 17.0 * INSTANCE_CUSTOM.g;
	VERTEX = at.xyz + vec3(VERTEX.xy * big, 0.0);
	glow = 0.65 + 0.35 * sin(TIME * (0.8 + INSTANCE_CUSTOM.b * 2.0) + INSTANCE_CUSTOM.r * 50.0);
	tint = mix(vec3(0.72, 0.84, 1.0), vec3(1.0, 0.88, 0.72), INSTANCE_CUSTOM.b);
}
void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	float core = exp(-dot(p, p) * 60.0);
	float cross_ = (exp(-(p.x * 5.0 + p.y * 46.0)) + exp(-(p.y * 5.0 + p.x * 46.0))) * 0.7;
	ALBEDO = tint * (core * 1.4 + cross_) * glow * show * smoothstep(1.0, 0.8, max(p.x, p.y));
}"""

var middle := Vector3.ZERO
var wide := 42.0
var here := 0.0              # how much of them there is, 0 to 1
var _small: Array = []       # [holder, dragon, phase, how far out, how high, pace, off on its own]
var _rain: MultiMeshInstance3D
var _time := 0.0


func hatch() -> void:
	for i in MANY:
		var holder := Node3D.new()
		var it := SkyDragon.new()
		it.scale = Vector3.ONE * (0.24 + 0.035 * (i % 3))
		it.speed = 8.0
		holder.add_child(it)
		add_child(holder)
		it.shine([0.75, 0.35, 0.55, 0.85, 0.25, 0.65, 0.45][i])
		_small.append([holder, it, i * TAU / MANY, 0.65 + 0.12 * (i % 4), (i % 3) * 5.0 - 3.0, 0.20 + 0.015 * (i % 5), false])


## Falling slowly, over all of this.
func rain(over: Vector3, across: float) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = 260
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in mm.instance_count:
		var p := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * across
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(p.x - 24.0, rng.randf_range(-14, 14), p.y - 16.0)))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), 0))
	_rain = MultiMeshInstance3D.new()
	_rain.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = RAIN
	mat.set_shader_parameter("show", 0.0)
	_rain.material_override = mat
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain.custom_aabb = AABB(Vector3(-across - 80, -200, -across - 80), Vector3(across * 2 + 160, 260, across * 2 + 160))
	add_child(_rain)
	_rain.global_position = over


func pour(to: float, seconds: float) -> void:
	if _rain:
		var mat: ShaderMaterial = _rain.material_override
		var from: float = mat.get_shader_parameter("show")
		create_tween().tween_method(func(k: float): mat.set_shader_parameter("show", k), from, to, seconds)


## One of them comes down to look at somebody.
func visit(at: Vector3, facing: float, seconds: float) -> void:
	var one: Array = _small[0]
	one[6] = true
	var holder: Node3D = one[0]
	var from := holder.global_position
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(k: float):
		var p := from.lerp(at, k) + Vector3(0, sin(k * PI) * 5.0, 0)
		var way := at - from
		holder.global_position = p
		holder.global_rotation.y = lerp_angle(atan2(-way.x, -way.z), facing, smoothstep(0.7, 1.0, k)), 0.0, 1.0, seconds)
	tw.parallel().tween_property(one[1], "rest", 1.0, 0.9).set_delay(seconds - 0.8)
	tw.parallel().tween_property(one[1], "low", 0.55, 2.0).set_delay(seconds)


func away() -> void:
	if not _small.is_empty() and _small[0][6]:
		_small[0][6] = false
		create_tween().tween_property(_small[0][1], "rest", 0.0, 1.0)
		_small[0][1].low = 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if _rain:
		_rain.material_override.set_shader_parameter("now", _time)
	for one: Array in _small:
		if one[6]:
			continue
		var a: float = one[2] + _time * one[5]
		var r: float = wide * one[3] * (1.0 + 0.16 * sin(_time * 0.23 + one[2]))
		var goal := middle + Vector3(cos(a) * r, one[4] + sin(_time * 0.5 + one[2] * 2.0) * 4.0 + (1.0 - here) * 60.0, sin(a) * r)
		var holder: Node3D = one[0]
		var was := holder.global_position
		holder.global_position = goal if was.distance_to(goal) > 120.0 else was.lerp(goal, 1.0 - exp(-2.0 * delta))
		var way := holder.global_position - was
		if way.length() > 0.002:
			holder.global_rotation = Vector3(clampf(atan2(way.y, Vector2(way.x, way.z).length()), -0.6, 0.6), atan2(-way.x, -way.z), -0.32)
		one[1].climb = clampf(way.y / maxf(delta, 0.001) * 0.1, -0.5, 0.6)
