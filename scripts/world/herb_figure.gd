class_name HerbFigure
extends RefCounted
## The nine herbs of the Stillgarden, as tall as trees: stems, leaves and flowers drawn from a few numbers
## each. Leaves are green in their own way; what blooms has a light in it.

const PETALS := {
	"rosemary": [Color("9fb4ff"), Color("d6deff"), Color("b9d8a0")], "lavender": [Color("b48cff"), Color("d9c2ff"), Color("f0e6ff")], "chamomile": [Color("fffdf2"), Color("fff0b8"), Color("ffe27a")],
	"mint": [Color("a8f0c8"), Color("d8ffe6"), Color("f0c8ff")], "elder": [Color("fffaf0"), Color("fff2d8"), Color("ffffff")], "sage": [Color("c8b4f0"), Color("b8d0b0"), Color("e8e0ff")],
	"thyme": [Color("ff9cc8"), Color("ffc8e0"), Color("e8a0d8")], "mugwort": [Color("dfe8f4"), Color("c8d8ff"), Color("ffffff")], "rue": [Color("ffe27a"), Color("fff2b0"), Color("bfe0d8")]}
const LEAVES := {"rosemary": ["3f6a52", "8fb49a"], "lavender": ["5a7a68", "a8c4a8"], "chamomile": ["4f8a3c", "b4dc7a"], "mint": ["2f8a5a", "8fe0a8"], "elder": ["3f6e3a", "8fc06a"], "sage": ["6a8474", "c4d4bc"],
	"thyme": ["4a7048", "94bc74"], "mugwort": ["6f8890", "dbe8ec"], "rue": ["4a7a7c", "a8d0c4"]}


