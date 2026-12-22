class_name DragonBody
extends Node3D
## The old dragon's own body, grown back round her bones at the end of Chapter Seven: neck, flanks
## and tail along the spine, folded wings, paws and a crest. `fill` closes it from the tail to the
## nose, 0 nothing to 1 whole. One mesh; the vertex colours carry the belly (r), the place along
## her (g), what is wing or crest (b) and which of those two (a).

const AROUND := 20
const SKIN := """shader_type spatial;
render_mode cull_disabled;
uniform float fill = 0.0;
varying vec3 at;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { at = VERTEX; }
void fragment() {
	float edge = (1.0 - COLOR.g) * 0.86 + noise(at.xz * 0.9 + at.y * 0.7) * 0.12;
	if (edge > fill) discard;
	vec2 g = UV;
	g.x += step(1.0, mod(g.y, 2.0)) * 0.5;
	vec2 c = fract(g) - vec2(0.5, 0.15);
	float scale = 1.0 - smoothstep(0.38, 0.62, length(c * vec2(1.0, 0.8)));
	vec3 back = mix(vec3(0.20, 0.23, 0.52), vec3(0.30, 0.40, 0.72), noise(at.xz * 0.35));
	vec3 skin = mix(back, vec3(0.90, 0.78, 0.62), COLOR.r);
	skin *= mix(1.0, 0.80 + 0.26 * scale, (1.0 - COLOR.b) * step(0.001, UV.y));
	ALBEDO = mix(skin, mix(vec3(0.86, 0.42, 0.56), vec3(0.45, 0.50, 0.86), COLOR.a), COLOR.b);
	ROUGHNESS = 0.62;
	SPECULAR = 0.4;
	RIM = 0.35;
	RIM_TINT = 0.6;
	EMISSION = vec3(1.0, 0.86, 0.58) * (1.0 - smoothstep(0.0, 0.06, fill - edge)) * step(fill, 0.985) * 2.2;
}
"""

var spine: Array[Vector3] = []
var ground := 0.0
var head := Transform3D()
var fill := 0.0: set = _set_fill
var _skin: ShaderMaterial
var _details: Node3D
var _bodies: Array[StaticBody3D] = []
var _st: SurfaceTool


func _ready() -> void:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_trunk()
	_head()
	for s: float in [-1.0, 1.0]:
		_wing(s)
		_legs(s)
	_crest()
	_st.index()
	_st.generate_normals()
	var body := MeshInstance3D.new()
	body.mesh = _st.commit()
	_skin = ShaderMaterial.new()
	_skin.shader = Shader.new()
	_skin.shader.code = SKIN
	body.material_override = _skin
	add_child(body)
	_details = Node3D.new()
	_details.transform = head
	add_child(_details)
	for s: float in [-1.0, 1.0]:
		var nostril := Palette.cyl(0.10, 0.13, 0.1, Color("2b2848"), Vector3(s * 0.36, 0.52, 4.0))
		nostril.rotation.x = 1.0
		_details.add_child(nostril)
	for i in range(1, spine.size(), 3):
		var solid := StaticBody3D.new()
		solid.collision_mask = 0
		solid.set_meta("piece_key", "town")
		var shape := CollisionShape3D.new()
		var ball := SphereShape3D.new()
		ball.radius = _girth(i)
		shape.shape = ball
		solid.position = _core(i)
		solid.add_child(shape)
		add_child(solid)
		_bodies.append(solid)
	fill = 0.0


func _set_fill(value: float) -> void:
	fill = value
	if _skin == null:
		return
	visible = value > 0.001
	_skin.set_shader_parameter("fill", value)
	_details.visible = value > 0.97
	for solid in _bodies:
		solid.collision_layer = 1 if value > 0.97 else 0


func _along(i: float) -> float:
	return i / (spine.size() - 1.0)


## Half her width at a joint of the spine.
func _girth(i: int) -> float:
	var reach := (spine[i].y - ground + 0.4) / 1.6
	return maxf(reach * 1.18, 1.0) * lerpf(1.0, 0.22, smoothstep(0.66, 1.0, _along(i)))


func _core(i: int) -> Vector3:
	return spine[i] - Vector3(0, _girth(i) * 0.76, 0)


