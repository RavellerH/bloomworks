class_name Academy
extends MeshInstance3D
## The great school itself, a long way off behind the dormitory island: towers, bridges and domes, most of it
## haze. One mesh, seen and never visited.

const PLACE := Vector3(165, -48, -350)
const PAINT := """shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform vec3 haze : source_color = vec3(0.76, 0.83, 0.90);
uniform vec3 sun : source_color = vec3(1.0, 0.90, 0.78);
uniform float day = 1.0;
varying vec3 n;
varying float up;
void vertex() { n = normalize(MODEL_NORMAL_MATRIX * NORMAL); up = VERTEX.y; }
void fragment() {
	float lit = max(dot(n, normalize(vec3(0.62, 0.42, 0.66))), 0.0);
	vec3 c = pow(COLOR.rgb, vec3(2.2)) * mix(vec3(0.10, 0.13, 0.26), mix(vec3(0.52, 0.56, 0.74), sun, lit), max(day, 0.12));
	c = mix(c, haze, mix(0.86, 0.22, smoothstep(-10.0, 90.0, up)));
	float window = step(COLOR.a, 0.75);
	ALBEDO = mix(c, vec3(1.0, 0.72, 0.36) * mix(1.25, 0.95, day), window * mix(1.0, 0.55, day));
}"""
const STONE := Color("cfc3cf")
const ROOF := Color("6c6a96")
const LAMP := Color(1.0, 0.8, 0.45, 0.5)

var _paint := ShaderMaterial.new()


func _init() -> void:
	_paint.shader = Shade.of(PAINT)
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position = PLACE
	scale = Vector3(1.15, 1.0, 0.8)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	TownKit.tube(st, Vector3(0, -70, 0), Vector3(0, -14, 0), 74, 112, STONE.darkened(0.30), 22)
	for tier: Array in [[-14.0, 6.0, 104.0, 26], [6.0, 27.0, 78.0, 22], [27.0, 52.0, 52.0, 18], [52.0, 78.0, 28.0, 14]]:
		TownKit.tube(st, Vector3(0, tier[0], 0), Vector3(0, tier[1], 0), tier[2], tier[2] * 0.97, STONE, tier[3])
		TownKit.tube(st, Vector3(0, tier[1], 0), Vector3(0, tier[1] + 2.0, 0), tier[2] * 1.01, tier[2] * 1.01, STONE.lightened(0.2), tier[3])
		var many := int(tier[2] / 4.6)
		for k in many:                    # round every terrace: tower, hall, tower
			var a := TAU * (k + 0.35 * rng.randf()) / many
			var out := Vector3(cos(a), 0, sin(a))
			var foot: Vector3 = out * tier[2] * 0.97 + Vector3(0, tier[0], 0)
			var r := rng.randf_range(2.6, 5.4) * (1.35 if k % 5 == 0 else 1.0)
			var tall: float = (tier[1] - tier[0]) + rng.randf_range(8.0, 26.0) * (1.3 if k % 5 == 0 else 1.0)
			_tower(st, rng, foot, r, tall, k % 7 == 3)
			_lights(st, out * tier[2] * 0.985 + Vector3(0, tier[0] + 9.0, 0), out.rotated(Vector3.UP, 0.10), 3)
	_tower(st, rng, Vector3(0, 78, 0), 11.0, 46.0, false)
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		_tower(st, rng, Vector3(cos(a) * 17.0, 74, sin(a) * 17.0), 3.6, 26.0 + 5.0 * (k % 3), false)
	for side: Array in [[-1.0, 74.0, 0.0, 20.0], [1.0, 62.0, 18.0, 16.0]]:      # the bridges, and what they lead to
		var from := Vector3(side[0] * 100.0, 3.0, side[2])
		var to := from + Vector3(side[0] * side[1], -2.0, 10.0)
		for k in 9:
			var a := from.lerp(to, k / 9.0)
			var b := from.lerp(to, (k + 1) / 9.0)
			TownKit.tube(st, a, b, 2.4, 2.4, STONE, 6)
			TownKit.tube(st, a.lerp(b, 0.5) - Vector3(0, 60, 0), a.lerp(b, 0.5), 1.7, 1.5, STONE.darkened(0.12), 6)
		TownKit.tube(st, to + Vector3(side[0] * 14.0, -60, 0), to + Vector3(side[0] * 14.0, 0, 0), 9.0, side[3], STONE.darkened(0.28), 12)
		for k in 4:
			var a := TAU * k / 4.0 + 0.6
			_tower(st, rng, to + Vector3(side[0] * 14.0 + cos(a) * side[3] * 0.6, 0, sin(a) * side[3] * 0.6), 4.0, 18.0 + 9.0 * k, k == 1)
	mesh = st.commit()


static func _tower(st: SurfaceTool, rng: RandomNumberGenerator, foot: Vector3, r: float, tall: float, dome: bool) -> void:
	var top := foot + Vector3(0, tall, 0)
	var stone := STONE.lightened(rng.randf_range(-0.05, 0.12))
	TownKit.tube(st, foot, top, r, r * 0.92, stone, 9)
	TownKit.tube(st, top, top + Vector3(0, 1.6, 0), r * 1.18, r * 1.18, stone.lightened(0.15), 9)
	if dome:
		TownKit.ball(st, top + Vector3(0, 1.4, 0), Vector3(r * 1.12, r * 1.25, r * 1.12), ROOF.lightened(0.18), 10)
		TownKit.tube(st, top + Vector3(0, r, 0), top + Vector3(0, r * 2.2, 0), 0.5, 0.02, ROOF, 5)
	else:
		TownKit.tube(st, top + Vector3(0, 1.5, 0), top + Vector3(0, 1.5 + r * rng.randf_range(2.8, 4.2), 0), r * 1.22, 0.02, ROOF.lightened(rng.randf_range(0.0, 0.14)), 9)
	for k in 2:
		_lights(st, foot + Vector3(0, tall * (0.62 + 0.2 * k), 0), Vector3(0, 0, 1).rotated(Vector3.UP, rng.randf_range(-0.9, 0.9)) * r, 1)


## Small lit windows, on the side that is looked at.
static func _lights(st: SurfaceTool, at: Vector3, out: Vector3, many: int) -> void:
	var n := out.normalized()
	var across := Vector3.UP.cross(n) * 0.55
	for k in many:
		var c := at + out * (1.0 if out.length() > 1.5 else 0.6) + n * 0.25 + across * 7.0 * (k - (many - 1) * 0.5)
		var p := [c - across - Vector3(0, 1.3, 0), c + across - Vector3(0, 1.3, 0), c + across + Vector3(0, 1.3, 0), c - across + Vector3(0, 1.3, 0)]
		TownKit.tri(st, p[0], p[1], p[2], n, LAMP)
		TownKit.tri(st, p[0], p[2], p[3], n, LAMP)


func tint(haze: Color, day: float) -> void:
	_paint.set_shader_parameter("haze", haze)
	_paint.set_shader_parameter("day", day)
