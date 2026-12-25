class_name TownKit
extends RefCounted
## What Moonwell dresses itself up in as it grows: garlands, lace, brass and slow light, all drawn into one
## SurfaceTool so that whatever a house has on is a single mesh. UV2.x says what a thing is made of (MATTE,
## BRASS, GLOW, GLASS), and one shader paints all four.

const MATTE := 0.0
const BRASS := 1.0
const GLOW := 2.0
const PEARL := 3.0

const GOLD := Color("e9b872")
const ROSE_GOLD := Color("e8a890")
const LACE := Color("fff6ec")
const LEAF := [Color("6fa858"), Color("8bbf62"), Color("5a9468"), Color("a3cc74")]
const LIGHT := Color("9fe8ff")
const PEARLY := Color("fbeef4")

const PAINT := """shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform float night = 0.0;
instance uniform float grow = 1.0;
instance uniform float tall = 12.0;
instance uniform float spin = 0.0;
instance uniform float bob = 0.0;
varying float kind;
varying float up;
varying vec3 at;
void vertex() {
	kind = UV2.x;
	up = VERTEX.y;
	if (spin != 0.0) {
		float a = TIME * spin;
		mat2 m = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a)));
		VERTEX.xz = m * VERTEX.xz;
		NORMAL.xz = m * NORMAL.xz;
	}
	VERTEX.y += sin(TIME * 0.9 + bob * 7.0) * bob * 0.16;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float edge = grow * (tall + 1.5);
	if (grow < 0.999 && up > edge) { discard; }
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float brass = step(0.5, kind) * step(kind, 1.5);
	float glow = step(1.5, kind) * step(kind, 2.5);
	float pearl = step(2.5, kind);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = mix(c, c * vec3(1.0, 0.94, 0.98) + rim * vec3(0.20, 0.10, 0.22), pearl);
	METALLIC = brass * 0.55;
	ROUGHNESS = mix(0.85, 0.34, max(brass, pearl));
	SPECULAR = mix(0.25, 0.6, max(brass, pearl));
	float run = 0.72 + 0.28 * sin(at.y * 3.0 - TIME * 2.2 + at.x * 0.7);
	EMISSION = c * glow * run * mix(0.55, 2.1, night) + c * brass * 0.10 + vec3(1.0, 0.9, 0.7) * smoothstep(1.2, 0.0, abs(up - edge)) * step(grow, 0.999);
}"""

## Things that turn, a great many at once. Custom: how fast, luck.
const TURNING := """shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform float night = 0.0;
varying float kind;
void vertex() {
	kind = UV2.x;
	float a = TIME * INSTANCE_CUSTOM.r * 6.0 + INSTANCE_CUSTOM.g * 6.28;
	mat2 m = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a)));
	VERTEX.xy = m * VERTEX.xy;
	NORMAL.xy = m * NORMAL.xy;
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float brass = step(0.5, kind) * step(kind, 1.5);
	float glow = step(1.5, kind) * step(kind, 2.5);
	ALBEDO = c;
	METALLIC = brass * 0.55;
	ROUGHNESS = mix(0.8, 0.34, brass);
	EMISSION = c * glow * mix(0.4, 1.8, night) + c * brass * 0.10;
}"""

## A lamp like a tulip, shut by day. The petals hang from y = 0; Custom: how late this one opens, colour's luck.
const TULIP := """shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform float night = 0.0;
varying float kind;
varying float open;
varying vec3 dye;
void vertex() {
	kind = UV2.x;
	open = smoothstep(INSTANCE_CUSTOM.r * 0.6, INSTANCE_CUSTOM.r * 0.6 + 0.4, night);
	if (kind > 0.5 && kind < 1.5) {
		float h = clamp(VERTEX.y / 0.62, 0.0, 1.0);
		VERTEX.xz *= 1.0 + open * h * h * 1.7;
		VERTEX.y *= 1.0 - open * h * 0.32;
	}
	dye = INSTANCE_CUSTOM.g < 0.34 ? vec3(1.0, 0.62, 0.72) : INSTANCE_CUSTOM.g < 0.67 ? vec3(1.0, 0.80, 0.52) : vec3(0.76, 0.66, 1.0);
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float petal = step(0.5, kind) * step(kind, 1.5);
	float heart = step(1.5, kind);
	vec3 p = pow(mix(dye, vec3(1.0), UV.y * 0.35), vec3(2.0));
	ALBEDO = mix(c, p, petal);
	ROUGHNESS = mix(0.6, 0.25, petal);
	EMISSION = p * petal * open * 0.75 + vec3(1.0, 0.80, 0.48) * heart * open * 2.6;
}"""

