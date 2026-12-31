class_name Abbey
extends Node3D
## The abbey on Frostpeak: a hall of cut stone under a steep slate roof with the snow still on it, and a tower with
## its bell. y = 0 is the terrace, and the town is ahead, at +Z.

const HALL := Vector3(-3.0, 0, -1.5)
const HALF := Vector2(5.5, 4.0)
const EAVES := 4.95
const RIDGE := 9.0
const FALL := 0.98                # how far the roof drops, for each metre out
const TOWER := Vector3(6.5, 0, -3.5)
const TILES := [Color("c9beb0"), Color("bdb1a4"), Color("d4cabd"), Color("b5aba2"), Color("c6b7a2")]
const MORTAR := Color("8f867d")
const SLATE := [Color("626c80"), Color("565f72"), Color("707a8c"), Color("5d6473"), Color("50596b")]
const SNOW := Color("f4f8fd")
const TIMBER := Color("6b4a36")
const ICE := Color("d8ecfa")
const WINDOWS := [-4.15, -2.05, 2.35, 4.15]
const DOOR := 0.4

var _lead := ShaderMaterial.new()
var _wait := 0.0
var deep := 8.0                   # how far down the terrace's wall goes
var _st := SurfaceTool.new()
var _own := SurfaceTool.new()     # what has no mesh yet: it can't be mixed with what has
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 1109
	_lead.shader = Shade.of("
shader_type spatial;
render_mode cull_disabled;
uniform float lit = 0.0;
float dice(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 4375.5); }
void fragment() {
	vec2 q = vec2(UV.x * 0.8 + UV.y * 0.55, UV.x * -0.8 + UV.y * 0.55) * 8.0;
	vec2 e = min(fract(q), 1.0 - fract(q));
	float w = fwidth(q.x);
	float lead = 1.0 - smoothstep(0.045, 0.06 + w, min(e.x, e.y));
	lead = mix(lead, 0.18, smoothstep(0.15, 0.5, w));
	float one = dice(floor(q));
	vec3 glass = mix(vec3(0.075, 0.105, 0.14), vec3(0.15, 0.19, 0.21), one);
	float dyed = step(0.02, 1.0 - min(COLOR.r, min(COLOR.g, COLOR.b)));
	vec3 dye = pow(COLOR.rgb, vec3(2.2));
	glass = mix(glass, dye * (0.40 + 0.25 * one), dyed);
	ALBEDO = mix(glass, vec3(0.05), lead);
	ROUGHNESS = mix(0.08 + 0.10 * one, 0.6, lead);
	SPECULAR = 0.6;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((one - 0.5) * 0.10, (dice(floor(q) + 3.0) - 0.5) * 0.10, 0.0, 0.0)).xyz);
	EMISSION = mix(vec3(1.0, 0.55, 0.20), dye * 0.9, dyed) * lit * (0.75 + 0.5 * one) * (1.0 - lead) * (1.25 - 0.35 * UV.y);
}
")
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_own.begin(Mesh.PRIMITIVE_TRIANGLES)
	_terrace()
	_hall()
	_roof()
	_tower()
	_front()
	_own.index()
	_st.append_from(_own.commit(), 0, Transform3D())
	var mi := MeshInstance3D.new()
	mi.mesh = _st.commit()
	_st.clear()
	_own.clear()
	mi.material_override = Palette.craft()
	add_child(mi)
	_body(Vector3(22, deep, 16), Vector3(0, -deep * 0.5, 0))
	_body(Vector3(HALF.x * 2.0 + 0.2, 6.0, HALF.y * 2.0 + 0.2), HALL + Vector3(0, 3.0, 0))
	_body(Vector3(4.2, 11.0, 4.2), TOWER + Vector3(0, 5.5, 0))


func _body(size: Vector3, at: Vector3, turn := Basis()) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.transform = Transform3D(turn, at)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	add_child(body)
	return body


func _parts(parts: Array, at := Transform3D()) -> void:
	for part: Array in parts:
		_st.append_from(Near.ready(part[0]), 0, at * part[1])


func _put(size: Vector3, dye: Color, at: Vector3, turn := Basis()) -> void:
	_st.append_from(Near.ready(Palette.box_shape(size, dye)), 0, Transform3D(turn, at))


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, dye: Color, kind: int, uv: Vector2, size: Vector2) -> void:
	Palette._facet(_own, [a, b, c, d], [n, n, n, n], [uv, uv + Vector2(size.x, 0), uv + size, uv + Vector2(0, size.y)], Palette._tone(dye, kind))


# ---- stone ----

## A face of cut stone, laid in rows: from `o`, along `u` and up `v`. `free(y)` says from where to where a row runs,
## as pairs, so that it can go round a window.
func _course(o: Vector3, u: Vector3, v: Vector3, high: float, free: Callable, row := 0.42, wide := Vector2(0.45, 1.0), proud := 0.05) -> void:
	var n := u.cross(v).normalized()
	var rows := maxi(1, roundi(high / row))
	var tall := high / rows
	for r in rows:
		for run: Vector2 in free.call((r + 0.5) * tall):
			var x := run.x
			while x < run.y - 0.02:
				var w := _rng.randf_range(wide.x, wide.y)
				if run.y - x - w < wide.x * 0.6:
					w = run.y - x
				_stone(o + u * x + v * (r * tall), u, v, n, Vector2(w, tall), proud * _rng.randf_range(0.65, 1.25))
				x += w


