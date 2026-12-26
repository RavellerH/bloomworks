class_name LightChannel
extends Node3D
## The old channel from the front of the town to the Moon Gate: two rows of stones in the grass, there from the
## first day. Once the Gate is open the light runs in it, and what's poured into a Giving Bowl by its mouth goes to
## the Gate just the same (Warmth.at_gate). It lies flush with the ground: one walks over it, and builds over it.

const MOUTH := Vector2(13, -28)
const NEAR := 9.0                      # how near its mouth a bowl has to stand
const WAY := [MOUTH, Vector2(30, -32), Vector2(48, -31), Vector2(65, -33.5), Vector2(81.4, -40.2)]
const ROUND := 3.1
const HALF := 0.20                     # half as wide as the light
const FLOW := "
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform float lit = 0.0;      // how far it has come from the Gate, in metres
uniform float full = 0.0;     // something is on its way
uniform float long = 70.0;
varying float fog_way;
void fragment() {
	float s = UV.y;
	float run = 0.5 + 0.5 * sin(s * 2.1 - TIME * 3.4 + sin(s * 0.7) * 1.4);
	float glint = smoothstep(0.78, 1.0, 0.5 + 0.5 * sin(s * 5.3 - TIME * 6.0));
	float mid = 1.0 - pow(abs(UV.x * 2.0 - 1.0), 2.0);
	float on = smoothstep(long - lit - 1.5, long - lit, s) * step(0.01, lit);
	vec3 dry = vec3(0.105, 0.10, 0.145);
	vec3 blue = mix(vec3(0.05, 0.20, 0.42), vec3(0.22, 0.56, 0.84), run * mid);
	vec3 gold = mix(vec3(0.62, 0.27, 0.05), vec3(1.0, 0.62, 0.20), run * mid);
	vec3 light = mix(blue, gold, full * (0.35 + 0.65 * run)) + glint * mid * (0.08 + 0.16 * full);
	ALBEDO = mix(dry, light, on);
}
"

static var _line := PackedVector2Array()

var _mat := ShaderMaterial.new()
var _count: Label3D
var _hint: Label3D
var _lit := 0.0
var _full := 0.0
var _shown := -1.0


## The way of it, half a metre at a time.
static func line() -> PackedVector2Array:
	if _line.is_empty():
		var curve := Curve2D.new()
		for i in WAY.size():
			var a: Vector2 = WAY[maxi(i - 1, 0)]
			var b: Vector2 = WAY[mini(i + 1, WAY.size() - 1)]
			curve.add_point(WAY[i], (a - b) / 6.0, (b - a) / 6.0)
		_line = curve.tessellate_even_length(6, 0.5)
	return _line


static func at_mouth(p: Vector2) -> bool:
	return p.distance_to(MOUTH) < NEAR


## No tree is planted on it.
static func keeps(p: Vector2, margin := 0.0) -> bool:
	if p.distance_to(MOUTH) > 90.0:
		return false
	if p.distance_to(MOUTH) < ROUND + 3.0 + margin:
		return true
	for i in WAY.size() - 1:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, WAY[i], WAY[i + 1])) < 2.2 + margin:
			return true
	return false


static func _on(p: Vector2, up: float) -> Vector3:
	var h := -INF
	for off: Vector2 in [Vector2.ZERO, Vector2(0.4, 0), Vector2(-0.4, 0), Vector2(0, 0.4), Vector2(0, -0.4)]:
		h = maxf(h, Island.height(p.x + off.x, p.y + off.y))
	return Vector3(p.x, h + up, p.y)