## Lights that don't hang on anything. Custom: luck, luck.
const MOTE := """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float night = 0.0;
varying vec2 luck;
void vertex() {
	luck = INSTANCE_CUSTOM.rg;
	vec3 mid = MODEL_MATRIX[3].xyz + vec3(sin(TIME * 0.31 + luck.x * 40.0) * 0.9, sin(TIME * 0.47 + luck.y * 30.0) * 0.35, cos(TIME * 0.27 + luck.x * 23.0) * 0.9);
	vec4 seen = VIEW_MATRIX * vec4(mid, 1.0);
	seen.xy += VERTEX.xy * 0.62;
	POSITION = PROJECTION_MATRIX * seen;
}
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float beat = 0.75 + 0.25 * sin(TIME * 1.3 + luck.y * 50.0);
	ALBEDO = mix(vec3(1.0, 0.76, 0.42), vec3(0.62, 0.86, 1.0), step(0.6, luck.x)) * (exp(-d * d * 26.0) * 1.5 + exp(-d * d * 4.0) * 0.16) * beat * night * smoothstep(1.0, 0.7, d);
}"""


static func kind(st: SurfaceTool, what: float) -> void:
	st.set_uv2(Vector2(what, 0))


static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, dye: Color) -> void:
	for v: Vector3 in [a, b, c] if (b - a).cross(c - a).dot(n) <= 0.0 else [a, c, b]:      # so that the light falls on the right side of it
		st.set_normal(n)
		st.set_color(dye)
		st.add_vertex(v)


## A flower of so many petals, looking along `n`.
static func flower(st: SurfaceTool, at: Vector3, n: Vector3, r: float, dye: Color, petals := 5, heart := Color("ffd76a")) -> void:
	var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := n.cross(u)
	for i in petals:
		var a := TAU * i / petals
		var out := u * cos(a) + v * sin(a)
		var side := u * -sin(a) + v * cos(a)
		var tip := at + out * r + n * r * 0.22
		var w := side * r * 1.9 / petals
		tri(st, at, at + out * r * 0.62 + w, tip, n, dye)
		tri(st, at, tip, at + out * r * 0.62 - w, n, dye.darkened(0.06))
	for i in 5:
		var a := TAU * i / 5.0
		var b := TAU * (i + 1) / 5.0
		tri(st, at + n * r * 0.22, at + n * r * 0.10 + (u * cos(a) + v * sin(a)) * r * 0.26, at + n * r * 0.10 + (u * cos(b) + v * sin(b)) * r * 0.26, n, heart)


static func leaf(st: SurfaceTool, at: Vector3, way: Vector3, n: Vector3, long: float, dye: Color) -> void:
	var side := way.cross(n).normalized() * long * 0.30
	var tip := at + way * long
	tri(st, at, at + way * long * 0.5 + side, tip, n, dye)
	tri(st, at, tip, at + way * long * 0.5 - side, n, dye.darkened(0.10))


## Leaves and flowers along a line that hangs a little.
static func garland(st: SurfaceTool, a: Vector3, b: Vector3, sag: float, n: Vector3, dyes: Array, rng: RandomNumberGenerator, thick := 0.20) -> void:
	kind(st, MATTE)
	var long := a.distance_to(b)
	var many := maxi(int(long / 0.13), 2)
	for i in many:
		var t := (i + rng.randf()) / many
		var on := a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0) + Vector3(0, rng.randf_range(-thick, thick) * 0.6, 0) + n * rng.randf_range(0.02, 0.10)
		var way := ((b - a).normalized() * rng.randf_range(-1, 1) + Vector3(0, rng.randf_range(-1.0, 0.5), 0) + n * 0.45).normalized()
		leaf(st, on, way, (n + Vector3(0, 0.35, 0)).normalized(), rng.randf_range(0.16, 0.28), LEAF[rng.randi() % 4])
		if i % 3 == 0:
			flower(st, on + n * 0.09, (n + Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.1, 0.5), rng.randf_range(-0.4, 0.4))).normalized(), rng.randf_range(0.07, 0.13), dyes[rng.randi() % dyes.size()])