## One of them: its edges are chipped, and it stands out of the mortar.
func _stone(o: Vector3, u: Vector3, v: Vector3, n: Vector3, size: Vector2, proud: float) -> void:
	const GAP := 0.012
	const CHIP := 0.035
	var dye: Color = TILES[_rng.randi() % TILES.size()]
	dye = dye.darkened(_rng.randf_range(0.0, 0.10))
	var uv := Vector2(_rng.randf(), _rng.randf()) * 7.0
	var low := []
	var top := []
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		var side := Vector2(1.0 - 2.0 * c.x, 1.0 - 2.0 * c.y)
		var p := c * size + side * GAP
		low.append(o + u * p.x + v * p.y)
		var q := p + side * CHIP * Vector2(_rng.randf_range(0.6, 1.4), _rng.randf_range(0.6, 1.4))
		top.append(o + u * q.x + v * q.y + n * proud)
	_quad(top[0], top[1], top[2], top[3], n, dye, 3, uv, size)
	for k in 4:
		var j := (k + 1) % 4
		var away: Vector3 = [-v, u, v, -u][k]
		_quad(low[k], low[j], top[j], top[k], (away + n * 0.8).normalized(), dye.darkened(0.06), 3, uv, Vector2(size.x, 0.06))


## A ring of wedge stones, or a part of one, standing up on `u` and `v`.
func _ring(mid: Vector3, u: Vector3, v: Vector3, r: float, thick: float, from: float, till: float, many: int, proud := 0.12) -> void:
	var n := u.cross(v).normalized()
	for k in many:
		var a := lerpf(from, till, (k + 0.06) / many)
		var b := lerpf(from, till, (k + 0.94) / many)
		var dye: Color = TILES[_rng.randi() % TILES.size()].lightened(0.06)
		var p := []
		for q: Array in [[a, r], [b, r], [b, r + thick], [a, r + thick]]:
			p.append(mid + (u * cos(q[0]) + v * sin(q[0])) * q[1])
		var up := n * proud * _rng.randf_range(0.9, 1.15)
		var out := (u * cos((a + b) * 0.5) + v * sin((a + b) * 0.5))
		var uv := Vector2(_rng.randf(), _rng.randf()) * 7.0
		_quad(p[0] + up, p[1] + up, p[2] + up, p[3] + up, n, dye, 3, uv, Vector2(0.3, thick))
		_quad(p[3], p[2], p[2] + up, p[3] + up, out, dye, 3, uv, Vector2(0.3, proud))
		_quad(p[0], p[1], p[1] + up, p[0] + up, -out, dye.darkened(0.12), 3, uv, Vector2(0.3, proud))
		_quad(p[0], p[3], p[3] + up, p[0] + up, -out.cross(n), dye.darkened(0.1), 3, uv, Vector2(thick, proud))
		_quad(p[1], p[2], p[2] + up, p[1] + up, out.cross(n), dye.darkened(0.1), 3, uv, Vector2(thick, proud))


## [from, till] without what the holes take out of it: a hole is [middle, half as wide, lowest, highest].
static func _round(from: float, till: float, y: float, holes: Array) -> Array:
	var out := []
	var x := from
	for hole: Array in holes:
		if y > hole[2] and y < hole[3]:
			if hole[0] - hole[1] - x > 0.12:
				out.append(Vector2(x, hole[0] - hole[1]))
			x = maxf(x, hole[0] + hole[1])
	if till - x > 0.12:
		out.append(Vector2(x, till))
	return out


# ---- roofs ----

## Slates on one side of a roof: `o` is the middle of its lower edge, `u` runs along it and `w` up the slope. It's
## `half.x` wide to each side at the bottom, and `half.y` at the top.
func _slates(o: Vector3, u: Vector3, w: Vector3, long: float, half: Vector2, row := 0.32, wide := 0.40) -> void:
	var n := u.cross(w).normalized()
	var rows := ceili(long / row)
	for r in rows:
		var s := r * long / rows
		var reach := lerpf(half.x, half.y, s / long)
		var many := maxi(1, ceili(reach * 2.0 / wide + 0.5 * (r % 2)))
		for k in many:
			var a := maxf(-reach, -reach + (k - 0.5 * (r % 2)) * wide)
			var b := minf(reach, -reach + (k + 1 - 0.5 * (r % 2)) * wide)
			if b - a < 0.05:
				continue
			var low := -0.035 * _rng.randf()
			var lift := 0.045 + _rng.randf() * 0.022
			var dye: Color = SLATE[_rng.randi() % SLATE.size()]
			var top := minf(s + row * 1.25, long)
			var close := clampf(reach - (reach - lerpf(half.x, half.y, top / long)), 0.0, 100.0)
			var p := [o + u * (a + 0.006) + w * (s + low) + n * lift, o + u * (b - 0.006) + w * (s + low) + n * lift, o + u * clampf(b - 0.006, -close, close) + w * top + n * 0.008, o + u * clampf(a + 0.006, -close, close) + w * top + n * 0.008]
			var uv := Vector2(_rng.randf(), _rng.randf()) * 7.0
			_quad(p[0], p[1], p[2], p[3], n, dye, 3, uv, Vector2(b - a, row))
			_quad(p[0] - n * 0.045, p[1] - n * 0.045, p[1], p[0], -w, dye.darkened(0.25), 3, uv, Vector2(b - a, 0.05))


