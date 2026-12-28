class_name SoftFall
extends Node3D
## Stardust that bears the witch down from the air. A small circle of hers turns under her feet, two ribbons of
## light wind up round her with stars between them, and some of it stays hanging in the sky where she came
## through. It all goes quicker when she hurries, and opens on the ground like a flower when she lands.

const GOLD := Color(1.0, 0.60, 0.14)
const ROSE := Color(1.0, 0.36, 0.56)
const LILAC := Color(0.58, 0.42, 1.0)
const STARS := 110
const FEET := 0.62             # how wide the circle under her is
const BLOOM := 1.15            # seconds that the one on the ground goes on for

const RIBBON := """shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float held = 0.0;
uniform float hurry = 0.0;
uniform float time = 0.0;
uniform vec3 a : source_color;
uniform vec3 b : source_color;
void fragment() {
	float up = UV.x;
	float across = abs(UV.y - 0.5) * 2.0;
	float core = smoothstep(0.30, 0.0, across);
	float veil = pow(1.0 - across, 1.6);
	float flow = 0.62 + 0.38 * sin(up * 17.0 - time * 7.0);
	float thread = 0.75 + 0.25 * sin(UV.y * 34.0 + up * 9.0);
	float ends = smoothstep(0.0, 0.16, up) * smoothstep(1.0, 0.55, up);
	float grown = smoothstep(up - 0.25, up, held * 1.25);
	ALBEDO = mix(mix(a, b, smoothstep(0.1, 0.8, up)), vec3(1.0, 0.93, 0.78), core * 0.8) * 1.12;
	ALPHA = clamp((veil * 0.75 * thread + core * 0.75) * flow * ends * grown * mix(0.75, 1.0, hurry), 0.0, 1.0);
}"""
const SWIRL := """shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float held = 0.0;
uniform float hurry = 0.0;
uniform float time = 0.0;
varying float shine;
void vertex() {
	vec4 luck = INSTANCE_CUSTOM;
	float h = fract(luck.x + time * (0.22 + 0.20 * luck.y));
	float wide = mix(0.42, 1.02, smoothstep(0.0, 0.45, h)) * mix(1.0, 0.72, smoothstep(0.6, 1.0, h)) * (0.82 + 0.42 * luck.z);
	float turn = luck.w * 6.28318 + h * 5.2 + time * 0.8;
	vec3 at = vec3(cos(turn) * wide, mix(-0.30, 2.75, h), sin(turn) * wide);
	float twinkle = 0.62 + 0.38 * sin(time * 6.0 * (0.6 + luck.y) + luck.z * 40.0);
	float big = mix(0.028, 0.10, luck.y * luck.y) * smoothstep(0.0, 0.14, h) * smoothstep(1.0, 0.7, h) * twinkle * held * mix(step(luck.z, 0.6), 1.0, hurry);
	float tilt = luck.w * 1.2 - 0.6;
	vec2 q = mat2(vec2(cos(tilt), sin(tilt)), vec2(-sin(tilt), cos(tilt))) * VERTEX.xy * big;
	VERTEX = at + INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y;
	shine = twinkle;
}
void fragment() {
	ALBEDO = COLOR.rgb * (0.9 + 0.3 * shine);
}"""
const WAVE := """shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float open = 1.0;
uniform vec3 a : source_color;
uniform vec3 b : source_color;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p) + 0.0001;
	float at = mix(0.10, 0.94, 1.0 - pow(1.0 - open, 2.4));
	float petals = 0.045 * sin(atan(p.y, p.x) * 8.0) * smoothstep(0.1, 0.6, open);
	float line = smoothstep(0.13, 0.0, abs(r - at - petals));
	float inner = smoothstep(at, at - 0.55, r) * 0.22;
	ALBEDO = mix(mix(a, b, smoothstep(0.2, 0.9, r)), vec3(1.0, 0.9, 0.7), 0.25) * 1.5;
	ALPHA = clamp(line * 0.26 + inner * 0.5, 0.0, 1.0) * pow(1.0 - open, 1.4) * step(r, 1.0);
}"""

static var _band: ArrayMesh

var _ribbons: Array[MeshInstance3D] = []
var _swirl: MultiMeshInstance3D
var _circle: MeshInstance3D
var _halos: Array[MeshInstance3D] = []
var _tail: GPUParticles3D
var _burst: GPUParticles3D
var _lamp: OmniLight3D
var _wave: MeshInstance3D
var _seal: MeshInstance3D
var _held := 0.0
var _hurry := 0.0
var _time := 0.0
var _open := 1.0
var _landed := Vector3.ZERO