## Something that climbs: from the foot of a wall to as high as it has got.
static func climber(st: SurfaceTool, foot: Vector3, tall: float, along: Vector3, n: Vector3, dyes: Array, rng: RandomNumberGenerator, wide := 0.55) -> void:
	kind(st, MATTE)
	var last := foot
	var many := int(tall / 0.32)
	for i in many:
		var t := (i + 1.0) / many
		var on := foot + Vector3(0, tall * t, 0) + along * sin(t * 9.0 + rng.randf() * 0.6) * wide * 0.45 * (1.0 - t * 0.3) + n * 0.05
		var w := along * 0.022
		tri(st, last - w, last + w, on, n, Color("7a5a42"))
		last = on
		for k in 4:
			var way := (along * rng.randf_range(-1, 1) + Vector3(0, rng.randf_range(-0.5, 0.9), 0) + n * 0.4).normalized()
			leaf(st, on + along * rng.randf_range(-wide, wide) * 0.5 * (1.15 - t), way, (n + Vector3(0, 0.3, 0)).normalized(), rng.randf_range(0.18, 0.34), LEAF[rng.randi() % 4])
		if i % 2 == 0:
			flower(st, on + along * rng.randf_range(-wide, wide) * 0.4 + n * 0.12, (n + Vector3(0, rng.randf_range(0, 0.5), 0)).normalized(), rng.randf_range(0.10, 0.17), dyes[rng.randi() % dyes.size()])


## A scalloped edging, with an eye in every scallop.
static func lace(st: SurfaceTool, a: Vector3, b: Vector3, drop: float, n: Vector3, dye: Color, what := MATTE) -> void:
	kind(st, what)
	var long := a.distance_to(b)
	var many := maxi(int(long / 0.42), 1)
	var way := (b - a) / many
	var d := way.normalized()
	for i in many:
		var c := a + way * (i + 0.5)
		var r := way.length() * 0.5
		Masonry.quad(st, a + way * i, a + way * (i + 1), a + way * (i + 1) - Vector3(0, drop * 0.30, 0), a + way * i - Vector3(0, drop * 0.30, 0), dye)
		var top := c - Vector3(0, drop * 0.30, 0)
		for k in 6:
			var p := PI * k / 6.0
			var q := PI * (k + 1) / 6.0
			var o0 := top + d * cos(p) * r - Vector3(0, sin(p) * drop * 0.70, 0)
			var o1 := top + d * cos(q) * r - Vector3(0, sin(q) * drop * 0.70, 0)
			var i0 := top + d * cos(p) * r * 0.45 - Vector3(0, sin(p) * drop * 0.34, 0)
			var i1 := top + d * cos(q) * r * 0.45 - Vector3(0, sin(q) * drop * 0.34, 0)
			Masonry.quad(st, i0, o0, o1, i1, dye)


## Brass along the top of something: hearts and little spears, turn about.
static func cresting(st: SurfaceTool, a: Vector3, b: Vector3, tall: float, dye: Color) -> void:
	kind(st, BRASS)
	var long := a.distance_to(b)
	var many := maxi(int(long / 0.5), 1)
	var way := (b - a) / many
	var d := way.normalized()
	var n := d.cross(Vector3.UP).normalized()
	Masonry.box(st, Transform3D(Basis(d, Vector3.UP, n), (a + b) / 2.0 + Vector3(0, 0.03, 0)), Vector3(long, 0.06, 0.09), dye)
	for i in many:
		var c := a + way * (i + 0.5) + Vector3(0, 0.06, 0)
		if i % 2 == 0:
			var line := []
			for k in 13:
				var t := TAU * k / 12.0
				line.append(Vector2(0.115 * pow(sin(t), 3.0), 0.09 * cos(t) - 0.035 * cos(2 * t) - 0.015 * cos(3 * t)) * (tall / 0.26))
			for k in 12:
				var p: Vector2 = line[k]
				var q: Vector2 = line[k + 1]
				var mid := c + Vector3(0, tall * 0.55, 0)
				Masonry.quad(st, mid + d * p.x * 0.62 + Vector3(0, p.y * 0.62, 0), mid + d * p.x + Vector3(0, p.y, 0), mid + d * q.x + Vector3(0, q.y, 0), mid + d * q.x * 0.62 + Vector3(0, q.y * 0.62, 0), dye)
		else:
			tri(st, c - d * 0.045, c + Vector3(0, tall * 1.25, 0), c + d * 0.045, n, dye)
			tri(st, c - d * 0.10 + Vector3(0, tall * 0.55, 0), c + Vector3(0, tall * 0.8, 0), c + d * 0.10 + Vector3(0, tall * 0.55, 0), n, dye)