## The snow that's left on it: thick by the ridge, and gone in tongues lower down.
func _snow_on(o: Vector3, u: Vector3, w: Vector3, long: float, half: Vector2, least: float, most: float, thick := 0.20, seeds := 1) -> void:
	var n := u.cross(w).normalized()
	var noise := FastNoiseLite.new()
	noise.seed = seeds
	noise.frequency = 0.34
	var along := maxi(6, ceili(half.x * 2.0 / 0.17))
	const DOWN := 11
	var at := func(i: int, j: int) -> Vector3:
		var x := lerpf(-1.0, 1.0, i / float(along))
		var start := long * lerpf(most, least, clampf(0.5 + 0.95 * noise.get_noise_2d(x * half.x * 0.9, 3.0) + 0.10 * noise.get_noise_2d(x * half.x * 3.0, 9.0), 0.0, 1.0))
		var t := j / float(DOWN)
		var s := lerpf(start, long + 0.05, t)
		var reach := lerpf(half.x, half.y, clampf(s / long, 0.0, 1.0)) + 0.03
		var edge := sqrt(clampf(t * 5.0, 0.0, 1.0)) * sqrt(clampf(minf(i, along - i) / 2.6, 0.0, 1.0))
		return o + u * x * reach + w * s + n * (0.03 + thick * edge * (0.8 + 0.5 * noise.get_noise_2d(x * half.x * 4.0, s * 4.0)))
	_sheet(at, along, DOWN, n)


func _sheet(at: Callable, along: int, down: int, n: Vector3) -> void:
	for i in along:
		for j in down:
			var p := []
			var ns := []
			var uvs := []
			for q: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				p.append(at.call(q.x, q.y))
				var a: Vector3 = at.call(mini(q.x + 1, along), q.y) - at.call(maxi(q.x - 1, 0), q.y)
				var b: Vector3 = at.call(q.x, mini(q.y + 1, down)) - at.call(q.x, maxi(q.y - 1, 0))
				var up := a.cross(b).normalized()
				ns.append(up if up.dot(n) > 0.0 else -up)
				uvs.append(Vector2(p[-1].x, p[-1].z))
			Palette._facet(_own, p, ns, uvs, Palette._tone(SNOW, 0))


## Snow lying along a ledge or a rail, `wide` across.
func _cap(a: Vector3, b: Vector3, wide: float, high: float) -> void:
	var u := (b - a).normalized()
	var side := Vector3.UP.cross(u).normalized()
	var many := maxi(5, ceili(a.distance_to(b) / 0.22))
	var luck := a.x * 3.1 + a.z * 1.7
	var at := func(i: int, j: int) -> Vector3:
		var t := i / float(many)
		var c := PI * j / 4.0
		var end := smoothstep(0.0, 0.10, minf(t, 1.0 - t))
		return a.lerp(b, t) + side * cos(c) * wide * 0.5 * (0.55 + 0.45 * end) + Vector3(0, sin(c) * high * end * (0.8 + 0.3 * sin(t * a.distance_to(b) * 2.3 + luck)), 0)
	_sheet(at, many, 4, Vector3.UP)


## Snow that has blown into a corner, or lies along an edge.
func _drift(mid: Vector3, wide: Vector2, high: float, seeds: int) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = seeds
	noise.frequency = 0.5
	var at := func(i: int, j: int) -> Vector3:
		var a := TAU * i / 18.0
		var t := j / 5.0
		var r := t * (1.0 + 0.35 * noise.get_noise_2d(cos(a) * 2.5, sin(a) * 2.5))
		return mid + Vector3(cos(a) * wide.x * r, high * (1.0 - t * t) * (1.0 + 0.3 * noise.get_noise_2d(cos(a) * r * 5.0, sin(a) * r * 5.0)) - 0.03 * t, sin(a) * wide.y * r)
	_sheet(at, 18, 5, Vector3.UP)


func _icicles(a: Vector3, b: Vector3, many: int) -> void:
	for k in many:
		var p := a.lerp(b, clampf((k + _rng.randf()) / many, 0.0, 1.0))
		var long := _rng.randf_range(0.10, 0.42) * (1.0 if k % 4 else 1.4)
		var r := 0.014 + long * 0.045
		_st.append_from(GlassHouse.spun([Vector2(0.001, -snappedf(long, 0.1)), Vector2(snappedf(r * 0.5, 0.005), -snappedf(long, 0.1) * 0.5), Vector2(snappedf(r, 0.005), 0.0)], ICE, 5, 5), 0, Transform3D(Basis(), p))


# ---- the parts of it ----