func _ready() -> void:
	top_level = true
	for k in 3:
		var ribbon := _drawn(_winding(), RIBBON)
		ribbon.set_meta("turn", [0.0, PI, PI / 2][k])
		ribbon.scale = [Vector3.ONE, Vector3.ONE, Vector3(1.22, 0.82, 1.22)][k]
		ribbon.material_override.set_shader_parameter("a", [GOLD, ROSE, LILAC][k])
		ribbon.material_override.set_shader_parameter("b", [ROSE, LILAC, GOLD][k])
		_ribbons.append(ribbon)
	_swirl = _stars()
	_circle = Arcane.seal(GOLD)
	add_child(_circle)
	for k in 2:
		var halo := Arcane.seal(GOLD.lerp(ROSE, k * 0.6), true)
		add_child(halo)
		_halos.append(halo)
	_tail = _motes(120, 2.4)
	var hang := _tail.process_material as ParticleProcessMaterial
	hang.emission_ring_radius = 0.7
	hang.emission_ring_inner_radius = 0.15
	hang.emission_ring_height = 1.6
	hang.initial_velocity_max = 0.25
	hang.spread = 180.0
	hang.gravity = Vector3(0, -0.22, 0)
	_burst = _motes(130, 1.9)
	_burst.one_shot = true
	_burst.explosiveness = 0.94
	var out := _burst.process_material as ParticleProcessMaterial
	out.emission_ring_radius = 0.55
	out.emission_ring_inner_radius = 0.30
	out.emission_ring_height = 0.05
	out.radial_velocity_min = 1.4
	out.radial_velocity_max = 3.6
	out.direction = Vector3.UP
	out.spread = 30.0
	out.initial_velocity_min = 0.5
	out.initial_velocity_max = 1.9
	out.gravity = Vector3(0, -0.8, 0)
	out.scale_min = 0.6
	out.scale_max = 2.0
	out.damping_min = 1.6
	out.damping_max = 2.6
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.78, 0.55)
	_lamp.omni_range = 4.5
	_lamp.light_energy = 0.0
	_lamp.visible = false
	add_child(_lamp)
	var flat := PlaneMesh.new()
	flat.size = Vector2(5.6, 5.6)
	_wave = _drawn(flat, WAVE)
	_wave.material_override.set_shader_parameter("a", GOLD)
	_wave.material_override.set_shader_parameter("b", ROSE)
	_seal = Arcane.seal(GOLD)
	add_child(_seal)
	for one: Node3D in _ribbons + _halos + [_swirl, _circle, _wave, _seal]:
		one.visible = false


## A band of light once and a half round, close at the feet and wider where it opens.
static func _winding() -> ArrayMesh:
	if _band == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		const MANY := 72
		for k in MANY:
			for part: Array in [[0, 0.0], [1, 0.0], [0, 1.0], [1, 0.0], [1, 1.0], [0, 1.0]]:
				var up: float = float(k + part[0]) / MANY
				var turn := up * TAU * 1.45
				var wide := lerpf(0.40, 0.98, smoothstep(0.0, 0.55, up)) * lerpf(1.0, 0.80, smoothstep(0.7, 1.0, up))
				var thick := 0.34 * sin(PI * clampf(up * 0.9 + 0.08, 0.0, 1.0))
				st.set_uv(Vector2(up, part[1]))
				st.add_vertex(Vector3(cos(turn) * wide, -0.15 + up * 2.75 + (part[1] - 0.5) * thick, sin(turn) * wide))
		_band = st.commit()
	return _band


func _drawn(mesh: Mesh, code: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = Shade.of(code)
	mi.material_override = mat
	add_child(mi)
	return mi


func _stars() -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = SpellLight.star()
	mm.instance_count = STARS
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in STARS:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_color(i, [GOLD, GOLD, ROSE, LILAC, Color(1.0, 0.86, 0.55)][i % 5])
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var out := MultiMeshInstance3D.new()
	out.multimesh = mm
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4))
	var mat := ShaderMaterial.new()
	mat.shader = Shade.of(SWIRL)
	out.material_override = mat
	add_child(out)
	return out