func _ready() -> void:
	_mat.shader = Shader.new()
	_mat.shader.code = FLOW
	var way := line()
	_mat.set_shader_parameter("long", (way.size() - 1) * 0.5)
	var light := SurfaceTool.new()
	var stone := SurfaceTool.new()
	light.begin(Mesh.PRIMITIVE_TRIANGLES)
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in way.size() - 1:
		if way[i].distance_to(MOUTH) < ROUND - 0.2:
			continue
		var n := (way[i + 1] - way[maxi(i - 1, 0)]).normalized().orthogonal()
		var m := (way[mini(i + 2, way.size() - 1)] - way[i]).normalized().orthogonal()
		_strip(light, [_on(way[i], 0.05), _on(way[i + 1], 0.05)], [n * HALF, m * HALF], i * 0.5, 0.5)
		if i % 2 == 0:
			for side: float in [-1.0, 1.0]:
				_stone(stone, way[i] + n * side * (HALF + 0.17), n, rng)
	var ring := func(r: float, wide: float, up: float, from: float) -> void:
		for k in 48:
			var a := Vector2.from_angle(k * TAU / 48.0)
			var b := Vector2.from_angle((k + 1) * TAU / 48.0)
			_strip(light, [_on(MOUTH + a * r, up), _on(MOUTH + b * r, up)], [a * wide, b * wide], from + k * 0.09, 0.09)
	ring.call(ROUND - 0.25, 0.10, 0.09, 0.0)
	ring.call(1.75, 0.06, 0.09, 1.0)
	for k in 8:           # a moon between the rings, eight times: from new to full and back
		var a := Vector2.from_angle(k * TAU / 8.0)
		var c := MOUTH + a * 2.3
		var r := 0.12 + 0.09 * (1.0 - absf(k - 4) / 4.0)
		for j in 10:
			var u := Vector2.from_angle(j * TAU / 10.0) * r
			var v := Vector2.from_angle((j + 1) * TAU / 10.0) * r
			for p: Array in [[c, 0.5], [c + u, 0.1], [c + v, 0.1]]:
				light.set_uv(Vector2(p[1], 1.0 + k * 0.3))
				light.add_vertex(_on(p[0], 0.09))
	for k in 4:           # and from the rings to the middle
		var a := Vector2.from_angle(k * TAU / 4.0 + PI / 4.0)
		for j in 4:
			_strip(light, [_on(MOUTH + a * (0.5 + j * 0.3), 0.09), _on(MOUTH + a * (0.8 + j * 0.3), 0.09)], [a.orthogonal() * 0.045, a.orthogonal() * 0.045], j * 0.3, 0.3)
	var paving := SurfaceTool.new()
	paving.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 40:
		var a := Vector2.from_angle(k * TAU / 40.0)
		var b := Vector2.from_angle((k + 1) * TAU / 40.0)
		for j in 4:
			var r0 := ROUND * j / 4.0
			var r1 := ROUND * (j + 1) / 4.0
			for p: Vector2 in [a * r0, a * r1, b * r1, a * r0, b * r1, b * r0]:
				paving.set_normal(Vector3.UP)
				paving.set_uv((MOUTH + p) * 0.5)
				paving.add_vertex(_on(MOUTH + p, 0.055))
	for k in 30:
		_stone(stone, MOUTH + Vector2.from_angle(k * TAU / 30.0) * (ROUND + 0.1), Vector2.from_angle(k * TAU / 30.0), rng)
	paving.generate_tangents()
	for made: Array in [[light, _mat, 0.0], [stone, Palette.vertex_paint(), 0.0], [paving, Motifs.material("cobble", Color("cdbfae"), Color("f4e6dc"), 3), 0.0]]:
		var mi := MeshInstance3D.new()
		mi.mesh = made[0].commit()
		mi.material_override = made[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	_post()
	StoryState.changed.connect(_refresh)
	Warmth.warmed.connect(_on_warmed)
	_lit = 200.0 if _open() else 0.0
	_refresh()


func _strip(st: SurfaceTool, at: Array, wide: Array, s: float, more: float) -> void:
	var a: Vector3 = at[0]
	var b: Vector3 = at[1]
	var u := Vector3(wide[0].x, 0, wide[0].y)
	var v := Vector3(wide[1].x, 0, wide[1].y)
	for p: Array in [[a - u, 0.0, s], [b - v, 0.0, s + more], [b + v, 1.0, s + more], [a - u, 0.0, s], [b + v, 1.0, s + more], [a + u, 1.0, s]]:
		st.set_uv(Vector2(p[1], p[2]))
		st.add_vertex(p[0])


## An old kerbstone, not quite straight any more.
func _stone(st: SurfaceTool, at: Vector2, out: Vector2, rng: RandomNumberGenerator) -> void:
	var o := out.rotated(rng.randf_range(-0.09, 0.09)) * 0.13
	var l := out.orthogonal() * rng.randf_range(0.40, 0.47)
	var top := _on(at, rng.randf_range(0.08, 0.13))
	var c := [top + Vector3(-o.x - l.x, 0, -o.y - l.y), top + Vector3(o.x - l.x, 0, o.y - l.y), top + Vector3(o.x + l.x, 0, o.y + l.y), top + Vector3(-o.x + l.x, 0, -o.y + l.y)]
	var dye := Color("b9b2cc").lerp(Color("d6cbd8"), rng.randf())
	var face := func(q: Array, normal: Vector3) -> void:
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_color(dye)
			st.set_normal(normal)
			st.add_vertex(q[i])
	var way := 1.0 if (c[2] - c[0]).cross(c[1] - c[0]).y > 0.0 else -1.0
	if way < 0.0:
		c.reverse()
	face.call(c, Vector3.UP)
	for i in 4:
		var a: Vector3 = c[i]
		var b: Vector3 = c[(i + 1) % 4]
		var down := Vector3(0, 0.4, 0)
		var side := ((a + b) * 0.5 - top).slide(Vector3.UP).normalized()
		face.call([b, a, a - down, b - down], side)


## What it's for, on a stone beside it.
func _post() -> void:
	var at := Node3D.new()
	var p := MOUTH + Vector2(-3.4, -2.6)
	at.position = Vector3(p.x, Island.height(p.x, p.y) - 0.05, p.y)
	at.rotation.y = 0.5
	add_child(at)
	at.add_child(Palette.box(Vector3(1.9, 0.25, 0.6), Color("8d86a3"), Vector3(0, 0.12, 0)))
	at.add_child(Palette.box(Vector3(1.65, 1.15, 0.28), Color("cfc8dc"), Vector3(0, 0.80, 0)))
	at.add_child(Palette.box(Vector3(1.8, 0.12, 0.4), Color("e6bd62"), Vector3(0, 1.42, 0)))
	var title := _words(at, Vector3(0, 1.20, 0.15), 30, Color("4c4668"))
	title.text = "To the Moon Gate"
	_count = _words(at, Vector3(0, 0.94, 0.15), 54, Color("8a5a1c"))
	_hint = _words(at, Vector3(0, 0.54, 0.15), 25, Color("4c4668"))
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.8, 1.6, 0.5)
	shape.position.y = 0.75
	body.add_child(shape)
	at.add_child(body)


