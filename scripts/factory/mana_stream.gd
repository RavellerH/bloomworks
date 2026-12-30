class_name ManaStream
extends RefCounted
## A ribbon of light: sheets of it twist round the way that things go, held together by hoops of brass. All the
## light is one mesh and all the brass another, however long it is. Made from a path, as ArcPath gives it.
## On the ground it runs in a bed: that is solid, so a long line of them costs no more than any other thing.

const STEP := 0.3
const APART := 2.7                # from one hoop to the next
const ROUND := 0.56               # how wide a hoop is, from its middle
const BRASS := Color("d9b06a")
const COPPER := Color("d3936f")
const LIGHT := "shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
%s
uniform vec3 one : source_color = vec3(0.36, 0.86, 0.86);
uniform vec3 other : source_color = vec3(0.72, 0.48, 0.98);
uniform float speed = 1.5;
global uniform float noon;
varying float ends;
void vertex() {
	ends = COLOR.a;
	VERTEX += NORMAL * sin(UV.y * 1.3 - TIME * 1.1 + COLOR.r * 21.0) * 0.035 * ends;
}
void fragment() {
	float across = UV.x;
	float along = UV.y - TIME * speed;
	float edge = sin(across * 3.14159);
	float a;
	vec3 dye;
	if (COLOR.g > 0.5) {                          // a thread with letters on it
		float letter = runes(vec2(0.0), across, along * 0.0062832 * 2.6, 1000.0, 0.22, 0.56);
		float rim = 1.0 - smoothstep(0.02, 0.05, min(across, 1.0 - across));
		a = max(letter * 0.95, rim * 0.6);
		dye = mix(one, other, 0.5 + 0.5 * sin(UV.y * 0.5)) + 0.25;
	} else {
		float k = COLOR.r * 17.0;
		float silk = 0.5 + 0.5 * sin(across * 15.0 + sin(along * 0.9 + k) * 2.4 + k);
		float run = 0.5 + 0.5 * sin(along * 1.7 + across * 3.0 + k * 1.7);
		float spark = pow(0.5 + 0.5 * sin(along * 4.3 + k), 14.0) * silk;
		a = pow(edge, 1.3) * (0.20 + 0.42 * silk * silk + 0.16 * run) + spark * 0.35 * edge;
		dye = mix(one, other, clamp(0.5 + 0.5 * sin(UV.y * 0.42 + k + across * 1.6), 0.0, 1.0));
		dye = mix(dye, vec3(1.0), 0.30 * silk * silk + 0.45 * spark);
	}
	ALBEDO = pow(dye, vec3(mix(1.9, 1.5, noon))) * mix(0.62, 1.0, noon);     // the dark does the rest
	ALPHA = clamp(a * mix(0.72, 1.15, noon), 0.0, 1.0) * ends;
}"