static func make(herb: String, tall: float) -> Node3D:
	var it := Node3D.new()
	var kit := Foliage.new()
	kit._blobs.frequency = 0.8
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(herb)
	var green := SurfaceTool.new()
	green.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bloom := SurfaceTool.new()
	bloom.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dark := Color(LEAVES[herb][0])
	var light := Color(LEAVES[herb][1])
	var tints: Array = PETALS[herb]
	match herb:
		"rosemary":
			for i in 11:
				var top := _stem(kit, green, rng, i, 11, tall, 0.9, 0.075, dark)
				for k in 26:
					var t := 0.12 + k / 26.0 * 0.88
					var p := _along(top, t)
					var a := k * 2.4
					_leaf(kit, green, p, Vector3(cos(a), 0.55, sin(a)), 0.55 * (1.15 - t * 0.6), 0.07, dark, light)
					if k % 3 == 1 and t > 0.4:
						kit._blob(bloom, p + Vector3(cos(a), 0.2, sin(a)) * 0.20, 0.10, tints[0], 0.1, tints[1], Vector3.ONE, Vector2i(7, 4))
		"lavender":
			for i in 17:
				var top := _stem(kit, green, rng, i, 17, tall * rng.randf_range(0.75, 1.0), 1.0, 0.045, dark)
				for k in 5:
					_leaf(kit, green, _along(top, 0.08 + k * 0.08), Vector3(cos(k * 2.4), 1.0, sin(k * 2.4)), 0.9, 0.07, dark, light)
				for k in 12:
					var t := 0.62 + k * 0.034
					var p := _along(top, t)
					for q in 5:
						var a := q * TAU / 5.0 + k * 0.5
						kit._blob(bloom, p + Vector3(cos(a), 0, sin(a)) * (0.17 - k * 0.008), 0.105 - k * 0.004, tints[0].darkened(0.1), 0.1, tints[1], Vector3(1, 1.25, 1), Vector2i(6, 4))
		"chamomile":
			for i in 13:
				var top := _stem(kit, green, rng, i, 13, tall * rng.randf_range(0.55, 1.0), 1.25, 0.05, dark)
				for k in 7:
					_leaf(kit, green, _along(top, 0.12 + k * 0.10), Vector3(cos(k * 2.4), 0.5, sin(k * 2.4)), 0.55, 0.05, dark, light)
				_daisy(kit, bloom, top[1], (top[1] - top[0]).normalized().lerp(Vector3.UP, 0.4), 0.52, 13, tints[0], tints[2])
		"mint":
			for i in 15:
				var top := _stem(kit, green, rng, i, 15, tall * rng.randf_range(0.6, 1.0), 0.95, 0.045, dark)
				for k in 8:
					var a := k * PI / 2.0 + i
					for s in 2:
						_leaf(kit, green, _along(top, 0.12 + k * 0.105), Vector3(cos(a + s * PI), 0.35, sin(a + s * PI)), 0.52 - k * 0.03, 0.19, dark, light)
				kit._blob(bloom, top[1], 0.12, tints[2], 0.2, tints[1], Vector3(1, 1.8, 1), Vector2i(7, 5))
		"elder":
			kit._tube(green, Vector3.ZERO, Vector3(0.15, tall * 0.34, 0.05), 0.42, 0.28, Color("6f5a4c"), Color("8a7260"), 10)
			for i in 9:
				var a := i * TAU / 9.0
				var from := Vector3(0.15, tall * (0.28 + 0.05 * (i % 3)), 0.05)
				var to := from + Vector3(cos(a) * rng.randf_range(1.5, 2.6), tall * rng.randf_range(0.28, 0.52), sin(a) * rng.randf_range(1.5, 2.6))
				kit._tube(green, from, to, 0.16, 0.05, Color("7a6454"), Color("8a7260"), 7)
				for k in 12:
					var b := k * 2.4
					_leaf(kit, green, from.lerp(to, 0.45 + k * 0.045), Vector3(cos(b), 0.1, sin(b)), 0.85, 0.20, dark, light)
				_lace(kit, bloom, to, 0.95, tints, rng)
				_lace(kit, bloom, from.lerp(to, 0.72) + Vector3(cos(a + 1.2), 0.5, sin(a + 1.2)) * 0.8, 0.65, tints, rng)
		"sage":
			for i in 9:
				var top := _stem(kit, green, rng, i, 9, tall * rng.randf_range(0.75, 1.0), 1.1, 0.06, dark)
				for k in 9:
					var a := k * 2.0
					_leaf(kit, green, _along(top, 0.06 + k * 0.065), Vector3(cos(a), 0.55, sin(a)), 0.85 - k * 0.05, 0.19, dark, light)
				for k in 8:
					for q in 4:
						var a := q * TAU / 4.0 + k * 0.8
						kit._blob(bloom, _along(top, 0.66 + k * 0.045) + Vector3(cos(a), 0, sin(a)) * 0.13, 0.10, tints[0], 0.1, tints[2], Vector3(1.3, 0.8, 1.3), Vector2i(6, 4))
		"thyme":
			for i in 34:
				var top := _stem(kit, green, rng, i, 34, tall * rng.randf_range(0.4, 0.95), 1.9, 0.03, dark)
				for k in 8:
					var a := k * 2.4
					_leaf(kit, green, _along(top, 0.12 + k * 0.10), Vector3(cos(a), 0.4, sin(a)), 0.19, 0.09, dark, light)
				for q in 5:
					var a := q * TAU / 5.0
					kit._blob(bloom, top[1] + Vector3(cos(a) * 0.09, (q % 2) * 0.09, sin(a) * 0.09), 0.085, tints[2], 0.1, tints[1], Vector3.ONE, Vector2i(6, 4))
		"mugwort":
			for i in 10:
				var top := _stem(kit, green, rng, i, 10, tall * rng.randf_range(0.75, 1.0), 0.95, 0.07, dark)
				for k in 15:
					var a := k * 2.4
					var p := _along(top, 0.08 + k * 0.058)
					for s in 3:
						_leaf(kit, green, p, Vector3(cos(a + (s - 1) * 0.5), 0.35, sin(a + (s - 1) * 0.5)), 0.75 - k * 0.03, 0.085, dark, light)
				for k in 16:
					var a := k * 2.4
					kit._blob(bloom, _along(top, 0.62 + k * 0.024) + Vector3(cos(a), 0.1, sin(a)) * (0.24 - k * 0.011), 0.066, tints[1], 0.1, tints[2], Vector3.ONE, Vector2i(6, 4))
		"rue":
			for i in 14:
				var top := _stem(kit, green, rng, i, 14, tall * rng.randf_range(0.6, 1.0), 1.0, 0.05, dark)
				for k in 8:
					var a := k * 2.4
					var p := _along(top, 0.15 + k * 0.09)
					for s in 3:
						kit._blob(green, p + Vector3(cos(a + (s - 1) * 0.7), 0.3, sin(a + (s - 1) * 0.7)) * 0.34, 0.12, dark, 0.05, light, Vector3(1.0, 0.35, 1.0), Vector2i(7, 4))
				_daisy(kit, bloom, top[1], Vector3.UP, 0.26, 4, tints[0], Color("8fae4a"))
	kit.free()
	it.add_child(_shown(green, 0.0))
	it.add_child(_shown(bloom, 0.34))
	return it


