class_name Traces
extends MultiMeshInstance3D
## What the witch leaves behind and carries with her: footprints in sand, snow and mud, wet ones on
## boards and stone, and how wet her clothes are.

const MOST := 220
const STRIDE := 0.62
const LASTS := {"sand": 55.0, "snow": 90.0, "mud": 45.0, "wet": 9.0}
const TINTS := {"sand": Color(0.42, 0.28, 0.13, 0.72), "snow": Color(0.34, 0.46, 0.72, 0.78), "mud": Color(0.20, 0.15, 0.10, 0.60), "wet": Color(0.14, 0.12, 0.16, 0.50)}
const DRYING := 50.0         # seconds till she is dry again
const SHADER := """shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled, specular_disabled;
uniform float now = 0.0;
varying flat vec4 print;      // when it was made, how long it lasts
void vertex() {
	print = INSTANCE_CUSTOM;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;      // a little toward the eye, so uneven ground doesn't swallow it
	w += normalize(CAMERA_POSITION_WORLD - w) * 0.14;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
float oval(vec2 p, vec2 at, vec2 size) { return 1.0 - smoothstep(0.75, 1.05, length((p - at) / size)); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float foot = max(oval(p, vec2(0.0, -0.36), vec2(0.72, 0.56)), oval(p, vec2(0.02, 0.62), vec2(0.52, 0.32)));
	float age = (now - print.x) / print.y;
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	ALPHA = COLOR.a * foot * (1.0 - smoothstep(0.55, 1.0, age)) * step(0.0, age);
}"""

var player: CharacterBody3D
var _next := 0
var _left := false
var _last := Vector3.INF
var _now := 0.0
var _shown := -1.0
var _roof := false
var _timer := 0.0


func _ready() -> void:
	top_level = true
	global_transform = Transform3D()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2(0.15, 0.33)
	quad.orientation = PlaneMesh.FACE_Y
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = MOST
	for i in MOST:
		multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -500, 0)))
		multimesh.set_instance_custom_data(i, Color(-9999, 1, 0, 0))
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = SHADER
	material_override = mat
	custom_aabb = AABB(Vector3(-600, -60, -600), Vector3(1200, 300, 1200))


func _physics_process(delta: float) -> void:
	_now += delta
	material_override.set_shader_parameter("now", _now)
	RenderingServer.global_shader_parameter_set("witch_at", Vector4(player.global_position.x, player.global_position.y, player.global_position.z, 0.0 if player.flying else 1.0))
	_soak(delta)
	if player.flying or player.swimming or player.resting != "" or not player.is_on_floor():
		_last = Vector3.INF
		return
	var here := player.global_position
	if _last == Vector3.INF:
		_last = here
	elif _last.distance_to(here) >= STRIDE:
		var way := (here - _last).normalized()
		_last = here
		step(here, way)


## One foot down at `at`, going `way`.
func step(at: Vector3, way: Vector3) -> void:
	var kind := _kind(at)
	_left = not _left
	if kind == "":
		return
	var up := player.get_floor_normal() if player.is_on_floor() else Vector3.UP
	var side := way.cross(up).normalized()
	var ahead := up.cross(side).normalized()
	var spot := at + side * (0.085 if _left else -0.085)
	multimesh.set_instance_transform(_next, Transform3D(Basis(side, up, -ahead), spot + up * 0.018))
	multimesh.set_instance_color(_next, TINTS[kind])
	multimesh.set_instance_custom_data(_next, Color(_now, LASTS[kind], 0, 0))
	_next = (_next + 1) % MOST


## What a foot leaves here: "sand", "snow", "mud", "wet" or nothing.
func _kind(at: Vector3) -> String:
	if at.y < Island.SEA_LEVEL + 0.02:
		return ""
	if player.soaked > 0.35:   # wet soles show on anything that was built
		var off := Vector2(at.x - Town.PLAZA.x, at.z - Town.PLAZA.z)
		if off.length() < Town.plaza_radius(off.angle()):
			return "wet"
		var hit := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.3, 0), at - Vector3(0, 0.4, 0), 1, [player.get_rid()]))
		if not hit.is_empty() and hit.collider is StaticBody3D:
			return "wet"
	var on_earth := absf(Island.height(at.x, at.z) - at.y) < 0.25
	if on_earth and Island.data != null:
		match Island.data.get_control_base_id(at):
			Biomes.Tex.SAND, Biomes.Tex.ASH:
				return "sand"
			Biomes.Tex.SNOW:
				return "snow"
			Biomes.Tex.MUD:
				return "mud"
			Biomes.Tex.PATH, Biomes.Tex.ROCK, Biomes.Tex.SANDSTONE:
				return "wet" if player.soaked > 0.35 else ""
	return ""


## Swimming soaks her at once, rain by and by, and she dries as she goes about.
func _soak(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.7
		var from := player.global_position + Vector3(0, 1.8, 0)
		_roof = not player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3(0, 9, 0), 1, [player.get_rid()])).is_empty()
	var rain := 0.0 if _roof else Weather.amount("rain")
	if player.swimming:
		player.soaked = minf(player.soaked + delta * 2.0, 1.0)
	elif rain > 0.3 and player.soaked < 0.7:
		player.soaked = minf(player.soaked + delta * rain / 45.0, 0.7)
	elif rain <= 0.3:
		player.soaked = maxf(player.soaked - delta / DRYING, 0.0)
	if absf(player.soaked - _shown) > 0.02:
		_shown = player.soaked
		player.wardrobe.soak(_shown)