const BED := "shader_type spatial;
uniform vec3 one : source_color = vec3(0.36, 0.86, 0.86);
uniform vec3 other : source_color = vec3(0.72, 0.48, 0.98);
uniform vec3 deep : source_color = vec3(0.10, 0.11, 0.30);
uniform float speed = 1.5;
global uniform float noon;
void fragment() {                                 // all of it comes round again every 2 m, the length of a square
	float across = UV.x;
	float along = (UV.y - TIME * speed) * 3.14159;
	float edge = sin(across * 3.14159);
	float light = 0.0;
	float hue = 0.0;
	for (int k = 0; k < 3; k++) {
		float f = float(k);
		float silk = 0.5 + 0.5 * sin(across * (9.0 + 4.0 * f) + sin(along + f * 2.1) * 1.7 + f * 1.9);
		float run = 0.5 + 0.5 * sin(along * (1.0 + f) + across * 4.0 + f * 2.3);
		light += pow(silk, 3.0) * (0.35 + 0.65 * run) * 0.52;
		hue += silk * 0.33;
	}
	float spark = pow(0.5 + 0.5 * sin(along * 3.0 + across * 21.0), 24.0) * 0.5;
	float v = fract((UV.y - TIME * speed) + abs(across - 0.5) * 0.62);
	float wide = fwidth(UV.y) + 0.008;
	float arrow = smoothstep(0.0, wide, v) * (1.0 - smoothstep(0.075, 0.075 + wide, v)) * (1.0 - smoothstep(0.24, 0.27, abs(across - 0.5)));
	arrow *= 1.0 - smoothstep(0.10, 0.35, fwidth(UV.y));
	vec3 dye = mix(one, other, clamp(hue + 0.25 * sin(along), 0.0, 1.0));
	light = clamp(light * pow(edge, 0.7) + spark * edge, 0.0, 1.0);
	ALBEDO = mix(deep, dye, light * 0.75);
	ALBEDO = mix(ALBEDO, vec3(1.0, 0.97, 0.90), arrow * 0.9);
	ROUGHNESS = 0.35;
	SPECULAR = 0.4;
	EMISSION = (dye * light + vec3(1.0, 0.95, 0.85) * arrow * 0.7) * mix(0.42, 0.30, noon);
}"
## Arrows that go up a lift, or down it.
const WAY := "shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 dye : source_color = vec3(1.0, 0.88, 0.54);
global uniform float noon;
void fragment() {
	float v = fract((UV.y - TIME * 0.7) * 1.25 + abs(UV.x - 0.5) * 0.55);
	float soft = fwidth(UV.y) * 1.25 + 0.01;
	float arrow = smoothstep(0.0, soft, v) * (1.0 - smoothstep(0.17, 0.17 + soft, v)) * (1.0 - smoothstep(0.46, 0.5, abs(UV.x - 0.5)));
	ALBEDO = dye * mix(0.75, 1.0, noon);
	ALPHA = arrow * 0.95 * smoothstep(0.0, 0.25, UV.y) * (1.0 - smoothstep(2.4, 2.65, UV.y));
}"
## How each ribbon shines, the quicker the richer.
const DYES := {
	"ribbon": ["5cdbdb", "b87afa"], "ribbon_mk2": ["5fe8a8", "5ab4f0"], "ribbon_mk3": ["ffd873", "f59a6c"], "ribbon_mk4": ["7df0dc", "5c86f2"],
	"ribbon_mk5": ["b49bff", "6f7df5"], "ribbon_mk6": ["ff9ed0", "9d7bff"],
}
## The ways through a square: [from, to], each the way a thing goes over it. -Z is ahead.
const WAYS := {
	"ribbon_splitter": [[Vector3(0, 0, 1), Vector3.ZERO], [Vector3.ZERO, Vector3(0, 0, -1)], [Vector3.ZERO, Vector3(-1, 0, 0)], [Vector3.ZERO, Vector3(1, 0, 0)]],
	"ribbon_sorter": [[Vector3(0, 0, 1), Vector3.ZERO], [Vector3.ZERO, Vector3(0, 0, -1)], [Vector3.ZERO, Vector3(-1, 0, 0)], [Vector3.ZERO, Vector3(1, 0, 0)]],
	"ribbon_merger": [[Vector3(0, 0, 1), Vector3.ZERO], [Vector3(-1, 0, 0), Vector3.ZERO], [Vector3(1, 0, 0), Vector3.ZERO], [Vector3.ZERO, Vector3(0, 0, -1)]],
}
const TOP := 0.385                # how high the light lies in its bed

static var _paint := {}


static func paint(speed := 1.5, one := Color("5cdbdb"), other := Color("b87afa"), bed := false) -> ShaderMaterial:
	var key := [speed, one, other, bed]
	if not _paint.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = _shader(bed)
		mat.set_shader_parameter("speed", speed)
		mat.set_shader_parameter("one", one)
		mat.set_shader_parameter("other", other)
		_paint[key] = mat
	return _paint[key]


static func _shader(bed: bool) -> Shader:
	if not _paint.has(bed):
		_paint[bed] = Shader.new()
		_paint[bed].code = BED if bed else LIGHT % Arcane.MARKS
	return _paint[bed]


## The light of a ribbon that's been painted.
static func dyed(was: ShaderMaterial, color: Color) -> ShaderMaterial:
	return paint(was.get_shader_parameter("speed"), color.lerp(Color.WHITE, 0.25), color, was.shader == _shader(true))


