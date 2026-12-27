class_name Sanctum
extends Node3D
## The old sanctum in Mossveil: ten fluted columns round a paved court, some still carrying their beam, one lying
## where it fell, and ivy on all of it.

const AT := Vector2(270, -255)
const ROUND := 14.0
const STONES := [Color("d3c8a6"), Color("c8bc9a"), Color("dbd1b2"), Color("bfb492"), Color("cdc3a4")]
const TALL := [10.0, 10.0, 5.2, 10.0, 10.0, 3.1, 10.0, 10.0, 6.8, 2.2]      # 0-1, 3-4 and 6-7 still carry a beam

var _faces := TownStone.Faces.new()
var _rng := RandomNumberGenerator.new()


static func ground(x: float, z: float) -> float:
	return Island.height(AT.x + x, AT.y + z)


func _ready() -> void:
	_rng.seed = 4
	var here := ground(0, 0)
	position = Vector3(AT.x, here, AT.y)
	var tops := []
	for i in 10:
		var a := i * TAU / 10.0
		var at := Vector3(cos(a) * ROUND, 0, sin(a) * ROUND)
		at.y = ground(at.x, at.z) - here
		tops.append(at)
	for i: int in [0, 3, 6]:                                                # a beam wants two columns of one height
		var level: float = maxf(tops[i].y, tops[i + 1].y) + 9.7
		_column(tops[i], level - tops[i].y, true, i)
		_column(tops[i + 1], level - tops[i + 1].y, true, i + 1)
		_beam(tops[i] + Vector3(0, level - tops[i].y, 0), tops[i + 1] + Vector3(0, level - tops[i + 1].y, 0), i)
	for i: int in [2, 5, 8, 9]:
		_column(tops[i], TALL[i], false, i)
	_fallen(here)
	_court(here)
	_faces.put(self)
	_green(tops, here)


func _dye() -> Color:
	var c: Color = STONES[_rng.randi() % STONES.size()]
	return c.lerp(TownStone.MOSS, _rng.randf_range(0.15, 0.4)) if _rng.randf() < 0.2 else c


## One fluted drum of a column: `r0` below, `r1` above; `broken` leaves its top ragged.
func _drum(xf: Transform3D, r0: float, r1: float, high: float, broken := false) -> void:
	const FLUTES := 16
	const STEPS := [[0.0, 0.0], [0.16, 0.0], [0.34, 0.085], [0.66, 0.085], [0.84, 0.0], [1.0, 0.0]]
	var dye := Palette._tone(_dye(), 3)
	var shift := Vector2(_rng.randf(), _rng.randf()) * 7.0
	var z := Vector2.ZERO
	for f in FLUTES:
		for e in 5:
			var ring := []
			for q: Array in [STEPS[e], STEPS[e + 1]]:
				var a: float = TAU * (f + q[0]) / FLUTES
				var out := Vector3(sin(a), 0, cos(a))
				var top: float = high - 0.03
				if broken:
					top = high * (0.72 + 0.28 * sin(a * 2.0 + shift.x) * cos(a * 3.0 + shift.y))
				ring.append([out * (r0 - q[1]) + Vector3(0, 0.03, 0), out * (r1 - q[1]) + Vector3(0, top, 0), out * (r0 - q[1] - 0.05), out * (r1 - q[1] - (0.05 if not broken else 0.4)) + Vector3(0, high if not broken else top + 0.05 - 0.2 * absf(sin(a * 5.0)), 0)])
			var p: Array = [ring[0][0], ring[1][0], ring[1][1], ring[0][1]]
			var n := (p[1] - p[0] as Vector3).cross(Vector3.UP).normalized() * -1.0
			if n.dot(p[0]) < 0.0:
				n = -n
			var u := shift + Vector2(f * 0.36 + e * 0.07, 0)
			var w := Vector2(0.07, 0)
			var v := Vector2(0, high)
			_faces.quad(xf * p[0], xf * p[1], xf * p[2], xf * p[3], xf.basis * n, u, u + w, u + w + v, u + v, dye, true)
			_faces.quad(xf * ring[0][2], xf * ring[1][2], xf * p[1], xf * p[0], xf.basis * (n - Vector3.UP * 0.8).normalized(), u, u + w, u + w, u, dye)
			_faces.quad(xf * p[3], xf * p[2], xf * ring[1][3], xf * ring[0][3], xf.basis * (n + Vector3.UP * (0.8 if not broken else 2.0)).normalized(), u, u + w, u + w + Vector2(0, 0.4), u + Vector2(0, 0.4), dye.darkened(0.12) if broken else dye, broken)