func _terrace() -> void:
	const W := 11.0
	const D := 8.0
	_put(Vector3(W * 2.0 - 0.06, deep - 0.05, D * 2.0 - 0.06), MORTAR, Vector3(0, -deep * 0.5 - 0.04, 0))
	var all := func(long: float) -> Callable: return func(_y: float) -> Array: return [Vector2(0, long)]
	for side: Array in [[Vector3(-W, -deep, D), Vector3.RIGHT, W * 2.0], [Vector3(W, -deep, D), Vector3.FORWARD, D * 2.0], [Vector3(W, -deep, -D), Vector3.LEFT, W * 2.0], [Vector3(-W, -deep, -D), Vector3.BACK, D * 2.0]]:
		_course(side[0], side[1], Vector3.UP, deep - 0.30, all.call(side[2]), 0.62, Vector2(0.7, 1.7), 0.09)
		_course(side[0] + Vector3(0, deep - 0.30, 0) + side[1].cross(Vector3.UP) * 0.10, side[1], Vector3.UP, 0.27, all.call(side[2]), 0.27, Vector2(1.0, 1.7), 0.05)
	_course(Vector3(-W - 0.12, -0.035, D + 0.12), Vector3.RIGHT, Vector3.FORWARD, D * 2.0 + 0.24, all.call(W * 2.0 + 0.24), 0.95, Vector2(0.8, 1.6), 0.035)
	var top := HALL.z + HALF.y                                               # snow, where nobody sweeps
	for one: Array in [[Vector3(-9.9, 0, 5.2), Vector2(1.0, 2.6), 0.22], [Vector3(-10.0, 0, -3.0), Vector2(1.2, 4.4), 0.42], [Vector3(-3, 0, -6.9), Vector2(7.0, 1.2), 0.48], [Vector3(3.5, 0, -3.8), Vector2(0.95, 3.0), 0.38], [Vector3(9.7, 0, -3.0), Vector2(1.2, 4.6), 0.34],
			[Vector3(6.6, 0, -1.05), Vector2(2.0, 0.55), 0.24], [Vector3(-8.0, 0, top + 0.15), Vector2(0.8, 0.5), 0.26], [Vector3(1.9, 0, top + 0.1), Vector2(0.8, 0.5), 0.24], [Vector3(-5.8, 0, 7.35), Vector2(2.6, 0.42), 0.13], [Vector3(6.6, 0, 7.4), Vector2(1.7, 0.36), 0.11]]:
		_drift(one[0], one[1], one[2], int(one[0].x * 10.0))
	for k in 7:                                                              # the railing: the middle is for looking at the town
		var x := -10.0 + k * 3.33
		_parts([[Palette.cyl_shape(0.075, 0.09, 1.16, TIMBER), Transform3D(Basis(), Vector3(x, 0.56, 7.6))]])
		_parts([[GlassHouse.spun([Vector2(0.11, 0), Vector2(0.115, 0.03), Vector2(0.075, 0.09), Vector2(0.001, 0.11)], SNOW, 0, 12), Transform3D(Basis(), Vector3(x, 1.13, 7.6))]])
		if k < 6:
			var logs := []
			for y: float in [0.50, 0.96]:
				FireHut._log(logs, Vector3(x, y, 7.6), Vector3(x + 3.33, y, 7.6), 0.042, TIMBER.lightened(0.06))
			_parts(logs)
			_cap(Vector3(x + 0.12, 0.985, 7.6), Vector3(x + 3.21, 0.985, 7.6), 0.10, 0.06)
		if k in [0, 4, 6]:
			_parts([[Palette.cyl_shape(0.035, 0.045, 0.95, Color("3a3440")), Transform3D(Basis(), Vector3(x, 1.5, 7.6))]])
			var arm := []
			FireHut._log(arm, Vector3(x, 1.95, 7.58), Vector3(x, 1.95, 8.0), 0.03, Color("3a3440"))
			_parts(arm)
			add_child(ShopInteriors.lantern(Vector3(x, 1.95, 7.95), 1.25))