## The light in the bed of a ribbon, or of a square where ribbons meet or part.
static func bed(type: String) -> MeshInstance3D:
	var dye: Array = DYES.get(type, DYES.ribbon)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ways: Array = WAYS.get(type, [[Vector3(0, 0, 1), Vector3(0, 0, -1)]])
	for way: Array in ways:
		var ahead: Vector3 = (way[1] - way[0]).normalized()
		var side := ahead.cross(Vector3.UP) * 0.46
		var many := 10 if ways.size() == 1 else 1
		# where several meet each keeps to its own quarter, cut off slantwise
		for i in many:
			var row := []
			for k: float in [float(i) / many, float(i + 1) / many]:
				var at: Vector3 = way[0].lerp(way[1], k)
				var run := at.dot(ahead)
				for s: float in [-1.0, 1.0]:
					row.append([at + side * s, Vector2((s + 1.0) * 0.5, run)])
			if ways.size() > 1:
				var mouth: Array = [row[0], row[1]] if way[1] == Vector3.ZERO else [row[2], row[3]]
				var near := ahead * (-0.46 if way[1] == Vector3.ZERO else 0.46)
				var neck: Array = []
				for q: Array in mouth:
					var p: Vector3 = side * (q[1].x * 2.0 - 1.0) + near
					neck.append([p, Vector2(q[1].x, p.dot(ahead))])
				var first: Array = mouth + neck if way[1] == Vector3.ZERO else neck + mouth
				_face(st, [first[0], first[2], first[1], first[1], first[2], first[3]])
				var mid := [Vector3.ZERO, Vector2(0.5, 0.0)]
				_face(st, [neck[0], mid, neck[1]] if way[1] == Vector3.ZERO else [mid, neck[0], neck[1]])
			else:
				_face(st, [row[0], row[2], row[1], row[1], row[2], row[3]])
	var mi := MeshInstance3D.new()
	mi.name = "Light"
	mi.mesh = st.commit()
	mi.set_surface_override_material(0, paint(float(Factory.MACHINES.get(type, Factory.MACHINES.ribbon).get("speed", 1.5)), Color(dye[0]), Color(dye[1]), true))
	return mi


## The light in a lift, going up or down in it: sheets that wind about one another, and arrows on four sides.
static func lift(high: float, down: bool) -> Array[MeshInstance3D]:
	return [_rise(high, down), _arrows(high, down)]


static func _arrows(high: float, down: bool) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI / 2.0)
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]:
			st.set_normal(turn * Vector3.BACK)
			st.set_uv(Vector2(c.x, (1.0 - c.y if down else c.y) * (high - 0.35)))
			st.add_vertex(turn * Vector3((c.x - 0.5) * 0.52, 0.2 + c.y * (high - 0.35), 0.40))
	if not _paint.has(["way", down]):
		var mat := ShaderMaterial.new()
		mat.shader = Shader.new()
		mat.shader.code = WAY
		mat.set_shader_parameter("dye", Color("8fdcff") if down else Color("ffe08a"))
		_paint[["way", down]] = mat
	var mi := MeshInstance3D.new()
	mi.name = "Way"
	mi.mesh = st.commit()
	mi.material_override = _paint[["way", down]]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _rise(high: float, down: bool) -> MeshInstance3D:
	var way := []
	for i in roundi((high - 0.2) / 0.2) + 1:
		way.append(Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, high - 0.02 - i * 0.2 if down else 0.18 + i * 0.2, 0)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:
		_sheet(st, way, func(s: float) -> Array:
			var a := s * 1.5 + k * TAU / 5.0
			return [Vector2(cos(a), sin(a)) * 0.20, Vector2(-sin(a), cos(a)), 0.26], k / 5.0, false)
	var mi := _lit(st, 1.2)
	mi.name = "Rise"
	return mi


static func _face(st: SurfaceTool, corners: Array) -> void:
	for t in range(0, corners.size(), 3):
		var three := [corners[t], corners[t + 1], corners[t + 2]]
		if (three[1][0] - three[0][0]).cross(three[2][0] - three[0][0]).y > 0.0:      # seen from above
			three.reverse()
		for v: Array in three:
			st.set_normal(Vector3.UP)
			st.set_uv(v[1])
			st.add_vertex(v[0] + Vector3(0, TOP, 0))