func _words(parent: Node3D, at: Vector3, size: int, dye: Color) -> Label3D:
	var l := Label3D.new()
	l.font_size = size
	l.pixel_size = 0.0028
	l.modulate = dye
	l.outline_size = 0
	l.position = at
	l.width = 540.0
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.visibility_range_end = 40.0
	parent.add_child(l)
	return l


## It wakes when the Gate has had its first bowl: then one has seen what the bowls are for.
static func _open() -> bool:
	return StoryState.has_flag("gate_open") and (StoryState.has_flag("bowl_set") or Warmth.total > 0.0)


func _refresh() -> void:
	if not _open():
		_lit = 0.0
	_hint.text = "Whatever's given here runs all the way there. Set down a Giving Bowl" if _open() else "The stones are dry"
	_shown = -1.0


func _on_warmed(cell: Vector2i, _amount: float) -> void:
	var p := Factory.cell_to_world(cell)
	if at_mouth(Vector2(p.x, p.z)):
		_full = 3.0


func _process(delta: float) -> void:
	if _open() and _lit < 199.0:
		if _lit == 0.0:
			Sound.at("spell", global_position + _on(WAY[-1], 1.0), -6.0)
		_lit = minf(_lit + delta * 14.0, 200.0)
	_full = maxf(_full - delta, 0.0)
	_mat.set_shader_parameter("lit", _lit)
	_mat.set_shader_parameter("full", clampf(_full, 0.0, 1.0))
	if _shown != Warmth.total:
		_shown = Warmth.total
		_count.text = "%s given" % Warmth.written(_shown) if _open() else ""