func _column(at: Vector3, high: float, whole: bool, k: int) -> void:
	TownStone.put(self, TownStone.turned([[1.02, 0.42], [1.12, 0.50], [1.12, 0.62], [1.00, 0.72], [0.98, 0.78], [1.06, 0.86], [1.02, 0.95], [0.86, 1.0]], STONES[k % 5], 28), Transform3D(Basis(), at))
	var foot := []
	CottageKit._put(foot, Vector3(2.5, 0.75, 2.5), STONES[(k + 1) % 5].darkened(0.10), at + Vector3(0, 0.05, 0), Basis(Vector3.UP, -k * TAU / 10.0))
	CottageKit._join(self, foot)
	var y := 1.0
	var till := high - (0.95 if whole else 0.0)
	var many := maxi(1, roundi((till - y) / 1.15))
	var tall := (till - y) / many
	for q in many:
		var r0 := lerpf(0.92, 0.80, (y - 1.0) / 8.0)
		var off := Vector3(_rng.randf_range(-0.03, 0.03), 0, _rng.randf_range(-0.03, 0.03))
		_drum(Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.05, 0.05)), at + off + Vector3(0, y, 0)), r0, r0 - 0.12 * tall / 8.0, tall, not whole and q == many - 1)
		y += tall
	var core := Palette.cyl(0.62, 0.74, high - 0.6 if whole else high - tall * 0.75, STONES[3].darkened(0.25), at + Vector3(0, (high - 0.6 if whole else high - tall * 0.75) / 2.0, 0))
	core.set_meta("piece", true)
	add_child(core)
	_bump(Transform3D(Basis(), at + Vector3(0, high / 2.0, 0)), 0.95, high)
	if whole:
		TownStone.put(self, TownStone.turned([[0.80, 0.0], [0.88, 0.05], [0.84, 0.12], [0.86, 0.22], [1.06, 0.44], [1.18, 0.52], [1.18, 0.60]], STONES[(k + 2) % 5], 28), Transform3D(Basis(), at + Vector3(0, till, 0)))
		var top := []
		CottageKit._put(top, Vector3(2.5, 0.35, 2.5), STONES[k % 5], at + Vector3(0, till + 0.77, 0), Basis(Vector3.UP, -k * TAU / 10.0))
		CottageKit._join(self, top)


## Two courses of long stones from one column to the next, the upper one with gaps in it.
func _beam(a: Vector3, b: Vector3, k: int) -> void:
	var way := (b - a).normalized()
	var turn := Basis(way, Vector3.UP, way.cross(Vector3.UP))
	var long := a.distance_to(b)
	var parts := []
	for s: float in [-0.5, 0.5]:
		var x := -0.95
		for q in 2:
			var w: float = (long + 1.9) * (0.5 if s > 0.0 else [0.44, 0.56][q])
			CottageKit._put(parts, Vector3(w - 0.03, 0.85, 0.80), _dye(), a + way * (x + w / 2.0) + turn.z * s * 0.82 + Vector3(0, 0.425, 0), turn)
			x += w
	var x := -1.05
	var q := 0
	while x < long + 0.9:
		var w := minf(_rng.randf_range(0.9, 1.5), long + 1.05 - x)
		if (q + k) % 5 != 3:
			CottageKit._put(parts, Vector3(w - 0.03, 0.34, 1.95 - 0.2 * _rng.randf()), _dye().lightened(0.04), a + way * (x + w / 2.0) + Vector3(0, 1.02, 0), turn * Basis(Vector3.UP, _rng.randf_range(-0.02, 0.02)))
		x += w
		q += 1
	for e in int(long / 0.62):                                              # small blocks under the ledge
		for s: float in [-1.0, 1.0]:
			if _rng.randf() < 0.85:
				CottageKit._put(parts, Vector3(0.26, 0.16, 0.12), STONES[2], a + way * (0.3 + e * 0.62) + turn.z * s * 0.87 + Vector3(0, 0.76, 0), turn)
	CottageKit._join(self, parts)


