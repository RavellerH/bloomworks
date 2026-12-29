class_name CoalKiln
extends RefCounted
## The charcoal kiln below the Ember Crater, as Gathering builds it: a dome of bricks that breathes, with an iron door,
## a slate roof beside it to work under, and a pale stone on the wall that a stick of charcoal draws on. The floor is y = 0.

const WIDE := 4.3
const BACK := -2.9
const FRONT := 3.4
const AT := Vector3(-1.7, 0, -0.55)      # the dome
const BIG := 1.75
const HIGH := 2.95
const BRICK := Color("8d6656")
const SLATE := Color("66707f")
const IRON := Color("4b4854")
const BLACK := Color("35323a")
const PALE := Color("e6dfd2")
const BOARD := Vector3(2.25, 1.42, -2.66)
const STEP := 1.4
const HEARTH := Vector3(-3.35, 0, 2.7)
const BLOCK := Vector2(4.0, 6.4)
const CART := Vector2(-4.8, 6.4)
const BENCH := Vector2(0.4, 9.5)
const BOWL := Vector2(2.6, 9.3)
const GATE := Vector2(9.0, 7.0)
const TOWN := "Charcoal\nfrom the crater"
const THINGS := [Rect2(-3.95, -2.9, 4.45, 4.75), Rect2(-4.1, 2.05, 1.5, 1.2), Rect2(-4.7, 3.05, 4.9, 0.95), Rect2(2.6, 3.05, 2.1, 0.95), Rect2(3.05, -3.0, 1.6, 4.9), Rect2(0.2, -3.3, 4.4, 1.05),
	Rect2(2.4, 1.75, 1.4, 1.3), Rect2(0.15, 1.85, 0.9, 0.9), Rect2(-5.9, 5.6, 2.2, 1.6), Rect2(3.35, 5.75, 1.3, 1.3), Rect2(-0.8, 9.2, 2.4, 0.25), Rect2(2.0, 8.7, 1.2, 1.2)]
const TURNS := [Vector2(1.7, 2.95), Vector2(0.6, 2.9), Vector2(-0.4, 2.45), Vector2(-1.7, 2.45), Vector2(-2.4, 2.45), Vector2(1.6, 1.3), Vector2(1.6, 0.0), Vector2(1.6, -1.6), Vector2(2.6, -1.6), Vector2(1.4, 4.9),
	Vector2(-3.4, 4.6), Vector2(-3.4, 7.6), Vector2(-6.2, 5.2), Vector2(-6.2, 7.6), Vector2(3.0, 5.4), Vector2(3.0, 7.4), Vector2(5.0, 5.4), Vector2(5.0, 7.4), Vector2(-1.2, 8.8), Vector2(1.8, 8.5), Vector2(3.5, 8.4), Vector2(3.5, 10.2), Vector2(1.8, 10.2), Vector2(-1.2, 10.0)]
const WHO := [[7.4, 21.0, "keep", "o"], [8.6, 17.6, "wood", "a"], [17.7, 21.2, "rest", "a"]]
const TALK := [
	["“Is it done?” “It's done when the smoke turns blue”", "“You've got some on your nose.” “I've got some on everything”", "The kiln breathes in, and the cracks go dark. It breathes out, and they glow"],
	["“Don't open it yet.” “I'm only looking at the door”", "“Who drew that?” “It wasn't me. I can't draw”", "“Two days it burns, and nobody's allowed to hurry it”"],
	["“Warm your back on the bricks. It's better than a stove”", "“See that small light? That's somebody's stove.” “With our coal in it”", "Something crackles softly inside the dome"],
]
const INSIDE := []
const LANTERNS := [Vector3(1.9, 2.55, 0.4)]


# ---- what it's made of ----

static func ruin(_sea: float) -> Array:
	var out := TeaHouse.stones(true, WIDE - 0.3, BACK + 0.25, FRONT - 0.25)
	_dome(out, 0, 3, true)
	for post: Array in [[Vector3(0.6, -0.3, 2.3), 1.0, 0.09], [Vector3(4.0, -0.3, BACK + 0.3), 1.7, -0.06]]:
		TeaHouse._block(out, Vector3(0.18, post[1], 0.18), TeaHouse.OLD, Transform3D(Basis(Vector3.BACK, post[2]), post[0] + Vector3(0, post[1] * 0.5, 0)))
	return out


static func parts(k: int, _sea: float) -> Array:
	return TeaHouse.stones(false, WIDE - 0.3, BACK + 0.25, FRONT - 0.25) + _frame() if k == 0 else _shell()


static func when(at: Vector3) -> float:
	return clampf((at.y + 0.8) / 6.0, 0.0, 1.0)


static func _round(y: float) -> float:
	return BIG if y < 0.9 else maxf(BIG * cos((y - 0.9) / (HIGH - 0.9) * 1.36), 0.36)


static func _hole(x: float, y: float, wide := 0.52) -> bool:
	return absf(x) < wide and (y < 0.80 or pow(x / wide, 2.0) + pow((y - 0.80) / (wide + 0.08), 2.0) < 1.0)