## In the air: a stream one can look into, through whole hoops.
static func high(path: PackedVector3Array, speed := 1.5) -> Node3D:
	var root := Node3D.new()
	var way := _even(path)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:
		_sheet(st, way, func(s: float) -> Array:
			var a := s * (0.62 + 0.09 * k) + k * TAU / 5.0
			var r := 0.24 + 0.09 * sin(s * 0.8 + k * 1.9)
			return [Vector2(cos(a), sin(a)) * r, Vector2(-sin(a), cos(a)), 0.30 + 0.07 * sin(s * 0.55 + k)], k / 5.0, false)
	for k in 2:
		_sheet(st, way, func(s: float) -> Array:
			var a := -s * 0.50 + k * PI
			return [Vector2(cos(a), sin(a)) * (0.70 + 0.10 * sin(s * 0.45 + k * 2.0)), Vector2(-sin(a), cos(a)), 0.085], 0.3 + 0.4 * k, true)
	root.add_child(_lit(st, speed))
	var hoops := []
	var gone := APART * 0.35
	for i in way.size() - 1:
		gone += STEP
		if gone > APART:
			gone = 0.0
			hoop(hoops, way[i], ROUND * (1.0 + 0.14 * sin(i * 1.7)), TAU, i)
	root.add_child(GatheringView._joined(hoops))
	return root


static func _lit(st: SurfaceTool, speed: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = paint(speed)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## The same way in even steps, each with its own axes: -Z ahead and Y up.
static func _even(path: PackedVector3Array) -> Array:
	var curve := Curve3D.new()
	for p in path:
		curve.add_point(p)
	var long := curve.get_baked_length()
	var out := []
	for i in maxi(ceili(long / STEP), 2) + 1:
		var s := minf(i * STEP, long)
		var ahead := curve.sample_baked(minf(s + 0.15, long)) - curve.sample_baked(maxf(s - 0.15, 0.0))
		out.append(Transform3D(Basis.looking_at(ahead), curve.sample_baked(s)))
	return out


static func _sheet(st: SurfaceTool, way: Array, lies: Callable, seed: float, letters: bool) -> void:
	var from := []
	for i in way.size():
		var at: Array = lies.call(i * STEP)
		var fade := smoothstep(0.0, 1.0, minf(i, way.size() - 1 - i) * STEP / 0.9)
		var row := []
		for s: float in [-1.0, 0.0, 1.0]:
			var p: Vector2 = at[0] + at[1] * at[2] * s
			row.append([way[i] * Vector3(p.x, p.y, 0), way[i].basis * Vector3(-at[1].y, at[1].x, 0), Vector2((s + 1.0) * 0.5, i * STEP), Color(seed, 1.0 if letters else 0.0, 0, fade)])
		if i > 0:
			for k in 2:
				for v: Array in [from[k], row[k], from[k + 1], from[k + 1], row[k], row[k + 1]]:
					st.set_normal(v[1])
					st.set_uv(v[2])
					st.set_color(v[3])
					st.add_vertex(v[0])
		from = row


## A hoop of brass, or the upper half of one, with studs on it and a crystal at the top.
static func hoop(out: Array, at: Transform3D, wide: float, far: float, seed: int) -> void:
	var many := 18 if far > PI else 10
	for k in many:
		var a := far * (k + 0.5) / many
		var long := snappedf(wide * far / many + 0.03, 0.01)
		var turn := at * Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a), sin(a), 0) * wide)
		TeaHouse._block(out, Vector3(0.05, long, 0.13), BRASS if k % 3 else COPPER, turn)
		if k % 3 == seed % 3:
			TeaHouse._block(out, Vector3(0.08, 0.055, 0.055), Color("e0b765"), turn)
	for s: float in [-1.0, 1.0]:
		out.append([Palette.cyl_shape(0.0 if s > 0.0 else 0.055, 0.055 if s > 0.0 else 0.0, 0.17 if s > 0.0 else 0.08, Color("9fe6e0")), at * Transform3D(Basis(), Vector3(0, wide + 0.15 + (0.085 if s > 0.0 else -0.04), 0))])