func _bump(xf: Transform3D, r: float, high: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1 | Solid.BIG
	var it := CollisionShape3D.new()
	var tube := CylinderShape3D.new()
	tube.radius = r
	tube.height = high
	it.shape = tube
	it.transform = xf
	body.add_child(it)
	add_child(body)


## The one that fell inward lies in its drums, half sunk, with its head at the end.
func _fallen(here: float) -> void:
	var a := 9.0 * TAU / 10.0
	var from := Vector3(cos(a), 0, sin(a)) * 11.2
	var way := (-from).normalized().rotated(Vector3.UP, 0.38)
	for k in 6:
		var at := from + way * (k * 1.42 + (0.4 if k > 2 else 0.0)) + way.cross(Vector3.UP) * _rng.randf_range(-0.22, 0.22)
		at.y = ground(at.x, at.z) - here + 0.42
		var along := way.rotated(Vector3.UP, _rng.randf_range(-0.16, 0.16))
		var turn := Basis(along.cross(Vector3.UP), along, Vector3.UP).orthonormalized() * Basis(Vector3.UP, _rng.randf() * TAU)
		_drum(Transform3D(turn, at), 0.90 - k * 0.015, 0.89 - k * 0.015, 1.25, k == 0)
		var core := Palette.cyl(0.80, 0.80, 1.2, STONES[3].darkened(0.1))
		core.transform = Transform3D(turn, at + along * 0.62)
		add_child(core)
		_bump(Transform3D(turn, at + along * 0.62), 0.92, 1.25)


## What's left of the paving: rings of flat stones, sunk in the grass, round a moon.
func _court(here: float) -> void:
	var parts := []
	for ring in range(1, 8):
		var r := ring * 1.12 + 0.5
		var many := roundi(TAU * r / 1.15)
		for k in many:
			if _rng.randf() < 0.10 + ring * 0.055:
				continue
			var a := TAU * (k + 0.5 * (ring % 2)) / many
			var at := Vector3(cos(a), 0, sin(a)) * r
			at.y = ground(at.x, at.z) - here
			var n := Vector3(ground(at.x - 0.4, at.z) - ground(at.x + 0.4, at.z), 0.8, ground(at.x, at.z - 0.4) - ground(at.x, at.z + 0.4)).normalized()
			var out := Vector3(cos(a), 0, sin(a))
			var side := n.cross(out).normalized()
			CottageKit._put(parts, Vector3(snappedf(TAU * r / many - 0.06, 0.05), 0.22, 1.04), _dye().darkened(0.12), at + n * _rng.randf_range(-0.07, -0.03), Basis(side, n, side.cross(n)) * Basis(Vector3.RIGHT, _rng.randf_range(-0.03, 0.03)))
	CottageKit._join(self, parts)
	var level := -INF
	for k in 8:
		level = maxf(level, ground(cos(k * TAU / 8.0) * 1.1, sin(k * TAU / 8.0) * 1.1) - here)
	TownStone.put(self, TownStone.slab(1.05, 0.10, STONES[2], 36, 0.0), Transform3D(Basis(), Vector3(0, level, 0)))
	var moon := []
	for q in 21:
		var a := lerpf(0.5, TAU - 0.5, q / 20.0)
		CottageKit._put(moon, Vector3(0.30 * sin(PI * (q + 1) / 22.0) + 0.03, 0.03, 0.19), Color("7d8aa8"), Vector3(cos(a) * 0.62, level + 0.10, sin(a) * 0.62), Basis(Vector3.UP, -a))
	CottageKit._join(self, moon)


## Ivy up the columns and hanging off the beams, ferns at their feet, and moss.
func _green(tops: Array, here: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	for i in 10:
		var foot: Vector3 = tops[i]
		var high: float = minf(TALL[i], 9.0)
		for vine in 3 + i % 2:
			var a := _rng.randf() * TAU
			var last := foot + Vector3(sin(a), 0, cos(a)) * 1.28 + Vector3(0, 0.3, 0)
			var climb := high * _rng.randf_range(0.35, 0.95)
			var y := 0.95
			while y < climb:
				a += _rng.randf_range(-0.16, 0.20)
				var out := Vector3(sin(a), 0, cos(a))
				var p := foot + out * (lerpf(0.95, 0.83, y / 9.0)) + Vector3(0, y, 0)
				TownKit.tube(st, last, p, 0.022 * (1.2 - y / high), 0.020 * (1.2 - y / high), Color("5d5238"), 5)
				for j in 3:
					TownKit.leaf(st, p + out * 0.02 + Vector3(0, j * 0.07, 0), (out.cross(Vector3.UP) * (1.0 if j % 2 else -1.0) + Vector3(0, _rng.randf_range(-0.7, 0.3), 0)).normalized(), (out + Vector3(0, 0.3, 0)).normalized(), _rng.randf_range(0.16, 0.28), OldBridge.MOSS[_rng.randi() % 4].darkened(_rng.randf() * 0.15))
				last = p
				y += 0.22
		for f in 2:
			var a := _rng.randf() * TAU
			var p := foot + Vector3(sin(a), 0, cos(a)) * 1.75
			p.y = ground(p.x, p.z) - here
			OldBridge._fern(st, p, _rng.randf_range(0.55, 0.9), _rng)
	for i: int in [0, 3, 6]:
		var a: Vector3 = tops[i]
		var b: Vector3 = tops[i + 1]
		var level := maxf(a.y, b.y) + 9.7
		var side := (b - a).cross(Vector3.UP).normalized()
		for k in 26:
			var s := 1.0 if k % 2 else -1.0
			var p := a.lerp(b, _rng.randf_range(0.05, 0.95)) + side * s * 0.98
			p.y = level + 1.2
			var many := _rng.randi_range(4, 16)
			for j in many:
				var q := p + Vector3(_rng.randf_range(-0.04, 0.04), -0.15, _rng.randf_range(-0.04, 0.04))
				TownKit.tube(st, p, q, 0.010, 0.009, Color("5d5238"), 4)
				TownKit.leaf(st, q, ((b - a).normalized() * (1.0 if j % 2 else -1.0) + Vector3(0, -0.6, 0)).normalized(), (side * s + Vector3(0, 0.35, 0)).normalized(), _rng.randf_range(0.15, 0.24), OldBridge.MOSS[(j + k) % 4])
				if j % 5 == 4 and k % 3 == 0:
					TownKit.flower(st, q + side * s * 0.04, side * s, 0.07, Color("fff4ea"))
				p = q
	for k in 120:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(1.6, 9.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		p.y = ground(p.x, p.z) - here + 0.05
		var big := _rng.randf_range(0.06, 0.16)
		TownKit.ball(st, p, Vector3(big, big * 0.4, big * 1.1), OldBridge.MOSS[k % 4].darkened(0.2), 8)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = TownGrowth._material(TownKit.PAINT)
	mi.visibility_range_end = 120.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