## So many courses of the dome, brick by brick, with the way in left open.
static func _dome(out: Array, from: int, till: int, broken := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 70 + from
	const HI := 0.17
	for row in range(from, till):
		var y := (row + 0.5) * HI
		var r := _round(y)
		var lean := atan2(_round(y - 0.08) - _round(y + 0.08), 0.16)
		var many := maxi(int(round(TAU * r / 0.33)), 7)
		for k in many:
			var a := TAU * (k + 0.5 * (row % 2)) / many
			var p := Vector3(sin(a) * r, y, cos(a) * r)
			if p.z > 0.0 and _hole(p.x, y, 0.60) or broken and rng.randf() < 0.25 + row * 0.22:
				continue
			var dye := BRICK.darkened([0.0, 0.10, 0.05, 0.20, 0.14][rng.randi() % 5])
			if rng.randf() < 0.14:
				dye = dye.lerp(BLACK, 0.45)
			TeaHouse._block(out, Vector3(snappedf(TAU * r / many - 0.018, 0.01), HI - 0.016, 0.20), dye, Transform3D(Basis(Vector3.UP, a + rng.randf_range(-0.02, 0.02)) * Basis(Vector3.RIGHT, -lean), AT + p))


## The clay behind the bricks: dark, and without a gap.
static func _lining(from: float, till: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROUND := 40
	var rows := int((till - from) / 0.10)
	for j in rows:
		var y0 := lerpf(from, till, j / float(rows))
		var y1 := lerpf(from, till, (j + 1) / float(rows))
		for i in ROUND:
			var a := TAU * i / ROUND
			var b := TAU * (i + 1) / ROUND
			var r0 := _round(y0) - 0.05
			var r1 := _round(y1) - 0.05
			if cos((a + b) * 0.5) > 0.0 and _hole(sin((a + b) * 0.5) * r0, (y0 + y1) * 0.5):
				continue
			for face: float in [1.0, -1.0]:
				var n := Vector3(sin((a + b) * 0.5), 0.2, cos((a + b) * 0.5)).normalized() * face
				TeaHouse._sheet(st, [Vector3(sin(a) * r0, y0, cos(a) * r0), Vector3(sin(b) * r0, y0, cos(b) * r0), Vector3(sin(b) * r1, y1, cos(b) * r1), Vector3(sin(a) * r1, y1, cos(a) * r1)], n, Palette._tone(BRICK.darkened(0.62), 0))
	return ReedHouse._closed(st)


## Iron round the dome.
static func _hoop(y: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := _round(y) + 0.115
	for i in 40:
		var a := TAU * i / 40.0
		var b := TAU * (i + 1) / 40.0
		if cos(a) > 0.0 and absf(sin((a + b) * 0.5) * r) < 0.72 and y < 1.5:
			continue
		var p := Vector3(sin(a), 0, cos(a))
		var q := Vector3(sin(b), 0, cos(b))
		var up := Vector3(0, 0.045, 0)
		TeaHouse._sheet(st, [p * r - up, q * r - up, q * r + up, p * r + up], (p + q).normalized(), Palette._tone(IRON, 2))
		TeaHouse._sheet(st, [p * r + up, q * r + up, q * (r - 0.12) + up, p * (r - 0.12) + up], Vector3.UP, Palette._tone(IRON, 2))
	return ReedHouse._closed(st)


static func _slope(x: float) -> float:
	return 3.62 - 0.27 * (x - 0.3)


static func _frame() -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 12:                                                              # flags of stone, for a floor
		for j in 9:
			TeaHouse._put(out, Vector3(0.705, 0.07, 0.69), TeaHouse.STONE.darkened(0.10 + 0.05 * (rng.randi() % 4)), Vector3(-3.96 + i * 0.72, -0.035 - 0.004 * (rng.randi() % 3), BACK + 0.36 + j * 0.70))
	for k in 3:
		TeaHouse._put(out, Vector3(2.2, 0.10, 0.42), TeaHouse.STONE.darkened(0.06 + 0.05 * (k % 2)), Vector3(STEP, -0.22 - k * 0.2, FRONT + 0.36 + k * 0.38))
	_dome(out, 0, 9)
	out.append([_lining(0.0, 1.5), Transform3D(Basis(), AT)])
	for s: float in [-1.0, 1.0]:                                              # the way in: a collar of bricks, with an arch over it
		for row in 5:
			for deep in 2:
				TeaHouse._put(out, Vector3(0.20, 0.154, 0.27), BRICK.darkened([0.02, 0.14, 0.08][(row + deep) % 3]), AT + Vector3(s * 0.63, 0.085 + row * 0.17, 1.60 + deep * 0.285))
	for k in 9:
		var a := PI * (k + 0.5) / 9.0
		for deep in 2:
			TeaHouse._block(out, Vector3(0.20, 0.205, 0.27), BRICK.darkened([0.0, 0.12, 0.06][(k + deep) % 3]), Transform3D(Basis(Vector3.BACK, a), AT + Vector3(cos(a) * 0.63, 0.83 + sin(a) * 0.68, 1.60 + deep * 0.285)))
	for x: float in [0.6, 4.0]:
		for z: float in [BACK + 0.3, 2.3]:
			TeaHouse._put(out, Vector3(0.17, snappedf(_slope(x) - 0.20, 0.01), 0.17), TeaHouse.OAK, Vector3(x, (_slope(x) - 0.20) * 0.5, z))
			TeaHouse._put(out, Vector3(0.26, 0.12, 0.26), TeaHouse.STONE.darkened(0.15), Vector3(x, 0.05, z))
			TeaHouse._beam(out, Vector3(x, _slope(x) - 0.85, z), Vector3(x, _slope(x) - 0.28, z - signf(z) * 0.55), 0.09, 0.10, TeaHouse.OAK.lightened(0.05))
		TeaHouse._put(out, Vector3(0.16, 0.18, 6.0), TeaHouse.OAK, Vector3(x, _slope(x) - 0.20, -0.15))
	for k in 7:
		var z := -2.95 + k * 0.94
		TeaHouse._beam(out, Vector3(0.25, _slope(0.25) - 0.06, z), Vector3(4.75, _slope(4.75) - 0.06, z), 0.09, 0.11, TeaHouse.OAK.lightened(0.04))
	return out


static func _shell() -> Array:
	var out := []
	_dome(out, 9, 17)
	out.append([_lining(1.5, HIGH), Transform3D(Basis(), AT)])
	for y: float in [0.66, 1.62, 2.30]:
		out.append([_hoop(y), Transform3D(Basis(), AT + Vector3(0, y, 0))])
	for row in 9:                                                             # the chimney
		for k in 7:
			var a := TAU * (k + 0.5 * (row % 2)) / 7.0
			var r := 0.33 if row < 7 else 0.39
			TeaHouse._block(out, Vector3(0.32 if row < 7 else 0.37, 0.155, 0.17), BRICK.darkened([0.12, 0.22, 0.05, 0.3][(k * 3 + row) % 4]), Transform3D(Basis(Vector3.UP, a), AT + Vector3(sin(a) * r, 2.86 + row * 0.17, cos(a) * r)))
	var tilt := Basis(Vector3.BACK, -atan(0.27))
	for k in 15:                                                              # boards, and slates on them
		var x := 0.27 + (k + 0.5) * 0.30
		TeaHouse._block(out, Vector3(0.295, 0.04, 6.1), TeaHouse.PINE.darkened(0.12 + 0.05 * (k % 3)), Transform3D(tilt, Vector3(x, _slope(x) + 0.015, -0.12)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for row in 13:
		for k in 17:
			var x := 0.42 + row * 0.352
			var z := -3.10 + (k + 0.5 * (row % 2)) * 0.363
			var one := Basis(Vector3.BACK, -atan(0.27) + 0.055) * Basis(Vector3.UP, rng.randf_range(-0.03, 0.03))
			TeaHouse._block(out, Vector3(0.45, 0.028, 0.35), SLATE.darkened([0.0, 0.08, 0.16, 0.04, 0.24][rng.randi() % 5]).lerp(BRICK, 0.12 * (rng.randi() % 2)), Transform3D(one, Vector3(x, _slope(x) + 0.062 + 0.003 * (rng.randi() % 3), z)))
	for z: float in [-3.18, 2.97]:
		TeaHouse._beam(out, Vector3(0.2, _slope(0.2) + 0.03, z), Vector3(4.85, _slope(4.85) + 0.03, z), 0.06, 0.20, TeaHouse.OAK)
	TeaHouse._put(out, Vector3(0.07, 0.22, 6.2), TeaHouse.OAK, Vector3(0.22, _slope(0.22) + 0.04, -0.1))
	for k in 12:                                                              # the wall behind, boards standing up
		var x := 0.70 + (k + 0.5) * 0.268
		TeaHouse._put(out, Vector3(0.258, snappedf(_slope(x) - 0.16, 0.01), 0.05), TeaHouse.PINE.darkened([0.18, 0.26, 0.14, 0.22][k * 3 % 4]), Vector3(x, (_slope(x) - 0.16) * 0.5, BACK + 0.10))
	for y: float in [0.45, 2.42]:
		TeaHouse._put(out, Vector3(3.3, 0.11, 0.05), TeaHouse.OAK, Vector3(2.3, y, BACK + 0.15))
	return out


static func panes() -> Array:
	return []


static func solids(v: GatheringView, house: Node3D, walls: bool, _sea: float) -> void:
	v._solid(house, Vector3(8.9, 1.6, 6.7), Transform3D(Basis(), Vector3(0, -0.8, 0.25)))
	v._solid(house, Vector3(2.2, 0.2, 1.9), Transform3D(Basis(Vector3.RIGHT, 0.50), Vector3(STEP, -0.50, FRONT + 0.84)))
	for x: float in [0.6, 4.0]:
		for z: float in [BACK + 0.3, 2.3]:
			v._solid(house, Vector3(0.2, 3.0, 0.2), Transform3D(Basis(), Vector3(x, 1.5, z)))
	for turn: float in [0.0, PI / 6.0, PI / 3.0]:
		v._solid(house, Vector3(3.2, 1.5, 1.72 if turn == 0.0 else 1.9), Transform3D(Basis(Vector3.UP, turn), AT + Vector3(0, 0.75, 0)))
		v._solid(house, Vector3(1.72, 1.5, 3.2) if turn == 0.0 else Vector3(1.6, 1.5, 3.2), Transform3D(Basis(Vector3.UP, turn), AT + Vector3(0, 0.75, 0)))
	v._solid(house, Vector3(1.5, 1.6, 0.75), Transform3D(Basis(), AT + Vector3(0, 0.8, 1.68)))
	if not walls:
		return
	v._solid(house, Vector3(2.4, 1.0, 2.4), Transform3D(Basis(), AT + Vector3(0, 1.95, 0)))
	v._solid(house, Vector3(1.3, 2.0, 1.3), Transform3D(Basis(), AT + Vector3(0, 3.2, 0)))
	v._solid(house, Vector3(3.4, 2.7, 0.2), Transform3D(Basis(), Vector3(2.3, 1.35, BACK + 0.12)))
	v._solid(house, Vector3(4.75, 0.16, 6.2), Transform3D(Basis(Vector3.BACK, -atan(0.27)), Vector3(2.5, _slope(2.5) + 0.04, -0.1)))


# ---- what's put into it ----

static func trim() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for k in 4:                                                               # herbs drying, on hooks along the beam
		var x := 1.1 + k * 0.72
		var top := Vector3(x, 2.40, BACK + 0.24)
		TownKit.tube(st, top + Vector3(0, 0.03, -0.08), top, 0.012, 0.012, IRON, 5)
		TownKit.tube(st, top - Vector3(0, 0.05, 0), top - Vector3(0, 0.075, 0), 0.022, 0.022, Color("e8dcc4"), 8)
		for i in 13:
			var a := rng.randf() * TAU
			var end := top + Vector3(cos(a) * 0.075, -rng.randf_range(0.24, 0.36), 0.02 + sin(a) * 0.05)
			TownKit.tube(st, top, end, 0.004, 0.003, Color("7f8f63"), 4)
			for j in 4:
				TownKit.ball(st, end.lerp(top, j * 0.09), Vector3(0.011, 0.014, 0.011), [Color("a98cc0"), Color("d8b46a"), Color("8fa07a"), Color("c98ba0")][k].darkened(rng.randf() * 0.2), 5)
	return st.commit()


## A sack, filled to the top with charcoal.
static func _sack(out: Array, at: Vector3, tall: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SHAPE := [Vector2(0.20, 0.0), Vector2(0.255, 0.10), Vector2(0.265, 0.35), Vector2(0.24, 0.65), Vector2(0.205, 0.86), Vector2(0.235, 0.95), Vector2(0.225, 1.0), Vector2(0.18, 0.93)]
	var dye := Palette._tone(Color("c4a77c"), 0)
	for j in SHAPE.size() - 1:
		for i in 16:
			var p := func(u: int, w: int) -> Vector3:
				var a := TAU * u / 16.0
				var r: float = SHAPE[w].x * (1.0 + 0.045 * sin(a * 5.0 + w) + 0.03 * sin(a * 3.0))
				return Vector3(cos(a) * r, SHAPE[w].y * tall, sin(a) * r)
			var q := [p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), p.call(i, j + 1)]
			var n: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
			var mid := Vector3(q[0].x, 0, q[0].z)
			TeaHouse._sheet(st, q, n if n.dot(mid) > 0.0 or j >= 6 else -n, dye, i * 0.2)
	out.append([ReedHouse._closed(st), Transform3D(Basis(Vector3.UP, at.x * 3.0), at)])
	_coal(out, at + Vector3(0, tall * 0.93, 0), 0.16, 11, int(at.x * 10.0))


static func _coal(out: Array, at: Vector3, wide: float, many: int, seeds: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seeds
	for k in many:
		var a := k * 2.4
		var r := wide * sqrt((k + 0.5) / many)
		TeaHouse._block(out, Vector3(0.10, 0.07, 0.08), BLACK.lightened(0.04 * (k % 3)), Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)), at + Vector3(cos(a) * r, 0.05 * (1.0 - r / wide), sin(a) * r)))


static func gift() -> Array:
	var out := []
	_sack(out, Vector3(-0.27, 0, 0.0), 0.50)
	_sack(out, Vector3(0.24, 0, 0.08), 0.42)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	for k in 7:                                                               # drawing sticks, tied with a ribbon
		var a := TAU * k / 6.0
		var by := Vector3(cos(a), 0, sin(a)) * (0.028 if k < 6 else 0.0)
		TownKit.tube(st, Vector3(0.56, 0.0, 0.2) + by, Vector3(0.56, 0.24 + 0.02 * (k % 3), 0.2) + by * 1.3, 0.013, 0.012, BLACK, 6)
	TownKit.tube(st, Vector3(0.56, 0.11, 0.2), Vector3(0.56, 0.135, 0.2), 0.047, 0.047, Color("e58fa8"), 12)
	return [out, st.commit()]


static var _ember: ShaderMaterial


static func ember() -> ShaderMaterial:
	if _ember == null:
		_ember = ShaderMaterial.new()
		_ember.shader = Shade.of("
shader_type spatial;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	float n = sin(at.x * 41.0 + 2.0 * sin(at.z * 33.0)) * sin(at.z * 47.0 + 2.0 * sin(at.x * 29.0 + at.y * 21.0));
	float breath = 0.5 + 0.5 * sin(TIME * 0.9);
	float hot = smoothstep(-0.55, 0.65, n + 0.55 * breath - 0.1);
	ALBEDO = mix(vec3(0.05, 0.035, 0.04), vec3(0.45, 0.10, 0.03), hot);
	EMISSION = mix(vec3(0.22, 0.012, 0.0), vec3(1.0, 0.17, 0.015), hot * hot) * hot * (0.35 + 0.75 * breath);
	ROUGHNESS = 0.95;
}
")
	return _ember


static func _glow(on: Node3D, mesh: Mesh, at: Transform3D, far := 60.0) -> void:
	var it := MeshInstance3D.new()
	it.mesh = mesh
	it.material_override = ember()
	it.transform = at
	it.visibility_range_end = far
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(it)


static func furnish(v: GatheringView, house: Node3D, _sea: float) -> void:
	var out := []
	var kiln := Kiln.new()
	kiln.position = AT
	kiln.main = v.main
	house.add_child(kiln)
	v.kiln = kiln
	v._touch(house, "kiln.door", Vector3(1.3, 1.5, 0.35), AT + Vector3(0, 0.8, 2.15))
	house.add_child(v._steam(AT + Vector3(0, 4.45, 0), 0.10, 26, 1.7))
	# the slab, in its frame, with a ledge for the charcoal
	TeaHouse._put(out, Vector3(2.20, 1.36, 0.06), PALE, BOARD)
	for s: float in [-1.0, 1.0]:
		TeaHouse._put(out, Vector3(0.09, 1.54, 0.10), TeaHouse.OAK, BOARD + Vector3(s * 1.145, 0, 0.0))
		TeaHouse._put(out, Vector3(2.38, 0.09, 0.10), TeaHouse.OAK, BOARD + Vector3(0, s * 0.725, 0.002))
	TeaHouse._put(out, Vector3(2.2, 0.04, 0.20), TeaHouse.OAK, BOARD + Vector3(0, -0.70, 0.12))
	var stick := Stick.new()
	stick.position = BOARD + Vector3(0, 0, 0.034)
	house.add_child(stick)
	v.stick = stick
	v._touch(house, "kiln.draw", Vector3(2.2, 1.4, 0.3), BOARD + Vector3(0, 0, 0.1))
	# firewood along the open side, sacks by the steps
	for part: Array in FireHut.stack(19, 7):
		out.append([part[0], Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(3.82, 0, -0.45)) * part[1]])
	v._solid(house, Vector3(0.85, 1.35, 4.0), Transform3D(Basis(), Vector3(3.82, 0.67, -0.45)))
	_sack(out, Vector3(3.05, 0, 2.55), 0.78)
	_sack(out, Vector3(3.42, 0, 2.18), 0.70)
	v._solid(house, Vector3(0.75, 0.8, 0.75), Transform3D(Basis(), Vector3(3.2, 0.4, 2.35)))
	# a small hearth of hot ash, with potatoes in it
	for row in 3:
		for k in 8:
			var a := TAU * (k + 0.5 * (row % 2)) / 8.0
			TeaHouse._block(out, Vector3(0.25, 0.155, 0.13), BRICK.darkened([0.04, 0.16, 0.1][(k + row) % 3]), Transform3D(Basis(Vector3.UP, -a + PI / 2.0), HEARTH + Vector3(cos(a) * 0.30, 0.085 + row * 0.17, sin(a) * 0.30)))
	var ash := SphereMesh.new()
	ash.radius = 0.26
	ash.height = 0.16
	_glow(house, ash, Transform3D(Basis(), HEARTH + Vector3(0, 0.40, 0)))
	for k in 5:
		var a := TAU * k / 5.0
		var spud := SphereMesh.new()
		spud.radius = 0.055
		spud.height = 0.09
		var it := MeshInstance3D.new()
		it.mesh = spud
		it.material_override = Palette.toon(Color("a9784c"))
		it.transform = Transform3D(Basis(Vector3.UP, a).scaled(Vector3(1.35, 1, 1)), HEARTH + Vector3(cos(a) * 0.13, 0.495, sin(a) * 0.13))
		it.visibility_range_end = 25.0
		house.add_child(it)
	v._solid(house, Vector3(0.7, 0.55, 0.7), Transform3D(Basis(), HEARTH + Vector3(0, 0.27, 0)))
	v._touch(house, "kiln.potato", Vector3(0.8, 0.5, 0.8), HEARTH + Vector3(0, 0.5, 0))
	# the yard
	var rng := RandomNumberGenerator.new()
	rng.seed = 15
	for k in 8:
		out.append([Palette.cyl_shape(rng.randf_range(0.28, 0.38), 0.40, 0.12, TeaHouse.STONE.darkened(0.12 + 0.05 * (k % 4))), Transform3D(Basis(Vector3.UP, k * 1.3).scaled(Vector3(1.2, 1, 0.9)), _ground(house, STEP - k * 0.11 + 0.28 * (1.0 if k % 2 else -1.0), 5.2 + k * 0.52))])
	var block := _ground(house, BLOCK.x, BLOCK.y)
	out.append([Palette.cyl_shape(0.30, 0.34, 0.52, FireHut.LOG.darkened(0.15)), Transform3D(Basis(), block + Vector3(0, 0.24, 0))])
	TeaHouse._beam(out, block + Vector3(0.02, 0.62, 0.0), block + Vector3(-0.55, 1.05, 0.12), 0.045, 0.045, TeaHouse.PINE)
	TeaHouse._block(out, Vector3(0.10, 0.24, 0.05), IRON, Transform3D(Basis(Vector3.BACK, 0.65), block + Vector3(0.02, 0.58, 0.0)))
	v._solid(house, Vector3(0.7, 0.6, 0.7), Transform3D(Basis(), block + Vector3(0, 0.25, 0)))
	var cart := _ground(house, CART.x, CART.y)                                   # a handcart, loaded
	for k in 5:
		TeaHouse._put(out, Vector3(1.25, 0.04, 0.155), TeaHouse.PINE.darkened(0.06 * (k % 3)), cart + Vector3(0.05, 0.50, (k - 2) * 0.16))
	for s: float in [-1.0, 1.0]:
		TeaHouse._put(out, Vector3(1.25, 0.26, 0.04), TeaHouse.OAK, cart + Vector3(0.05, 0.64, s * 0.42))
		TeaHouse._beam(out, cart + Vector3(-0.55, 0.52, s * 0.34), cart + Vector3(-1.28, 0.62, s * 0.30), 0.05, 0.05, TeaHouse.OAK)
		TeaHouse._put(out, Vector3(0.05, 0.48, 0.05), TeaHouse.OAK, cart + Vector3(-0.50, 0.24, s * 0.34))
		_wheel(out, cart + Vector3(0.32, 0.36, s * 0.50))
	TeaHouse._put(out, Vector3(0.04, 0.26, 0.86), TeaHouse.OAK, cart + Vector3(0.66, 0.64, 0))
	TeaHouse._put(out, Vector3(0.05, 0.05, 0.98), IRON, cart + Vector3(0.32, 0.36, 0))
	for x: float in [-0.32, 0.08, 0.44]:
		_coal(out, cart + Vector3(x, 0.58, 0), 0.34, 26, int(x * 50.0) + 60)
	v._solid(house, Vector3(1.9, 0.9, 1.1), Transform3D(Basis(), cart + Vector3(-0.2, 0.45, 0)))
	var seat := _ground(house, BENCH.x, BENCH.y)                                 # a stone bench, that looks out over it all
	for x: float in [-0.75, 0.75]:
		TeaHouse._put(out, Vector3(0.30, 0.46, 0.40), TeaHouse.STONE.darkened(0.16), seat + Vector3(x, 0.17, 0))
	TeaHouse._put(out, Vector3(2.1, 0.10, 0.50), TeaHouse.STONE.darkened(0.04), seat + Vector3(0, 0.45, 0))
	var bench := StaticBody3D.new()
	bench.position = seat
	bench.set_meta("seat", [Vector3(0, 0, 0.12), 0.0, Vector3(0, 0.56, 0.02)])
	var box := CollisionShape3D.new()
	box.shape = BoxShape3D.new()
	box.shape.size = Vector3(2.1, 0.50, 0.46)
	box.position.y = 0.25
	bench.add_child(box)
	house.add_child(bench)
	var bowl := _ground(house, BOWL.x, BOWL.y)                                   # and a bowl of embers beside it
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		FireHut._log(out, bowl + Vector3(cos(a) * 0.34, -0.08, sin(a) * 0.34), bowl + Vector3(cos(a) * 0.22, 0.52, sin(a) * 0.22), 0.022, IRON)
	out.append([Palette.cyl_shape(0.36, 0.20, 0.17, IRON), Transform3D(Basis(), bowl + Vector3(0, 0.55, 0))])
	var coals := SphereMesh.new()
	coals.radius = 0.32
	coals.height = 0.22
	_glow(house, coals, Transform3D(Basis(), bowl + Vector3(0, 0.62, 0)))
	v._solid(house, Vector3(0.6, 0.7, 0.6), Transform3D(Basis(), bowl + Vector3(0, 0.35, 0)))
	house.add_child(v._joined(out))
	house.add_child(MushroomHouse.glim(bowl + Vector3(0, 1.0, 0), 6.5, 0.9))


static func _wheel(out: Array, at: Vector3) -> void:
	for k in 12:
		var a := TAU * k / 12.0
		TeaHouse._block(out, Vector3(0.20, 0.055, 0.06), TeaHouse.OAK, Transform3D(Basis(Vector3.BACK, a + PI / 2.0), at + Vector3(cos(a), sin(a), 0) * 0.34))
		if k % 2:
			TeaHouse._beam(out, at, at + Vector3(cos(a), sin(a), 0) * 0.32, 0.035, 0.035, TeaHouse.PINE.darkened(0.1))


static func _ground(house: Node3D, x: float, z: float) -> Vector3:
	return GatheringView._ground(house, x, z)


## The fire in the dome: cracks that breathe, and an iron door that opens for a look and falls shut again.
class Kiln extends Node3D:
	const TAKES := 8.0
	var main: Node
	var _t := -1.0
	var _door := Node3D.new()
	var _light: OmniLight3D
	var _flame: Node3D
	var _sparks: CPUParticles3D

	func _ready() -> void:
		var slit := BoxMesh.new()
		slit.size = Vector3(0.15, 0.10, 0.10)
		for ring: Array in [[0.42, 9], [1.28, 8], [2.05, 6]]:
			for k in ring[1]:
				var a: float = TAU * (k + 0.5) / ring[1]
				var r := CoalKiln._round(ring[0])
				if cos(a) > 0.0 and absf(sin(a) * r) < 0.85 and ring[0] < 1.6:
					continue
				var lean := atan2(CoalKiln._round(ring[0] - 0.08) - CoalKiln._round(ring[0] + 0.08), 0.16)
				CoalKiln._glow(self, slit, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -lean), Vector3(sin(a) * r, ring[0], cos(a) * r) + Basis(Vector3.UP, a) * Vector3(0, 0, 0.062)), 80.0)
		var bed := SphereMesh.new()
		bed.radius = 1.0
		bed.height = 0.5
		CoalKiln._glow(self, bed, Transform3D(Basis(), Vector3(0, 0.10, 0.5)), 30.0)
		var logs := []
		for k in 5:
			FireHut._log(logs, Vector3(-0.42 + k * 0.16, 0.34 + 0.05 * (k % 2), 0.2), Vector3(-0.30 + k * 0.14, 0.40, 1.15), 0.075, CoalKiln.BLACK)
		add_child(GatheringView._joined(logs))
		_flame = Flame.lit(0.75, 0.7, Vector3(0, 0.38, 0.75))
		_flame.visible = false
		add_child(_flame)
		_door.position = Vector3(-0.54, 0.02, 2.06)
		add_child(_door)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var line := [Vector2(0, 0), Vector2(1.08, 0), Vector2(1.08, 0.80)]           # an arch, cut out of plate
		for k in range(1, 12):
			line.append(Vector2(0.54 + 0.54 * cos(PI * k / 12.0), 0.80 + 0.58 * sin(PI * k / 12.0)))
		line.append(Vector2(0, 0.80))
		var dye := Palette._tone(CoalKiln.IRON, 2)
		var mid := Vector3(0.54, 0.6, 0)
		for k in line.size():
			var a: Vector2 = line[k]
			var b: Vector2 = line[(k + 1) % line.size()]
			for face: float in [-1.0, 1.0]:
				var z := Vector3(0, 0, face * 0.03)
				Palette._facet(st, [mid + z, Vector3(a.x, a.y, 0) + z, Vector3(b.x, b.y, 0) + z], [Vector3(0, 0, face), Vector3(0, 0, face), Vector3(0, 0, face)], [Vector2(0.5, 0.6), a, b], dye)
			var n := Vector3(b.y - a.y, a.x - b.x, 0).normalized()
			TeaHouse._sheet(st, [Vector3(a.x, a.y, -0.03), Vector3(b.x, b.y, -0.03), Vector3(b.x, b.y, 0.03), Vector3(a.x, a.y, 0.03)], n, dye)
		var iron := [[ReedHouse._closed(st), Transform3D()]]
		for y: float in [0.24, 0.80]:
			TeaHouse._put(iron, Vector3(1.02, 0.08, 0.025), CoalKiln.IRON.darkened(0.25), Vector3(0.52, y, 0.042))
			for k in 5:
				TeaHouse._put(iron, Vector3(0.035, 0.035, 0.02), CoalKiln.IRON.lightened(0.18), Vector3(0.12 + k * 0.20, y, 0.062))
		TeaHouse._put(iron, Vector3(0.045, 0.22, 0.045), Color("c08a4a"), Vector3(0.93, 0.54, 0.10))
		for y: float in [0.45, 0.63]:
			TeaHouse._put(iron, Vector3(0.04, 0.04, 0.09), Color("c08a4a"), Vector3(0.93, y, 0.065))
		_door.add_child(GatheringView._joined(iron))
		_light = MushroomHouse.glim(Vector3(0, 0.9, 2.7), 6.0, 0.35)
		_light.light_color = Color("ff8a3c")
		add_child(_light)
		_sparks = CPUParticles3D.new()
		_sparks.position = Vector3(0, 0.7, 1.9)
		_sparks.emitting = false
		_sparks.one_shot = true
		_sparks.amount = 46
		_sparks.lifetime = 2.8
		_sparks.explosiveness = 0.55
		_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_sparks.emission_box_extents = Vector3(0.35, 0.35, 0.05)
		_sparks.direction = Vector3(0, 1.0, 0.45)
		_sparks.spread = 24.0
		_sparks.gravity = Vector3(0.1, 0.35, 0.05)
		_sparks.initial_velocity_min = 0.4
		_sparks.initial_velocity_max = 1.3
		_sparks.scale_amount_min = 0.5
		var one := SphereMesh.new()
		one.radius = 0.011
		one.height = 0.022
		one.radial_segments = 6
		one.rings = 3
		var hot := StandardMaterial3D.new()
		hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hot.albedo_color = Color(2.2, 1.1, 0.35)
		one.material = hot
		_sparks.mesh = one
		var fade := Curve.new()
		fade.add_point(Vector2(0, 1))
		fade.add_point(Vector2(0.6, 0.8))
		fade.add_point(Vector2(1, 0))
		_sparks.scale_amount_curve = fade
		add_child(_sparks)

	func use() -> bool:
		if _t >= 0.0:
			return false
		_t = 0.0
		return true

	func _process(delta: float) -> void:
		if _t < 0.0:
			return
		var was := _t
		_t += delta
		var open := smoothstep(0.0, 1.4, _t) * (1.0 - smoothstep(TAKES - 1.4, TAKES, _t))
		_door.rotation.y = -1.95 * open
		_flame.visible = open > 0.02
		_light.light_energy = 0.35 + 1.5 * open
		if was < 0.5 and _t >= 0.5:
			_sparks.restart()
		if was < TAKES and _t >= TAKES:
			Sound.at("tap", to_global(Vector3(0, 0.8, 2.0)), -9.0, 0.05)
			_t = -1.0