func _hall() -> void:
	var c := HALL
	_put(Vector3(HALF.x * 2.0 - 0.04, EAVES, HALF.y * 2.0 - 0.04), MORTAR, c + Vector3(0, EAVES * 0.5, 0))
	for s: float in [-1.0, 1.0]:                                              # what's behind the stones of the gables
		var x := c.x + s * (HALF.x - 0.02)
		Palette._facet(_own, [Vector3(x, EAVES - 0.05, c.z - HALF.y), Vector3(x, EAVES - 0.05, c.z + HALF.y), Vector3(x, RIDGE - 0.15, c.z)], [Vector3(s, 0, 0), Vector3(s, 0, 0), Vector3(s, 0, 0)], [Vector2(0, 0), Vector2(8, 0), Vector2(4, 4)], Palette._tone(MORTAR, 3))
	var holes := []
	for x: float in WINDOWS:
		holes.append([HALF.x + x, 0.52, 1.70, 3.62])
	holes.insert(2, [HALF.x + DOOR, 0.88, -1.0, 2.75])
	_course(c + Vector3(-HALF.x, 0, HALF.y), Vector3.RIGHT, Vector3.UP, EAVES, func(y: float) -> Array: return _round(0.0, HALF.x * 2.0, y, holes))
	_course(c + Vector3(HALF.x, 0, -HALF.y), Vector3.LEFT, Vector3.UP, EAVES, func(_y: float) -> Array: return [Vector2(0, HALF.x * 2.0)])
	for s: float in [-1.0, 1.0]:                                              # the ends, up under the roof
		var rose := func(y: float) -> Array:
			var over := maxf(0.0, (y - (RIDGE - FALL * HALF.y) + 0.35) / FALL)
			var r := 1.12 * 1.12 - (y - 5.9) * (y - 5.9)
			if over > HALF.y - 0.1:
				return []
			return _round(over, HALF.y * 2.0 - over, y, [[HALF.y, sqrt(r), 0.0, 99.0]] if s < 0.0 and r > 0.0 else [])
		_course(c + Vector3(s * HALF.x, 0, s * HALF.y), Vector3(0, 0, -s), Vector3.UP, RIDGE - 0.3, rose)
		for t: float in [-1.0, 1.0]:                                             # corner stones, longer one way and then the other
			for r in 10:
				var way := r % 2 == 0
				_put(Vector3(0.86 if way else 0.50, 0.475, 0.50 if way else 0.86), TILES[r * 3 % 5].lightened(0.05), c + Vector3(s * (HALF.x - (0.34 if way else 0.16)), 0.245 + r * 0.488, t * (HALF.y - (0.16 if way else 0.34))))
	var rose_at := c + Vector3(-HALF.x, 5.9, 0)
	_ring(rose_at, Vector3.BACK, Vector3.UP, 0.98, 0.30, 0.0, TAU, 20, 0.14)
	_ring(rose_at, Vector3.BACK, Vector3.UP, 0.18, 0.09, 0.0, TAU, 8, 0.10)
	for k in 8:
		var a := TAU * k / 8.0
		var out := Vector3(0, sin(a), cos(a))
		_put(Vector3(0.12, 0.76, 0.07), TILES[2], rose_at + Vector3(-0.05, 0, 0) + out * 0.62, Basis(Vector3.RIGHT, PI / 2.0 - a))
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 24:
		glass.set_color([Color("3f6fb0"), Color("b8557f"), Color("d99a3a"), Color("4a9a90")][k / 3 % 4])
		glass.set_normal(Vector3.LEFT)
		for p: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * k / 24.0), Vector2.from_angle(TAU * (k + 1) / 24.0)]:
			glass.set_uv(p * 1.02)
			glass.add_vertex(rose_at + Vector3(-0.03, p.y * 1.02, p.x * 1.02))
	GatheringView._thing(self, glass.commit(), _lead, Vector3.ZERO, 260.0)
	for x: float in [-HALF.x - 0.05, -3.1, 3.25, HALF.x + 0.05]:              # buttresses, with a slope to each step
		for step: Array in [[2.3, 0.62, 0.0], [1.5, 0.36, 2.3]]:
			var foot := c + Vector3(x, step[2], HALF.y + step[1] * 0.5 + 0.03)
			for r in int(step[0] / 0.38):
				_put(Vector3(0.50 - 0.02 * (r % 2), step[0] / int(step[0] / 0.38) - 0.012, step[1]), TILES[(r * 2 + int(x)) % 5], foot + Vector3(0, (r + 0.5) * step[0] / int(step[0] / 0.38), 0))
			var lean := Basis(Vector3.RIGHT, 0.62)
			_put(Vector3(0.58, 0.10, step[1] * 1.15), TILES[2].lightened(0.05), foot + Vector3(0, step[0] + 0.09, 0), lean)
			_cap(foot + Vector3(-0.27, step[0] + 0.12, -0.05), foot + Vector3(0.27, step[0] + 0.12, -0.05), step[1] * 0.75, 0.13)