## A round pipe along some points: glass with light in it, and a brass collar at every joint.
static func pipe(st: SurfaceTool, points: Array, r: float, dye := LIGHT) -> void:
	for i in points.size() - 1:
		kind(st, GLOW)
		tube(st, points[i], points[i + 1], r, r, dye)
		kind(st, BRASS)
		var way: Vector3 = (points[i + 1] - points[i]).normalized()
		var many := maxi(int(points[i].distance_to(points[i + 1]) / 1.5), 1)
		for k in many + 1:
			var c: Vector3 = points[i].lerp(points[i + 1], k / float(many))
			tube(st, c - way * 0.06, c + way * 0.06, r * 1.65, r * 1.65, GOLD)


static func tube(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1: float, dye: Color, sides := 8) -> void:
	var way := (b - a).normalized()
	var u := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := way.cross(u)
	for k in sides:
		var p := TAU * k / sides
		var q := TAU * (k + 1) / sides
		var n0 := u * cos(p) + v * sin(p)
		var n1 := u * cos(q) + v * sin(q)
		var at := [a + n0 * r0, b + n0 * r1, b + n1 * r1, a + n1 * r0]
		var ns := [n0, n0, n1, n1]
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(ns[i])
			st.set_color(dye)
			st.add_vertex(at[i])
	for end: Array in [[a, r0, -way], [b, r1, way]]:
		if end[1] > 0.02:
			for k in sides:
				tri(st, end[0], end[0] + (u * cos(TAU * k / sides) + v * sin(TAU * k / sides)) * end[1], end[0] + (u * cos(TAU * (k + 1) / sides) + v * sin(TAU * (k + 1) / sides)) * end[1], end[2], dye)


static func ball(st: SurfaceTool, at: Vector3, r: Vector3, dye: Color, sides := 12) -> void:
	var rows := sides / 2
	for i in rows:
		for k in sides:
			var pts := []
			for q: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
				var a: float = PI * q[0] / rows
				var b: float = TAU * q[1] / sides
				pts.append(Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b)))
			for j: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal((pts[j] / r).normalized())
				st.set_color(dye)
				st.add_vertex(at + pts[j] * r)


## A crystal, pointed at both ends, with brass to hold it.
static func finial(st: SurfaceTool, at: Vector3, size: float, dye := LIGHT) -> void:
	kind(st, BRASS)
	Masonry.lathe(st, at, [[0.0, 0.20 * size], [0.12 * size, 0.10 * size], [0.30 * size, 0.07 * size], [0.42 * size, 0.15 * size], [0.50 * size, 0.0]], GOLD, 10)
	kind(st, GLOW)
	Masonry.lathe(st, at + Vector3(0, 0.46 * size, 0), [[0.0, 0.01], [0.26 * size, 0.15 * size], [0.86 * size, 0.0]], dye, 6)


## A ring lying flat, or stood up on `axis`.
static func ring(st: SurfaceTool, at: Vector3, r: float, thick: float, axis: Vector3, dye: Color, parts := 40) -> void:
	var u := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := axis.cross(u)
	for i in parts:
		var a := TAU * i / parts
		var b := TAU * (i + 1) / parts
		tube(st, at + (u * cos(a) + v * sin(a)) * r, at + (u * cos(b) + v * sin(b)) * r, thick, thick, dye, 6)


# ---- things that are drawn many at a time ----

