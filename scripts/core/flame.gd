class_name Flame
extends MeshInstance3D
## A fire's own light: tongues that lick upward and let go at the top. One card that turns to whoever is looking.

const CODE := """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec3 edge : source_color;
uniform vec3 heart : source_color;
uniform float own = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	vec3 to = INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz;
	vec3 right = normalize(vec3(to.z, 0.0, -to.x) + vec3(0.0001, 0.0, 0.0));
	float wide = length(MODEL_MATRIX[0].xyz);
	float tall = length(MODEL_MATRIX[1].xyz);
	vec3 at = MODEL_MATRIX[3].xyz + right * VERTEX.x * wide + vec3(0.0, VERTEX.y * tall, 0.0) + normalize(to) * wide * 0.12;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}
void fragment() {
	float up = 1.0 - UV.y;
	float t = TIME * 1.5 + own * 17.0;
	float sway = (noise(vec2(up * 2.2 - t * 1.3, own * 9.0)) - 0.5) * 0.55 * up;
	float x = (UV.x - 0.5) * 2.0 + sway;
	float lick = noise(vec2(x * 3.2 + own * 5.0, up * 2.6 - t * 1.9)) * 0.62 + noise(vec2(x * 7.0, up * 5.5 - t * 3.1 + own)) * 0.38;
	float body = 0.80 * pow(max(1.0 - up, 0.0), 0.62) * smoothstep(-0.10, 0.20, up);
	float in_ = body - abs(x) - (lick - 0.32) * (0.25 + up * 0.95);
	float lit = smoothstep(0.0, 0.16, in_);
	vec3 c = mix(edge, heart, smoothstep(0.08, 0.50, in_ + (0.35 - up) * 0.35));
	ALBEDO = c * 1.3;
	ALPHA = lit * 0.96;
}"""

static var _card: QuadMesh


## Its foot is at `at`.
static func lit(tall: float, wide: float, at: Vector3, edge := Color("ff7a24"), heart := Color("ffe7a0")) -> Flame:
	if _card == null:
		_card = QuadMesh.new()
		_card.center_offset = Vector3(0, 0.5, 0)
	var f := Flame.new()
	f.mesh = _card
	f.scale = Vector3(wide, tall, wide)
	f.position = at
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.extra_cull_margin = wide
	var m := ShaderMaterial.new()
	m.shader = Shade.of(CODE)
	m.set_shader_parameter("edge", edge)
	m.set_shader_parameter("heart", heart)
	m.set_shader_parameter("own", fmod(absf(at.x * 1.7 + at.z * 2.3 + tall), 1.0))
	f.material_override = m
	return f