func _ahead(i: int) -> Vector3:
	return (spine[mini(i + 1, spine.size() - 1)] - spine[maxi(i - 1, 0)]).normalized()


func _across(i: int) -> Vector3:
	var d := _ahead(i)
	return Vector3(-d.z, 0, d.x).normalized()


func _point(at: Vector3, tone: Color, uv := Vector2.ZERO) -> void:
	_st.set_color(tone)
	_st.set_uv(uv)
	_st.add_vertex(at)


## A sheet of quads between rows of [position, colour, uv].
func _sheet(rows: Array) -> void:
	for i in rows.size() - 1:
		for k in rows[i].size() - 1:
			for p: Array in [rows[i][k], rows[i + 1][k], rows[i][k + 1], rows[i][k + 1], rows[i + 1][k], rows[i + 1][k + 1]]:
				_point(p[0], p[1], p[2])


func _trunk() -> void:
	var rows := []
	var walked := 0.0
	for i in spine.size():
		if i > 0:
			walked += spine[i].distance_to(spine[i - 1])
		var row := []
		var r := _girth(i)
		var across := _across(i)
		for k in AROUND + 1:
			var a := TAU * k / AROUND - PI / 2.0
			var at := _core(i) + across * cos(a) * r * 1.06 + Vector3.UP * sin(a) * r
			at.y = maxf(at.y, ground - 0.35)
			row.append([at, Color(smoothstep(-0.25, -0.62, sin(a)), _along(i), 0.0, 0.0), Vector2(26.0 * k / AROUND, walked * 1.5 + 1.0)])
		rows.append(row)
	_sheet(rows)
	_ball(Transform3D(Basis.IDENTITY, _core(0)), _girth(0) * 1.04, Vector3(1.06, 1.0, 1.06), Color(0, 0, 0, 0))
	_ball(Transform3D(Basis.IDENTITY, _core(spine.size() - 1)), _girth(spine.size() - 1) * 1.3, Vector3(1.5, 1.0, 1.5), Color(0, 1, 1, 0))


func _ball(place: Transform3D, radius: float, squash: Vector3, tone: Color, at := Vector3.ZERO, belly := false) -> void:
	var rows := []
	for i in 11:
		var row := []
		var up := PI * i / 10.0
		for k in 19:
			var a := TAU * k / 18.0
			var n := Vector3(sin(up) * cos(a), cos(up), sin(up) * sin(a))
			var c := tone
			if belly:
				c.r = smoothstep(-0.05, -0.5, n.y)
			row.append([place * (at + n * radius * squash), c, Vector2(k * radius * 1.4, i * radius * 1.3 + 1.0)])
		rows.append(row)
	_sheet(rows)


func _head() -> void:
	var tone := Color(0, 0, 0, 0)
	_ball(head, 1.5, Vector3(1.07, 0.88, 1.24), tone, Vector3(0, 0.5, 0), true)
	_ball(head, 1.0, Vector3(1.12, 0.82, 2.14), tone, Vector3(0, 0.05, 2.2), true)
	_ball(head, 0.9, Vector3(1.14, 0.42, 2.36), Color(1, 0, 0, 0), Vector3(0, -0.80, 1.7))
	for s: float in [-1.0, 1.0]:
		_ball(head, 0.34, Vector3(1.0, 0.7, 1.25), tone, Vector3(s * 0.36, 0.42, 3.62))   # nostril ridges
		_ball(head, 0.42, Vector3(1.0, 0.42, 1.5), tone, Vector3(s * 0.80, 1.46, 0.70))    # brows
		for k in 3:   # a frill behind the jaw
			_spike(head, Vector3(s * 1.3, 0.35 - k * 0.42, -0.5), Vector3(s * (2.2 - k * 0.2), 0.7 - k * 0.6, -1.8 + k * 0.2), 0.36, Color(0, 0, 1, 0))