func _motes(many: int, long: float) -> GPUParticles3D:
	var out := GPUParticles3D.new()
	out.amount = many
	out.lifetime = long
	out.emitting = false
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.visibility_aabb = AABB(Vector3(-8, -6, -8), Vector3(16, 50, 16))
	var way := SpellLight._motes(0.0, 0.3, Vector3.ZERO)
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	way.emission_ring_axis = Vector3.UP
	way.scale_min = 0.35
	way.scale_max = 1.5
	var dyes := GradientTexture1D.new()
	dyes.gradient = Gradient.new()
	dyes.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	dyes.gradient.colors = PackedColorArray([GOLD, ROSE, LILAC, Color(1.0, 0.86, 0.55)])
	dyes.gradient.offsets = PackedFloat32Array([0.0, 0.4, 0.62, 0.8])
	way.color_initial_ramp = dyes
	out.process_material = way
	out.draw_pass_1 = SpellLight._star_of(0.075)
	out.material_override = SpellLight.paint(Color.WHITE)
	add_child(out)
	return out


## Called every frame: where her feet are, whether it bears her, and whether she hurries.
func follow(at: Vector3, on: bool, hurry: bool, delta: float) -> void:
	if on and _held == 0.0:
		Sound.at("silk", at, -9.0, 0.05, 600)
	_held = move_toward(_held, 1.0 if on else 0.0, delta * (1.8 if on else 2.6))
	_hurry = move_toward(_hurry, 1.0 if on and hurry else 0.0, delta * 3.0)
	_time += delta * lerpf(0.75, 1.7, _hurry)
	if _held > 0.0:
		global_position = at
	var there := _held > 0.0
	for one: Node3D in _ribbons + _halos + [_swirl, _circle]:
		one.visible = there
	_tail.emitting = on
	_tail.amount_ratio = lerpf(0.35, 1.0, _hurry)
	_lamp.visible = there or _open < 1.0
	_lamp.position = Vector3(0, 0.7, 0)
	_lamp.light_energy = maxf(_held * lerpf(0.3, 0.5, _hurry), pow(1.0 - _open, 2.0) * 1.0)
	if there:
		for ribbon: MeshInstance3D in _ribbons:
			ribbon.rotation.y = ribbon.get_meta("turn") - _time * 1.5
		for mat: ShaderMaterial in _ribbons.map(func(r: MeshInstance3D) -> Material: return r.material_override) + [_swirl.material_override]:
			mat.set_shader_parameter("held", _held)
			mat.set_shader_parameter("hurry", _hurry)
			mat.set_shader_parameter("time", _time)
		var wide := FEET * (0.7 + 0.3 * _held) * lerpf(1.0, 1.25, _hurry)
		_circle.transform = Transform3D(Basis().scaled(Vector3(wide, 1, wide)), Vector3(0, -0.10, 0))
		Arcane._say(_circle, _held, _held, 0.25 * _hurry, _time * 1.2)
		for k in 2:                                          # rings that go up past her, one after the other
			var up := fposmod(_time * 0.42 + k * 0.5, 1.0)
			var close := lerpf(0.55, 0.95, sin(PI * up))
			_halos[k].transform = Transform3D(Basis().scaled(Vector3(close, 1, close)), Vector3(0, up * 2.5, 0))
			Arcane._say(_halos[k], 1.0, sin(PI * up) * _held * 0.75, 0.2, _time * (1.6 if k else -1.6))
	if _open < 1.0:
		_open = minf(_open + delta / BLOOM, 1.0)
		_wave.global_position = _landed + Vector3(0, 0.09, 0)
		_wave.material_override.set_shader_parameter("open", _open)
		var reach := 1.7 * (0.55 + 0.45 * (1.0 - pow(1.0 - _open, 3.0)))
		_seal.global_transform = Transform3D(Basis().scaled(Vector3(reach, 1, reach)), _landed + Vector3(0, 0.07, 0))
		Arcane._say(_seal, clampf(_open * 5.0, 0.0, 1.0), 1.0 - smoothstep(0.45, 1.0, _open), pow(1.0 - _open, 3.0), _open * 1.6)
	_wave.visible = _open < 1.0
	_seal.visible = _open < 1.0


## She sets her feet down.
func land(at: Vector3) -> void:
	global_position = at
	_landed = at
	_open = 0.0
	_burst.restart()
	Sound.at("wish", at, -13.0, 0.05, 300)