func _roof() -> void:
	var w := Vector3(0, FALL, -1).normalized()
	var out := HALF.y + 0.62
	var long := out * sqrt(1.0 + FALL * FALL)
	var half := HALF.x + 0.55
	for s: float in [1.0, -1.0]:
		var turn := Basis() if s > 0.0 else Basis(Vector3.UP, PI)
		var o := HALL + turn * Vector3(0, RIDGE - FALL * out, out)
		var up := turn * w
		var u := turn * Vector3.RIGHT
		var n := u.cross(up).normalized()
		_quad(o - u * half - n * 0.10, o + u * half - n * 0.10, o + u * half + up * long - n * 0.10, o - u * half + up * long - n * 0.10, -n, TIMBER, 1, Vector2.ZERO, Vector2(half * 2.0, long))
		_quad(o - u * half, o + u * half, o + u * half + up * long, o - u * half + up * long, n, SLATE[4].darkened(0.3), 3, Vector2.ZERO, Vector2(half * 2.0, long))
		_slates(o, u, up, long, Vector2(half, half))
		_snow_on(o, u, up, long, Vector2(half, half), 0.14, 0.62, 0.22, 5 + int(s))
		_put(Vector3(half * 2.0, 0.20, 0.07), TIMBER, o - Vector3(0, 0.10, 0) - n * 0.02)
		_icicles(o - u * (half - 0.2) - Vector3(0, 0.19, 0), o + u * (half - 0.2) - Vector3(0, 0.19, 0), 34)
		for x: float in [-1.0, 1.0]:                                             # boards up the ends
			var beam := []
			TeaHouse._beam(beam, o + u * half * x - n * 0.05 - up * 0.05, o + u * half * x + up * long - n * 0.05, 0.09, 0.30, TIMBER.lightened(0.05))
			_parts(beam)
		for k in 12:                                                             # rafter ends
			var tail := []
			var at := o + u * (k - 5.5) * 1.0
			TeaHouse._beam(tail, at - n * 0.19 + up * 0.08, at - n * 0.19 + up * 0.95, 0.11, 0.15, TIMBER.darkened(0.08))
			_parts(tail)
	var crest := func(i: int, j: int) -> Vector3:
		var t := i / 30.0
		var a := PI * j / 5.0
		return HALL + Vector3(lerpf(-half - 0.02, half + 0.02, t), RIDGE + 0.06 + sin(a) * (0.24 + 0.05 * sin(t * 23.0)) * smoothstep(0.0, 0.03, minf(t, 1.0 - t)), -cos(a) * 0.34)
	_sheet(crest, 30, 5, Vector3.UP)
	var stack := HALL + Vector3(-3.4, 0, -1.5)                               # the chimney
	for r in 8:
		_put(Vector3(0.98 - 0.03 * (r % 2), 0.38, 0.86 - 0.03 * (r % 2)), TILES[r * 2 % 5], stack + Vector3(0, 7.0 + r * 0.39, 0))
	_put(Vector3(1.18, 0.14, 1.06), TILES[2].lightened(0.06), stack + Vector3(0, 9.99, 0))
	for x: float in [-0.24, 0.24]:
		_parts([[GlassHouse.spun([Vector2(0.15, 0), Vector2(0.13, 0.42), Vector2(0.16, 0.46), Vector2(0.15, 0.52), Vector2(0.10, 0.52), Vector2(0.10, 0.2)], Color("a8694e"), 0, 16), Transform3D(Basis(), stack + Vector3(x, 10.04, 0))]])
	_drift(stack + Vector3(0, 10.05, 0.38), Vector2(0.52, 0.15), 0.09, 3)
	add_child(GatheringView._steam(stack + Vector3(-0.24, 10.7, 0), 0.08, 22, 1.4))