static func _shown(st: SurfaceTool, glow: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform float glow = 0.0;
varying float h;
void vertex() {
	h = VERTEX.y;
	vec3 root = MODEL_MATRIX[3].xyz;
	float t = TIME * 0.9 + root.x * 0.3 + VERTEX.x * 0.4;
	VERTEX.x += sin(t) * 0.018 * h * h * 0.35;
	VERTEX.z += cos(t * 0.8) * 0.012 * h * h * 0.35;
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = c;
	EMISSION = c * glow * (0.85 + 0.15 * sin(TIME * 1.3 + h)) + c * pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.5) * 0.35;
	BACKLIGHT = c * 0.25;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}"""
	mat.set_shader_parameter("glow", glow)
	mi.material_override = mat
	return mi


## One stem out of a clump: [foot, top], drawn a little bent.
static func _stem(kit: Foliage, st: SurfaceTool, rng: RandomNumberGenerator, i: int, of: int, tall: float, spread: float, thick: float, colour: Color) -> Array:
	var a := i * 2.39996
	var out := sqrt(float(i) / of)
	var foot := Vector3(cos(a), 0, sin(a)) * out * spread * 0.55
	var top := foot + Vector3(cos(a) * out * spread * 0.85, tall * (1.0 - out * 0.18), sin(a) * out * spread * 0.85) + Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.15, 0.15))
	var mid := (foot + top) / 2.0 + Vector3(cos(a), 0, sin(a)) * -0.10
	kit._tube(st, foot, mid, thick, thick * 0.8, colour.darkened(0.15), colour, 6)
	kit._tube(st, mid, top, thick * 0.8, thick * 0.4, colour, colour.lightened(0.1), 6)
	return [foot, top, mid]


static func _along(stem: Array, t: float) -> Vector3:
	return stem[0].lerp(stem[2], t * 2.0) if t < 0.5 else stem[2].lerp(stem[1], minf(t, 1.0) * 2.0 - 1.0)


static func _leaf(_kit: Foliage, st: SurfaceTool, from: Vector3, way: Vector3, long: float, wide: float, dark: Color, light: Color) -> void:
	var d := way.normalized()
	var side := d.cross(Vector3.UP).normalized() * wide
	var mid := from + d * long * 0.45 + Vector3(0, long * 0.06, 0)
	var tip := from + d * long - Vector3(0, long * 0.10, 0)
	var n := side.cross(d).normalized()
	if n.y < 0.0:
		n = -n
	for tri: Array in [[from, mid + side, mid], [from, mid, mid - side], [mid + side, tip, mid], [mid, tip, mid - side]]:
		for k in 3:
			st.set_normal(n)
			st.set_color(dark.lerp(light, clampf(from.distance_to(tri[k]) / long, 0.0, 1.0)))
			st.add_vertex(tri[k])


static func _daisy(kit: Foliage, st: SurfaceTool, at: Vector3, up: Vector3, r: float, petals: int, colour: Color, heart: Color) -> void:
	var u := up.normalized().cross(Vector3.RIGHT).normalized()
	var v := up.normalized().cross(u)
	for i in petals:
		var a := i * TAU / petals
		var d := u * cos(a) + v * sin(a)
		var side := (v * cos(a) - u * sin(a)) * r * (0.24 if petals > 6 else 0.5)
		var mid := at + d * r * 0.6 + up * 0.03
		var tip := at + d * r - up * r * 0.10
		for tri: Array in [[at, mid - side, mid + side], [mid - side, tip, mid + side]]:
			for p: Vector3 in tri:
				st.set_normal(up)
				st.set_color(colour)
				st.add_vertex(p)
	kit._blob(st, at + up * 0.05, r * 0.32, heart.darkened(0.1), 0.15, heart, Vector3(1, 0.75, 1), Vector2i(9, 6))


## A flat head of a hundred little flowers.
static func _lace(kit: Foliage, st: SurfaceTool, at: Vector3, r: float, tints: Array, rng: RandomNumberGenerator) -> void:
	for i in 34:
		var a := i * 2.39996
		var out := sqrt(i / 34.0) * r
		kit._blob(st, at + Vector3(cos(a) * out, 0.24 - out * 0.16 + rng.randf_range(-0.03, 0.03), sin(a) * out), 0.115, tints[1], 0.2, tints[0], Vector3(1.0, 0.6, 1.0), Vector2i(6, 3))