## A cone from `base` to `tip`.
func _spike(place: Transform3D, base: Vector3, tip: Vector3, radius: float, tone: Color) -> void:
	var d := (tip - base).normalized()
	var side := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var up := side.cross(d)
	for k in 8:
		var a := TAU * k / 8.0
		var b := TAU * (k + 1) / 8.0
		_point(place * (base + (side * cos(a) + up * sin(a)) * radius), tone)
		_point(place * (base + (side * cos(b) + up * sin(b)) * radius), tone)
		_point(place * tip, tone)


func _crest() -> void:
	for i in range(1, spine.size() - 1):
		var r := _girth(i)
		var tall := 0.55 + r * 0.42
		var top := _core(i) + Vector3(0, r * 0.94, 0)
		_spike(Transform3D.IDENTITY, top, top + Vector3(0, tall, 0) + _ahead(i) * tall * 0.75, 0.16 + r * 0.1, Color(0, _along(i), 1, 0))


## A wing folded along her side: the arm on top, the skin hanging in scallops, and its fingers.
func _wing(s: float) -> void:
	var rows := []
	var steps := 36
	for j in steps + 1:
		var u := float(j) / steps
		var f := lerpf(7.0, 24.0, u)
		var i := int(f)
		var core := _core(i).lerp(_core(i + 1), f - i)
		var r := lerpf(_girth(i), _girth(i + 1), f - i)
		var across := _across(i).lerp(_across(i + 1), f - i).normalized() * s
		var high := core + across * r * 0.86 + Vector3(0, r * 0.66 + 1.5 * pow(sin(minf(u * 2.4, 1.0) * PI * 0.5), 0.8) * (1.0 - u) + 0.2, 0)
		var low := core + across * (r * 1.22 + 0.35)
		low.y = lerpf(high.y, ground + 0.7, smoothstep(0.0, 0.16, u) * (0.92 - 0.5 * u)) + absf(sin(u * PI * 5.0)) * 0.7
		var row := []
		for k in 7:
			var v := k / 6.0
			row.append([high.lerp(low, v) + across * sin(v * PI) * 0.45, Color(0, _along(f), 1.0, 1.0 - 0.45 * v), Vector2.ZERO])
		rows.append(row)
		if j > 0:
			_limb(rows[j - 1][0][0], high, 0.34 * (1.0 - u * 0.6), Color(0, _along(f), 0, 0))
		if j % 7 == 0 and j > 0 and j < steps:
			for k in 6:
				_limb(row[k][0], row[k + 1][0], 0.13 - k * 0.014, Color(0, _along(f), 0, 0))
	_sheet(rows)


func _limb(a: Vector3, b: Vector3, radius: float, tone: Color) -> void:
	var d := (b - a).normalized()
	var side := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var up := side.cross(d)
	var rows := []
	for at: Vector3 in [a - d * radius * 0.3, b + d * radius * 0.3]:
		var row := []
		for k in 9:
			var t := TAU * k / 8.0
			row.append([at + (side * cos(t) + up * sin(t)) * radius, tone, Vector2.ZERO])
		rows.append(row)
	_sheet(rows)


func _legs(s: float) -> void:
	for leg: Array in [[5, 1.25, 1.9], [20, 1.9, 2.3]]:
		var i: int = leg[0]
		var r := _girth(i)
		var tone := Color(0, _along(i), 0, 0)
		var out := _across(i) * s
		var place := Transform3D(Basis(out, Vector3.UP, out.cross(Vector3.UP)), Vector3(_core(i).x, ground, _core(i).z))
		var ahead := signf(place.basis.z.dot(-_ahead(i)))
		_ball(place, leg[1], Vector3(0.8, 1.15, 1.25), tone, Vector3(r * 0.98, leg[1] * 0.85, 0))
		_ball(place, 0.72, Vector3(1.1, 0.72, 1.7), tone, Vector3(r * 1.12 + 0.7, 0.42, ahead * leg[2]))
		for k in 3:
			var x := r * 1.12 + 0.7 + (k - 1) * 0.48
			_ball(place, 0.34, Vector3(1.0, 0.85, 1.3), tone, Vector3(x, 0.3, ahead * (leg[2] + 1.05)))
			_spike(place, Vector3(x, 0.26, ahead * (leg[2] + 1.35)), Vector3(x, 0.05, ahead * (leg[2] + 1.95)), 0.13, Color(1, _along(i), 0, 0))