func _tower() -> void:
	const H := 2.0
	const FLOOR := 8.25
	const TOP := 11.2
	_put(Vector3(H * 2.0 - 0.04, FLOOR, H * 2.0 - 0.04), MORTAR, TOWER + Vector3(0, FLOOR * 0.5, 0))
	for k in 4:
		var turn := Basis(Vector3.UP, k * PI / 2.0)
		var at := func(p: Vector3) -> Vector3: return TOWER + turn * p
		var u := turn * Vector3.RIGHT
		var holes := [[H, 0.36, 4.5, 6.3]] if k in [0, 1] else []
		_course(at.call(Vector3(-H, 0, H)), u, Vector3.UP, FLOOR, func(y: float) -> Array: return _round(0.0, H * 2.0, y, holes))
		if not holes.is_empty():
			_window(Transform3D(turn, at.call(Vector3(0, 4.52, H + 0.02))), 0.36, 1.40)
			_ring(at.call(Vector3(0, 5.95, H)), u, Vector3.UP, 0.33, 0.22, 0.0, PI, 7, 0.13)
			_put(Vector3(0.92, 0.12, 0.24), TILES[2], at.call(Vector3(0, 4.50, H + 0.10)), turn)
			_cap(at.call(Vector3(-0.42, 4.55, H + 0.13)), at.call(Vector3(0.42, 4.55, H + 0.13)), 0.18, 0.07)
			for bar: Array in [[Vector3(0.05, 1.6, 0.05), 0.0, 5.3], [Vector3(0.70, 0.05, 0.05), 0.0, 5.0], [Vector3(0.70, 0.05, 0.05), 0.0, 5.55]]:
				_put(bar[0], Color("4a4550"), at.call(Vector3(bar[1], bar[2], H + 0.05)), turn)
		for r in 17:                                                             # corner stones
			var way := (r + k) % 2 == 0
			_put(Vector3(0.80 if way else 0.46, 0.47, 0.46 if way else 0.80), TILES[r * 3 % 5].lightened(0.05), at.call(Vector3(-H + (0.32 if way else 0.15), 0.245 + r * 0.485, H - (0.15 if way else 0.32))), turn)
		for ledge: Array in [[3.4, 0.16, 0.10], [FLOOR, 0.24, 0.24], [TOP, 0.26, 0.28]]:
			_put(Vector3(H * 2.0 + ledge[2] * 2.0 - 0.01 * (k % 2), ledge[1], 0.40), TILES[2].lightened(0.04), at.call(Vector3(0, ledge[0], H + ledge[2] - 0.2)), turn)
			if ledge[0] < TOP:
				_cap(at.call(Vector3(-H * 0.9, ledge[0] + ledge[1] * 0.5 - 0.01, H + ledge[2] * 0.5)), at.call(Vector3(H * (0.3 + 0.2 * k), ledge[0] + ledge[1] * 0.5 - 0.01, H + ledge[2] * 0.5)), ledge[2] * 0.95, 0.07)
		for r in 6:                                                              # the bell's room: a pier at each corner, an arch on each side
			_put(Vector3(0.72 - 0.03 * (r % 2), 0.44, 0.72 - 0.03 * (r % 2)), TILES[(r * 2 + k) % 5], at.call(Vector3(-H + 0.34, FLOOR + 0.34 + r * 0.45, H - 0.34)), turn)
		_ring(at.call(Vector3(0, 9.72, H - 0.12)), u, Vector3.UP, 1.02, 0.30, 0.0, PI, 13, 0.16)
		for s: float in [-1.0, 1.0]:                                             # what fills the corners over the arch
			for r in 3:
				_put(Vector3(0.62 - r * 0.17, 0.40, 0.40), TILES[(r + k) % 5].darkened(0.04), at.call(Vector3(s * (1.36 - 0.0 * r), 10.20 + r * 0.36, H - 0.30)), turn)
		_put(Vector3(2.7, 0.30, 0.40), TILES[k], at.call(Vector3(0, 11.0, H - 0.30)), turn)
		_put(Vector3(2.6, 0.62, 0.22), TILES[(k + 2) % 5].darkened(0.03), at.call(Vector3(0, FLOOR + 0.42, H - 0.20)), turn)
		_cap(at.call(Vector3(-1.2, FLOOR + 0.72, H - 0.20)), at.call(Vector3(1.2, FLOOR + 0.72, H - 0.20)), 0.20, 0.09)
		var rise := Vector3(0, 4.9, -(H + 0.55))
		var long := rise.length()
		var o: Vector3 = at.call(Vector3(0, TOP + 0.12, H + 0.55))
		var up := (turn * rise).normalized()
		var n := u.cross(up).normalized()
		Palette._facet(_own, [o - u * (H + 0.55), o + u * (H + 0.55), o + up * long], [n, n, n], [Vector2(0, 0), Vector2(5, 0), Vector2(2.5, 5)], Palette._tone(SLATE[4].darkened(0.3), 3))
		Palette._facet(_own, [o - u * (H + 0.55) - n * 0.08, o + u * (H + 0.55) - n * 0.08, o + up * long - n * 0.08], [-n, -n, -n], [Vector2(0, 0), Vector2(5, 0), Vector2(2.5, 5)], Palette._tone(TIMBER, 1))
		_slates(o, u, up, long, Vector2(H + 0.55, 0.02), 0.30, 0.34)
		_snow_on(o, u, up, long, Vector2(H + 0.55, 0.02), 0.22, 0.80, 0.15, 30 + k)
		_put(Vector3((H + 0.55) * 2.0, 0.16, 0.07), TIMBER, o - Vector3(0, 0.08, 0), turn)
		_icicles(o - u * 2.3 - Vector3(0, 0.15, 0), o + u * 2.3 - Vector3(0, 0.15, 0), 15)
		var hip := []
		FireHut._log(hip, o + u * (H + 0.55), o + up * long, 0.075, SLATE[1])
		_parts(hip)
	_put(Vector3(3.6, 0.10, 3.6), TIMBER, TOWER + Vector3(0, FLOOR + 0.05, 0))
	var beams := []
	FireHut._log(beams, TOWER + Vector3(-1.7, 10.85, 0), TOWER + Vector3(1.7, 10.85, 0), 0.12, TIMBER)
	_parts(beams)
	_parts([[GlassHouse.spun([Vector2(0.66, 0), Vector2(0.68, 0.05), Vector2(0.60, 0.16), Vector2(0.49, 0.42), Vector2(0.44, 0.72), Vector2(0.38, 0.90), Vector2(0.20, 1.02), Vector2(0.08, 1.06), Vector2(0.07, 1.22)], Color("c8963e"), 2, 28), Transform3D(Basis(), TOWER + Vector3(0, 9.58, 0))],
		[GlassHouse.spun([Vector2(0.60, 0.01), Vector2(0.45, 0.42), Vector2(0.36, 0.85), Vector2(0.001, 0.98)], Color("6e5128"), 2, 24, true), Transform3D(Basis(), TOWER + Vector3(0, 9.58, 0))],
		[GlassHouse.spun([Vector2(0.001, 0), Vector2(0.10, 0.05), Vector2(0.10, 0.16), Vector2(0.025, 0.22), Vector2(0.02, 0.9)], Color("4a4550"), 2, 14), Transform3D(Basis(), TOWER + Vector3(0, 9.46, 0))],
		[GlassHouse.spun([Vector2(0.13, 0), Vector2(0.10, 0.14), Vector2(0.03, 0.24), Vector2(0.03, 0.55), Vector2(0.11, 0.66), Vector2(0.03, 0.78), Vector2(0.001, 1.25)], Color("e0b04c"), 2, 16), Transform3D(Basis(), TOWER + Vector3(0, 16.05, 0))]])