## A cogwheel that would sooner have been a daisy.
static func gear_flower() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	kind(st, BRASS)
	for i in 10:
		var a := TAU * i / 10.0
		var out := Vector3(cos(a), sin(a), 0)
		var side := Vector3(-sin(a), cos(a), 0)
		for z: float in [0.05, -0.05]:
			var n := Vector3(0, 0, signf(z))
			var o := Vector3(0, 0, z)
			tri(st, out * 0.40 + side * 0.12 + o, out * 0.92 + side * 0.17 + o, out * 1.02 + o, n, GOLD)
			tri(st, out * 0.40 - side * 0.12 + o, out * 0.40 + side * 0.12 + o, out * 1.02 + o, n, GOLD)
			tri(st, out * 0.40 - side * 0.12 + o, out * 1.02 + o, out * 0.92 - side * 0.17 + o, n, GOLD.darkened(0.08))
	ring(st, Vector3.ZERO, 0.50, 0.06, Vector3.BACK, ROSE_GOLD, 20)
	kind(st, PEARL)
	ball(st, Vector3.ZERO, Vector3(0.24, 0.24, 0.13), PEARLY, 12)
	return st.commit()


static func tulip() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv(Vector2.ZERO)
	kind(st, MATTE)
	Masonry.lathe(st, Vector3(0, -0.10, 0), [[0.0, 0.03], [0.05, 0.10], [0.11, 0.05]], Color("6fa858"), 8)
	kind(st, GLOW)
	ball(st, Vector3(0, 0.20, 0), Vector3(0.09, 0.14, 0.09), Color("ffe2a8"), 8)
	kind(st, BRASS)
	for i in 6:
		var a := TAU * i / 6.0
		var rows := []
		for k in 6:
			var t := k / 5.0
			var out := 0.05 + 0.20 * sin(PI * minf(t * 0.72 + 0.10, 1.0))
			var w := 0.62 * sin(PI * pow(t * 0.90 + 0.08, 0.8))
			rows.append([Vector3(cos(a - w) * out, 0.62 * t, sin(a - w) * out), Vector3(cos(a) * out * 1.06, 0.62 * t, sin(a) * out * 1.06), Vector3(cos(a + w) * out, 0.62 * t, sin(a + w) * out), t])
		for k in 5:
			for s in 2:
				for q: Array in [[k, s], [k + 1, s], [k + 1, s + 1], [k, s], [k + 1, s + 1], [k, s + 1]]:
					st.set_normal(Vector3(cos(a), 0.25, sin(a)).normalized())
					st.set_color(Color.WHITE)
					st.set_uv(Vector2(0, rows[q[0]][3]))
					st.add_vertex(rows[q[0]][q[1]])
	return st.commit()


## A canopy like an open flower, for a stall to stand under.
static func canopy() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dyes := [Color("ff9fc4"), Color("ffe2b8")]
	for i in 10:
		var a := TAU * i / 10.0
		kind(st, MATTE)
		var rows := []
		for k in 6:
			var t := k / 5.0
			var out := 0.12 + 1.75 * t
			var w := 0.30 * out * sin(PI * pow(t * 0.80 + 0.14, 0.8)) + 0.05
			var y := -(0.42 * t * t) + 0.10 * sin(t * PI)
			var o := Vector3(cos(a), sin(a), 0)
			var side := Vector3(-sin(a), cos(a), 0)
			rows.append([o * out - side * w + Vector3(0, 0, y - 0.05), o * out + Vector3(0, 0, y), o * out + side * w + Vector3(0, 0, y - 0.05)])
		for k in 5:
			for s in 2:
				Masonry.quad(st, rows[k][s], rows[k + 1][s], rows[k + 1][s + 1], rows[k][s + 1], dyes[i % 2].darkened(0.04 * s))
		kind(st, BRASS)
		for k in 5:
			tube(st, rows[k][1] - Vector3(0, 0, 0.02), rows[k + 1][1] - Vector3(0, 0, 0.02), 0.018, 0.018, GOLD, 5)
	kind(st, PEARL)
	ball(st, Vector3(0, 0, 0.06), Vector3(0.16, 0.16, 0.12), PEARLY, 10)
	return st.commit()


# ---- what each of them hangs over its roof: about two metres of it ----