## A stick of charcoal that draws by itself on the pale stone. What was there is rubbed out first.
class Stick extends Node3D:
	const TAKES := 8.0
	const RUB := 1.1
	var now := 0
	var _t := -1.0
	var _sheet: MeshInstance3D
	var _way: Array = []
	var _stick: MeshInstance3D
	static var _chalk: ShaderMaterial

	static func chalk() -> ShaderMaterial:
		if _chalk == null:
			_chalk = ShaderMaterial.new()
			_chalk.shader = Shade.of("
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;
instance uniform float grow = 1.0;
instance uniform float rub = 0.0;
varying vec2 at;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void vertex() { at = VERTEX.xy; }
void fragment() {
	if (UV2.x > grow) discard;
	vec2 g = floor(at * 260.0);
	float grain = hash(g) * 0.65 + hash(floor(at * 90.0)) * 0.35;
	float edge = 1.0 - pow(abs(UV.y * 2.0 - 1.0), 2.0);
	ALBEDO = vec3(0.035, 0.03, 0.04);
	ALPHA = smoothstep(0.12, 0.62, edge * 1.15 - grain * 0.55) * 0.92 * (1.0 - rub);
	ROUGHNESS = 1.0;
}
")
		return _chalk

	func _ready() -> void:
		_sheet = MeshInstance3D.new()
		_sheet.material_override = chalk()
		_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sheet.visibility_range_end = 35.0
		add_child(_sheet)
		var one := []
		FireHut._log(one, Vector3(0, 0, 0), Vector3(0.05, 0.06, 0.13), 0.013, CoalKiln.BLACK)
		_stick = GatheringView._joined(one)
		_stick.visibility_range_end = 35.0
		_stick.material_overlay = Arcane.born()
		_stick.set_instance_shader_parameter("tint", Vector3(Arcane.GOLD.r, Arcane.GOLD.g, Arcane.GOLD.b))
		_stick.set_instance_shader_parameter("light", 0.0)
		add_child(_stick)
		_stick.position = _home()
		_put(0)

	func _home() -> Vector3:
		return Vector3(0.75, -0.665, 0.05)

	func use() -> bool:
		if _t >= 0.0:
			return false
		_t = 0.0
		return true

	func _put(k: int) -> void:
		now = k % 6
		_way = CoalKiln.sketch(now)
		_sheet.mesh = CoalKiln.strokes(_way)
		_sheet.set_instance_shader_parameter("rub", 0.0)

	func _process(delta: float) -> void:
		if _t < 0.0:
			return
		var was := _t
		_t += delta
		_stick.set_instance_shader_parameter("light", 0.45 * smoothstep(0.0, 0.5, _t) * (1.0 - smoothstep(RUB + TAKES, RUB + TAKES + 0.8, _t)))
		if _t < RUB:
			_sheet.set_instance_shader_parameter("rub", smoothstep(0.0, RUB * 0.9, _t))
			_stick.position = _home() + Vector3(0, 0.10, 0.06) * smoothstep(0.3, RUB, _t)
			return
		if was < RUB:
			_put(now + 1)
		var k := clampf((_t - RUB) / TAKES, 0.0, 1.0)
		_sheet.set_instance_shader_parameter("grow", k)
		var pen := CoalKiln.pen(_way, k)
		var off := smoothstep(RUB, RUB + 0.4, _t) * (1.0 - smoothstep(RUB + TAKES, RUB + TAKES + 1.0, _t))
		_stick.position = (_home() + Vector3(0, 0.10, 0.06) * (1.0 - smoothstep(RUB + TAKES, RUB + TAKES + 1.0, _t))).lerp(Vector3(pen.x, pen.y, 0.004), off)
		if _t > RUB + TAKES + 1.0:
			_stick.position = _home()
			_t = -1.0


# ---- the drawings ----

static func _arc(x: float, y: float, rx: float, ry: float, from: float, till: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var many := maxi(int(absf(till - from) * 5.0 * sqrt(maxf(rx, ry) / 0.12)), 6)
	for k in many + 1:
		var a := lerpf(from, till, k / float(many))
		out.append(Vector2(x + cos(a) * rx, y + sin(a) * ry))
	return out


static func _path(points: Array) -> PackedVector2Array:
	var line := Curve2D.new()
	for k in points.size():
		var before: Vector2 = points[maxi(k - 1, 0)]
		var after: Vector2 = points[mini(k + 1, points.size() - 1)]
		line.add_point(points[k], (before - after) / 6.0, (after - before) / 6.0)
	line.bake_interval = 0.02
	return line.get_baked_points()


static func sketch(k: int) -> Array:
	var v := func(x: float, y: float) -> Vector2: return Vector2(x, y)
	match k:
		0:  # a cat, asleep on a cushion
			return [_arc(0, -0.42, 0.62, 0.10, PI, TAU), _arc(0, -0.40, 0.62, 0.10, 0, PI), _path([v.call(-0.42, -0.30), v.call(-0.40, -0.02), v.call(-0.12, 0.16), v.call(0.22, 0.10), v.call(0.44, -0.12), v.call(0.42, -0.31)]),
				_arc(-0.32, -0.12, 0.20, 0.17, 0, TAU), PackedVector2Array([v.call(-0.49, -0.03), v.call(-0.50, 0.17), v.call(-0.37, 0.05)]), PackedVector2Array([v.call(-0.28, 0.05), v.call(-0.17, 0.17), v.call(-0.15, -0.03)]),
				_arc(-0.39, -0.12, 0.04, 0.03, PI, TAU), _arc(-0.25, -0.12, 0.04, 0.03, PI, TAU), _arc(-0.34, -0.19, 0.02, 0.02, PI, TAU), _arc(-0.30, -0.19, 0.02, 0.02, PI, TAU),
				_path([v.call(0.42, -0.30), v.call(0.20, -0.36), v.call(-0.02, -0.30), v.call(-0.04, -0.22), v.call(0.06, -0.20)]), _path([v.call(-0.44, -0.16), v.call(-0.60, -0.13)]), _path([v.call(-0.44, -0.19), v.call(-0.60, -0.20)]), _path([v.call(-0.20, -0.16), v.call(-0.04, -0.13)])]
		1:  # roofs, and the moon over them
			var out := [_arc(0.55, 0.36, 0.15, 0.15, 0.6, 5.4), _arc(0.62, 0.38, 0.12, 0.13, 1.1, 4.9)]
			for house: Array in [[-0.72, 0.30, 0.30], [-0.36, 0.26, 0.52], [0.0, 0.34, 0.36], [0.36, 0.24, 0.44], [0.70, 0.30, 0.26]]:
				var x: float = house[0]
				var w: float = house[1] * 0.5
				var h: float = house[2] - 0.46
				out.append(PackedVector2Array([v.call(x - w, -0.46), v.call(x - w, h), v.call(x - w - 0.04, h - 0.01), v.call(x, h + w * 1.5), v.call(x + w + 0.04, h - 0.01), v.call(x + w, h), v.call(x + w, -0.46)]))
				out.append(PackedVector2Array([v.call(x - 0.04, h - 0.16), v.call(x - 0.04, h - 0.06), v.call(x + 0.04, h - 0.06), v.call(x + 0.04, h - 0.16), v.call(x - 0.04, h - 0.16)]))
			out.append(_path([v.call(-0.96, -0.46), v.call(-0.3, -0.48), v.call(0.4, -0.46), v.call(0.96, -0.48)]))
			return out
		2:  # flowers in a jug
			var out := [PackedVector2Array(_path([v.call(-0.16, -0.12), v.call(-0.24, -0.30), v.call(-0.14, -0.50), v.call(0.14, -0.50), v.call(0.24, -0.30), v.call(0.16, -0.12)])), _arc(0, -0.12, 0.16, 0.035, 0, TAU), _path([v.call(0.19, -0.18), v.call(0.36, -0.20), v.call(0.32, -0.38), v.call(0.20, -0.40)])]
			for bloom: Array in [[-0.42, 0.18, 0.10], [-0.16, 0.36, 0.12], [0.14, 0.26, 0.11], [0.42, 0.34, 0.09], [-0.04, 0.08, 0.09]]:
				var c := Vector2(bloom[0], bloom[1])
				out.append(_path([v.call(c.x * 0.2, -0.12), v.call(c.x * 0.55, c.y * 0.3), Vector2(c.x, c.y - bloom[2])]))
				out.append(_arc(c.x, c.y, bloom[2] * 0.3, bloom[2] * 0.3, 0, TAU))
				for p in 6:
					var a := TAU * p / 6.0
					out.append(_arc(c.x + cos(a) * bloom[2] * 0.68, c.y + sin(a) * bloom[2] * 0.68, bloom[2] * 0.36, bloom[2] * 0.36, a - 2.0, a + 2.0))
			return out
		3:  # a hat, with stars round it
			var out := [_arc(0, -0.28, 0.66, 0.13, 0, TAU), _path([v.call(-0.30, -0.22), v.call(-0.20, 0.06), v.call(-0.06, 0.32), v.call(0.18, 0.44), v.call(0.36, 0.34)]), _path([v.call(0.36, 0.34), v.call(0.20, 0.28), v.call(0.20, 0.06), v.call(0.30, -0.22)]), _arc(0, -0.22, 0.30, 0.06, PI, TAU), _arc(0, -0.13, 0.275, 0.06, PI, TAU)]
			for star: Array in [[-0.68, 0.22, 0.10], [0.70, 0.12, 0.08], [-0.44, 0.40, 0.06], [0.62, 0.42, 0.06]]:
				var one := PackedVector2Array()
				for p in 11:
					one.append(Vector2(star[0], star[1]) + Vector2.from_angle(PI / 2.0 + TAU * p / 10.0) * (star[2] if p % 2 == 0 else star[2] * 0.42))
				out.append(one)
			return out
		4:  # a cup of tea
			return [_arc(0, 0.02, 0.36, 0.07, 0, TAU), _path([v.call(-0.36, 0.02), v.call(-0.33, -0.20), v.call(-0.16, -0.36), v.call(0.16, -0.36), v.call(0.33, -0.20), v.call(0.36, 0.02)]), _path([v.call(0.35, -0.04), v.call(0.54, -0.02), v.call(0.52, -0.20), v.call(0.30, -0.24)]), _arc(0, -0.40, 0.56, 0.08, PI * 0.9, PI * 2.1), _arc(0, -0.38, 0.56, 0.06, 0.4, PI - 0.4),
				_path([v.call(-0.14, 0.12), v.call(-0.20, 0.22), v.call(-0.10, 0.32), v.call(-0.16, 0.46)]), _path([v.call(0.02, 0.12), v.call(-0.04, 0.24), v.call(0.06, 0.34), v.call(0.0, 0.50)]), _path([v.call(0.17, 0.12), v.call(0.11, 0.22), v.call(0.21, 0.32), v.call(0.15, 0.44)])]
	# an island in the sky, with a tree on it
	return [_arc(0, -0.02, 0.60, 0.08, 0, TAU), PackedVector2Array([v.call(-0.60, -0.03), v.call(-0.44, -0.20), v.call(-0.30, -0.22), v.call(-0.16, -0.42), v.call(-0.02, -0.50), v.call(0.10, -0.34), v.call(0.26, -0.30), v.call(0.40, -0.16), v.call(0.60, -0.03)]), _path([v.call(-0.16, -0.02), v.call(-0.12, 0.10), v.call(-0.16, 0.20)]), _path([v.call(-0.06, -0.02), v.call(-0.08, 0.10), v.call(-0.02, 0.20)]),
		_arc(-0.26, 0.26, 0.13, 0.11, 1.0, 5.4), _arc(-0.12, 0.38, 0.15, 0.12, -0.2, 3.4), _arc(0.05, 0.27, 0.13, 0.11, -2.2, 2.0), PackedVector2Array([v.call(0.22, 0.0), v.call(0.22, 0.12), v.call(0.32, 0.22), v.call(0.42, 0.12), v.call(0.42, 0.0)]),
		_path([v.call(-0.92, -0.26), v.call(-0.82, -0.18), v.call(-0.72, -0.24), v.call(-0.62, -0.20), v.call(-0.54, -0.28)]), _path([v.call(0.56, -0.34), v.call(0.66, -0.26), v.call(0.78, -0.32), v.call(0.90, -0.27)]), _path([v.call(0.56, 0.36), v.call(0.62, 0.41), v.call(0.66, 0.36), v.call(0.70, 0.41), v.call(0.76, 0.36)])]


static func _long(way_: Array) -> float:
	var sum := 0.0
	for line: PackedVector2Array in way_:
		for k in line.size() - 1:
			sum += line[k].distance_to(line[k + 1])
	return sum


## Where the charcoal is, so far along.
static func pen(way_: Array, t: float) -> Vector2:
	var left := t * _long(way_)
	for line: PackedVector2Array in way_:
		for k in line.size() - 1:
			var one := line[k].distance_to(line[k + 1])
			if left <= one:
				return line[k].lerp(line[k + 1], left / maxf(one, 0.0001))
			left -= one
	return way_[-1][-1]


static func strokes(way_: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var total := _long(way_)
	var sum := 0.0
	for line: PackedVector2Array in way_:
		var last := Vector2.ZERO
		for k in line.size() - 1:
			var a := line[k]
			var b := line[k + 1]
			var one := a.distance_to(b)
			if one < 0.0001:
				continue
			var side := (b - a).orthogonal().normalized()
			var next := ((b - a).normalized() + (line[mini(k + 2, line.size() - 1)] - b).normalized()).orthogonal().normalized()
			if next.dot(side) < 0.7:
				next = side
			if last == Vector2.ZERO:
				last = side
			var w0 := 0.013 + 0.003 * sin(sum * 9.0)
			var w1 := 0.013 + 0.003 * sin((sum + one) * 9.0)
			var p := [a - last * w0, a + last * w0, b + next * w1, b - next * w1]
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3.BACK)
				st.set_uv(Vector2(0, 0.0 if i in [0, 3] else 1.0))
				st.set_uv2(Vector2((sum + (one if i > 1 else 0.0)) / total, 0))
				st.add_vertex(Vector3(p[i].x, p[i].y, 0.004))
			last = next if next != side else Vector2.ZERO
			sum += one
	return st.commit()


# ---- who's there, and how they walk ----

static func spots(house: Node3D, _sea: float) -> Dictionary:
	var g := house.global_transform
	var out := func(x: float, z: float, way_: Vector3, what: String) -> Array: return [g * _ground(house, x, z), g.basis * way_, what]
	var on := func(x: float, z: float, way_: Vector3, what: String) -> Array: return [g * Vector3(x, 0, z), g.basis * way_, what]
	return {
		"keep": [on.call(-1.1, 2.4, Vector3(-0.3, 0, -1), "idle"), on.call(-2.5, 2.6, Vector3(-1, 0, 0.1), "kneel"), on.call(0.9, -1.6, Vector3(1, 0, -0.5), "idle"), on.call(1.7, 2.2, Vector3(0, 0, 1), "idle")],
		"wood": [out.call(3.1, 6.4, Vector3(1, 0, 0), "idle"), on.call(2.8, 0.2, Vector3(1, 0, 0), "idle"), out.call(-4.7, 7.6, Vector3(0, 0, -1), "idle"), out.call(4.0, 5.4, Vector3(0, 0, 1), "kneel")],
		"rest": [out.call(-0.1, BENCH.y + 0.02, Vector3.BACK, "sit"), out.call(0.9, BENCH.y + 0.02, Vector3.BACK, "sit")],
	}


static func clear(p: Vector3, open: bool) -> bool:
	return absf(p.x) < 5.8 and p.z > -4.4 and p.z < 5.6 or open and absf(p.x) < 6.8 and p.z > 3.0 and p.z < 11.5


static func way(p: Vector2, t: Vector2) -> Vector2:
	return Gathering.around("kiln", p, t, THINGS, TURNS)