## The windows, the door under its own little roof, and what stands by the wall.
func _front() -> void:
	var z := HALL.z + HALF.y
	for x: float in WINDOWS:
		var at := Vector3(HALL.x + x, 0, z)
		_window(Transform3D(Basis(), at + Vector3(0, 1.74, 0.02)), 0.50, 1.24)
		_ring(at + Vector3(0, 2.98, 0), Vector3.RIGHT, Vector3.UP, 0.47, 0.20, 0.0, PI, 9, 0.15)
		for s: float in [-1.0, 1.0]:
			for k in 3:
				_put(Vector3([0.17, 0.12][k % 2], 0.405, 0.30), TILES[(k * 2 + int(x) + 5) % 5].lightened(0.06), at + Vector3(s * (0.47 + [0.085, 0.06][k % 2]), 1.95 + k * 0.413, 0.0))
		_put(Vector3(1.36, 0.13, 0.40), TILES[2], at + Vector3(0, 1.67, 0.06))
		_cap(at + Vector3(-0.60, 1.725, 0.15), at + Vector3(0.45, 1.725, 0.15), 0.20, 0.07)
		_put(Vector3(0.055, 1.70, 0.07), TILES[2].darkened(0.1), at + Vector3(0, 2.58, 0.05))
		_put(Vector3(0.94, 0.05, 0.06), TILES[2].darkened(0.1), at + Vector3(0, 2.66, 0.045))
	var door := Vector3(HALL.x + DOOR, 0, z)
	add_child(ShopInteriors.furnish((load("res://assets/sites/school_shut_door.glb") as PackedScene).instantiate(), Transform3D(Basis.from_scale(Vector3(0.92, 0.92, 0.7)), door + Vector3(0, 0, 0.06)), 1, true))
	_put(Vector3(2.3, 0.14, 0.85), TILES[2], door + Vector3(0, 0.05, 0.62))
	const HOOD := 1.3
	for s: float in [-1.0, 1.0]:
		var arms := []
		TeaHouse._beam(arms, door + Vector3(s * 1.1, 2.35, 0.08), door + Vector3(s * 1.1, 3.02, 1.05), 0.10, 0.11, TIMBER)
		TeaHouse._beam(arms, door + Vector3(s * 1.1, 3.06, 0.0), door + Vector3(s * 1.1, 3.06, HOOD), 0.12, 0.13, TIMBER)
		TeaHouse._beam(arms, door + Vector3(s * 1.1, 2.1, 0.09), door + Vector3(s * 1.1, 3.0, 0.09), 0.11, 0.10, TIMBER)
		TeaHouse._beam(arms, door + Vector3(s * 1.25, 3.00, HOOD), door + Vector3(0, 4.02, HOOD), 0.10, 0.14, TIMBER.lightened(0.05))
		_parts(arms)
		var u := Vector3(0, 0, -s)
		var w := Vector3(-s, 0.82, 0).normalized()
		var o := door + Vector3(s * 1.36, 3.02, 0.70)
		var long := 1.36 * sqrt(1.0 + 0.82 * 0.82)
		var n := u.cross(w).normalized()
		_quad(o - u * 0.72, o + u * 0.72, o + u * 0.72 + w * long, o - u * 0.72 + w * long, n, SLATE[4].darkened(0.3), 3, Vector2.ZERO, Vector2(1.44, long))
		_quad(o - u * 0.72 - n * 0.05, o + u * 0.72 - n * 0.05, o + u * 0.72 + w * long - n * 0.05, o - u * 0.72 + w * long - n * 0.05, -n, TIMBER, 1, Vector2.ZERO, Vector2(1.44, long))
		_slates(o, u, w, long, Vector2(0.74, 0.74), 0.26, 0.30)
		_snow_on(o, u, w, long, Vector2(0.74, 0.74), 0.08, 0.42, 0.13, 90 + int(s))
		_icicles(o - u * 0.6 - Vector3(0, 0.03, 0), o + u * 0.6 - Vector3(0, 0.03, 0), 6)
	add_child(ShopInteriors.lantern(door + Vector3(0, 3.55, 1.05), 0.85))
	add_child(MushroomHouse.glim(door + Vector3(0, 2.6, 1.3), 8.0, 1.2))
	_parts(FireHut.stack(8, 5), Transform3D(Basis(), Vector3(-7.3, 0, z + 0.44)))
	var bench := DecorView.build_item("bench")
	bench.position = Vector3(-0.65, 0, z + 0.42)
	add_child(bench)
	var seat := StaticBody3D.new()
	seat.set_meta("seat", [Vector3.ZERO, 0.0, Decor.ITEMS.bench.seat])
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Decor.ITEMS.bench.size
	shape.position.y = Decor.ITEMS.bench.size.y * 0.5
	seat.add_child(shape)
	bench.add_child(seat)


## Little panes set in lead, round at the top: `half` as wide, and so tall below the round part.
func _window(at: Transform3D, half: float, tall: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := [Vector2(-half, 0), Vector2(half, 0)]
	for k in 13:
		rim.append(Vector2(cos(PI * k / 12.0) * half, tall + sin(PI * k / 12.0) * half))
	for k in rim.size():
		for p: Vector2 in [Vector2(0, tall * 0.6), rim[(k + 1) % rim.size()], rim[k]]:
			st.set_normal(Vector3.BACK)
			st.set_uv(p)
			st.add_vertex(Vector3(p.x, p.y, 0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.transform = at
	mi.material_override = _lead
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Somebody's in, until late.
func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 1.0
		var h := Town.hour()
		_lead.set_shader_parameter("lit", maxf(smoothstep(16.8, 18.6, h) * smoothstep(22.4, 21.9, h), smoothstep(5.2, 5.8, h) * smoothstep(8.4, 7.4, h)))