static func emblem(id: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	kind(st, BRASS)
	ring(st, Vector3.ZERO, 1.45, 0.035, Vector3.UP, GOLD, 44)
	kind(st, GLOW)
	for i in 8:
		var a := TAU * i / 8.0
		ball(st, Vector3(cos(a), 0, sin(a)) * 1.45, Vector3.ONE * 0.07, LIGHT if i % 2 == 0 else Color("ffd6e8"), 6)
	match id:
		"bakery":
			kind(st, MATTE)
			var ring_ := []
			for i in 9:
				var a := lerpf(-0.3, PI + 0.3, i / 8.0)
				var f := 0.10 + 0.34 * sin((i + 0.35) / 8.7 * PI)
				ring_.append([Vector3(cos(a) * 0.78, sin(a) * 0.62 - 0.25, 0), f, f * (1.0 if i % 2 == 0 else 0.84), Color("e8a65c"), Color("c67a3c")])
			Loft.skin(st, ring_, 12)
			kind(st, GLOW)
			for i in 3:
				ball(st, Vector3((i - 1) * 0.34, 0.86 + 0.12 * (i % 2), 0), Vector3.ONE * 0.08, Color("fff0c8"), 6)
		"cafe":
			kind(st, PEARL)
			ball(st, Vector3(0, 0, 0), Vector3(0.66, 0.56, 0.66), Color("bfe0dc"), 18)
			tube(st, Vector3(0.50, -0.05, 0), Vector3(1.08, 0.42, 0), 0.15, 0.07, Color("bfe0dc"), 10)
			kind(st, BRASS)
			Masonry.lathe(st, Vector3(0, 0.46, 0), [[0.0, 0.34], [0.08, 0.32], [0.16, 0.12], [0.24, 0.05], [0.32, 0.10], [0.40, 0.0]], GOLD, 16)
			for i in 9:
				var a := lerpf(PI * 0.62, PI * 1.38, i / 9.0)
				var b := lerpf(PI * 0.62, PI * 1.38, (i + 1) / 9.0)
				tube(st, Vector3(-0.50 + cos(a) * 0.42, 0.05 - sin(a) * 0.42, 0), Vector3(-0.50 + cos(b) * 0.42, 0.05 - sin(b) * 0.42, 0), 0.055, 0.055, GOLD)
			Masonry.lathe(st, Vector3(0, -0.64, 0), [[0.0, 0.34], [0.10, 0.26]], GOLD, 16)
		"tailor":
			kind(st, MATTE)
			Masonry.lathe(st, Vector3(0, -0.62, 0), [[0.0, 0.46], [0.10, 0.46], [0.101, 0.32], [0.80, 0.32], [0.801, 0.46], [0.92, 0.46], [0.921, 0.0]], Color("f0c8d8"), 18)
			Masonry.lathe(st, Vector3(0, -0.50, 0), [[0.0, 0.33], [0.20, 0.40], [0.35, 0.42], [0.50, 0.40], [0.68, 0.33]], Color("d86a9a"), 18)
			kind(st, BRASS)
			tube(st, Vector3(-0.75, -0.95, 0.30), Vector3(0.62, 0.98, 0.30), 0.012, 0.05, GOLD, 8)
			ring(st, Vector3(0.68, 1.06, 0.30), 0.09, 0.022, Vector3.BACK, GOLD, 14)
		"hats":
			kind(st, MATTE)
			Masonry.lathe(st, Vector3(0, -0.40, 0), [[0.0, 0.98], [0.05, 0.98], [0.10, 0.52], [0.60, 0.44], [0.95, 0.30], [0.96, 0.0]], Color("a98ad8"), 22)
			Masonry.lathe(st, Vector3(0, -0.32, 0), [[0.0, 0.535], [0.20, 0.515]], Color("ffd3e4"), 22)
			for s: float in [-1.0, 1.0]:
				flower(st, Vector3(0.36 * s, -0.16, 0.46), Vector3(0.3 * s, 0.2, 1).normalized(), 0.22, Color("ff9cc6"), 6)
			kind(st, BRASS)
			tube(st, Vector3(-0.42, -0.1, -0.30), Vector3(-0.70, 0.86, -0.42), 0.02, 0.05, GOLD, 6)
		"apothecary":
			kind(st, PEARL)
			Masonry.lathe(st, Vector3(0, -0.70, 0), [[0.0, 0.40], [0.08, 0.58], [0.40, 0.66], [0.72, 0.50], [0.92, 0.18], [1.26, 0.16], [1.32, 0.24], [1.38, 0.24]], Color("d8f0e4"), 18)
			kind(st, GLOW)
			ball(st, Vector3(0, -0.36, 0), Vector3(0.61, 0.32, 0.61), Color("9ff0b8"), 14)
			kind(st, MATTE)
			Masonry.lathe(st, Vector3(0, 0.68, 0), [[0.0, 0.15], [0.20, 0.18], [0.201, 0.0]], Color("b98a5c"), 10)
			for i in 3:
				leaf(st, Vector3(0, 0.86, 0), Vector3(cos(i * 2.1), 0.7, sin(i * 2.1)).normalized(), Vector3.UP, 0.42, LEAF[i])
		"inn":
			kind(st, GLOW)
			var moon := []
			for i in 11:
				var a := lerpf(PI * 0.30, PI * 1.70, i / 10.0)
				var f := 0.03 + 0.24 * sin(i / 10.0 * PI)
				moon.append([Vector3(cos(a) * 0.74 + 0.12, sin(a) * 0.74, 0), f, f, Color("ffe9b8"), Color("ffd98a")])
			Loft.skin(st, moon, 12)
			kind(st, MATTE)
			ball(st, Vector3(-0.10, -0.52, 0.02), Vector3(0.46, 0.15, 0.30), Color("ffffff"), 12)
			kind(st, BRASS)
			tube(st, Vector3(0.40, 0.72, 0), Vector3(0.40, 0.30, 0), 0.012, 0.012, GOLD, 5)
			ball(st, Vector3(0.40, 0.20, 0), Vector3.ONE * 0.12, GOLD, 8)
		"store":
			kind(st, MATTE)
			Masonry.lathe(st, Vector3(0, -0.78, 0), [[0.0, 0.56], [0.14, 0.60], [0.30, 0.50], [0.301, 0.0]], Color("8a5a6a"), 18)
			ball(st, Vector3(0, -0.42, 0), Vector3(0.50, 0.14, 0.50), Color("ffffff"), 14)
			for q: Array in [[0.0, 0.0, 0.30], [0.24, 0.14, 0.20], [-0.22, -0.10, 0.22]]:
				Masonry.lathe(st, Vector3(q[0], -0.34, q[1]), [[0.0, q[2] * 0.66], [q[2] * 0.9, q[2] * 0.40], [q[2] * 1.9, 0.0]], Color("7fb890"), 7)
			kind(st, BRASS)
			for i in 4:
				var a := TAU * i / 4.0
				for k in 8:
					var p := PI * 0.5 * k / 8.0 - 0.34
					var q := PI * 0.5 * (k + 1) / 8.0 - 0.34
					tube(st, Vector3(cos(a) * cos(p) * 0.66, sin(p) * 0.66 - 0.14, sin(a) * cos(p) * 0.66), Vector3(cos(a) * cos(q) * 0.66, sin(q) * 0.66 - 0.14, sin(a) * cos(q) * 0.66), 0.018, 0.018, GOLD, 5)
			kind(st, GLOW)
			for i in 12:
				ball(st, Vector3(sin(i * 2.4) * 0.38, -0.22 + 0.055 * i, cos(i * 1.7) * 0.38), Vector3.ONE * 0.03, Color.WHITE, 5)
		"books":
			for s: float in [-1.0, 1.0]:
				kind(st, MATTE)
				var rows := []
				for k in 7:
					var t := k / 6.0
					rows.append(Vector3(s * t * 0.98, 0.34 * sin(t * PI * 0.62) - 0.10, 0))
				for k in 6:
					Masonry.quad(st, rows[k] + Vector3(0, 0, -0.62), rows[k + 1] + Vector3(0, 0, -0.62), rows[k + 1] + Vector3(0, 0, 0.62), rows[k] + Vector3(0, 0, 0.62), Color("fff6e0"))
					Masonry.quad(st, rows[k] + Vector3(0, -0.09, -0.68), rows[k + 1] + Vector3(0.03 * s, -0.09, -0.68), rows[k + 1] + Vector3(0.03 * s, -0.09, 0.68), rows[k] + Vector3(0, -0.09, 0.68), Color("7a5a9a"))
				kind(st, GLOW)
				for k in 3:
					Masonry.box(st, Transform3D(Basis(Vector3.BACK, 0.2 * s), Vector3(s * 0.46, 0.24, -0.34 + k * 0.30)), Vector3(0.56, 0.012, 0.035), LIGHT)
			kind(st, MATTE)
			Masonry.box(st, Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.2, 0.92, 0)), Vector3(0.42, 0.02, 0.56), Color("fff6e0"))
			Masonry.box(st, Transform3D(Basis(Vector3.UP, -0.4) * Basis(Vector3.RIGHT, 0.4), Vector3(-0.4, 1.22, 0.2)), Vector3(0.34, 0.02, 0.46), Color("fff6e0"))
		"lab":
			kind(st, BRASS)
			ball(st, Vector3(0, -0.08, 0), Vector3(0.68, 0.52, 0.68), Color("e8946a"), 18)
			Masonry.lathe(st, Vector3(0, 0.38, 0), [[0.0, 0.34], [0.07, 0.30], [0.14, 0.08], [0.20, 0.10], [0.28, 0.0]], GOLD, 14)
			tube(st, Vector3(0.52, -0.12, 0), Vector3(1.02, 0.36, 0), 0.13, 0.06, Color("e8946a"), 10)
			for i in 10:
				var a := PI * i / 10.0
				var b := PI * (i + 1) / 10.0
				tube(st, Vector3(cos(a) * 0.50, 0.42 + sin(a) * 0.42, 0), Vector3(cos(b) * 0.50, 0.42 + sin(b) * 0.42, 0), 0.04, 0.04, GOLD)
			kind(st, GLOW)
			for i in 4:
				ball(st, Vector3(1.10 + 0.10 * i, 0.50 + 0.20 * i, 0.05 * sin(i * 2.0)), Vector3.ONE * (0.06 + 0.03 * i), Color("ffe0f0"), 7)
			for i in 3:
				ball(st, Vector3(-0.30 + 0.30 * i, -0.12, 0.62), Vector3(0.09, 0.09, 0.05), [Color("ff9cc6"), Color("9fe8ff"), Color("ffe08a")][i], 8)
		"guild", "gate":
			kind(st, BRASS)
			for i in 8:
				var a := TAU * i / 8.0
				var long := 0.92 if i % 2 == 0 else 0.52
				var o := Vector3(cos(a), sin(a), 0)
				var side := Vector3(-sin(a), cos(a), 0) * 0.17
				for z: float in [0.13, -0.13]:
					tri(st, Vector3(0, 0, z), o * 0.30 + side, o * long, Vector3(o.x * 0.3, o.y * 0.3, signf(z)).normalized(), GOLD)
					tri(st, Vector3(0, 0, z), o * long, o * 0.30 - side, Vector3(o.x * 0.3, o.y * 0.3, signf(z)).normalized(), GOLD.darkened(0.12))
			kind(st, GLOW)
			ball(st, Vector3.ZERO, Vector3(0.22, 0.22, 0.20), Color("fff0c8"), 12)
		"observatory":
			kind(st, BRASS)
			ring(st, Vector3.ZERO, 1.10, 0.03, Vector3(0.5, 0.8, 0.2).normalized(), GOLD, 36)
			ring(st, Vector3.ZERO, 0.86, 0.03, Vector3(-0.6, 0.6, 0.4).normalized(), ROSE_GOLD, 32)
			ring(st, Vector3.ZERO, 0.62, 0.03, Vector3(0.2, 0.3, 0.9).normalized(), GOLD, 28)
			kind(st, GLOW)
			ball(st, Vector3.ZERO, Vector3.ONE * 0.24, Color("ffe9b0"), 12)
			ball(st, Vector3(0.9, -0.50, 0.38), Vector3.ONE * 0.10, LIGHT, 8)
			ball(st, Vector3(-0.52, -0.16, -0.66), Vector3.ONE * 0.08, Color("ffc4e0"), 8)
	return st.commit()
