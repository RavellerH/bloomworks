class_name PeakSights
extends Node3D
## The smaller places on Frostpeak: the shrine on the summit, the ruined watchtower one can climb, the hot springs
## and the old crystal mine. Frostpeak keeps what moves in them: the beacon and the steam.

const STONES := [Color("b9b3c4"), Color("aea7ba"), Color("c5bfcd"), Color("a49eb1"), Color("bcb4c2")]
const CREAMS := [Color("d9cfbc"), Color("cfc4b0"), Color("e2d9c8"), Color("c8bca8")]
const SNOW := Color("f2f6fc")
const OAK := [Color("6b4a36"), Color("7a5640"), Color("5f4231")]
const IRON := Color("3a3740")
const FLAGS := [Color("c9607e"), Color("5f93b8"), Color("d8a94a"), Color("6f9a5e"), Color("8f79b8")]
const POOLS := [[Vector2(-4.2, -1.5), 2.8], [Vector2(0.0, 1.5), 2.4], [Vector2(4.2, -1.5), 2.0]]

static var watch: RoundTower

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 77
	_shrine(_site("shrine"))
	_watchtower(_site("watchtower"))
	_springs(_site("springs"))
	_mine(_site("mine"))


func _site(id: String) -> Node3D:
	var s: Array = Island.PEAK_SITES[id]
	var root := Node3D.new()
	root.position = Vector3(s[0].x, s[2], s[0].y)
	add_child(root)
	return root


func _low(root: Node3D, x: float, z: float) -> float:
	return Island.height(root.position.x + x, root.position.z + z) - root.position.y


func _wall(root: Node3D, shape: Shape3D, at: Transform3D, layer := 1) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	var it := CollisionShape3D.new()
	it.shape = shape
	it.transform = at
	body.add_child(it)
	root.add_child(body)


func _block(root: Node3D, size: Vector3, at: Transform3D, layer := 1) -> void:
	var box := BoxShape3D.new()
	box.size = size
	_wall(root, box, at, layer)


func _tube(root: Node3D, r: float, high: float, at: Vector3, layer := 1) -> void:
	var tube := CylinderShape3D.new()
	tube.radius = r
	tube.height = high
	_wall(root, tube, Transform3D(Basis(), at), layer)


## Boulders, each [where, how large], with snow lying on them.
func _rocks(root: Node3D, all: Array, dye := Color("a49cb0"), snowy := 0.62, rings := 7) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var snow := TownStone.Faces.new()
	for one: Array in all:
		var cut := Rock.cuts(_rng.randi() % 1000, 12)
		var xf := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU) * Basis.from_scale(one[1]), one[0])
		Rock.add(st, xf, cut, dye.darkened(_rng.randf() * 0.16), rings)
		if snowy >= 1.0:
			continue
		var sides := 16
		for i in 6:
			for k in sides:
				var p := []
				var far := 0.0
				for q: Array in [[i, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]:
					var b: float = q[0] * PI / 16.0
					var a: float = q[1] * TAU / sides
					var way := Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a))
					far = maxf(far, b + 0.22 * sin(a * 3.0 + one[0].x * 5.0))
					p.append(xf * (way * (Rock.reach(cut, way) + 0.03 + 0.07 * cos(b))))
				if far < 1.15 - snowy * 0.4:
					var n := (p[2] - p[0] as Vector3).cross(p[1] - p[3]).normalized()
					n = -n if n.y < 0.0 else n
					snow.quad(p[0], p[1], p[2], p[3], n.lerp(Vector3.UP, 0.5).normalized(), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, SNOW, true)
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Rock.paint(0.4, 1.3, 0.45)
	root.add_child(mi)
	snow.put(root)


## A snowdrift on something flat.
func _drift(root: Node3D, at: Vector3, r: Vector2, high: float) -> void:
	var snow := TownStone.Faces.new()
	var luck := _rng.randf() * 9.0
	var on := func(ring: int, k: int) -> Vector3:                            # thin at its rim, which runs in and out
		var a := TAU * k / 28.0
		var far: float = [0.0, 0.42, 0.74, 0.92, 1.0][ring] * (1.0 + 0.20 * sin(a * 2.0 + luck) + 0.13 * sin(a * 5.0 + luck * 3.0) + 0.05 * sin(a * 11.0 + luck))
		return at + Vector3(sin(a) * r.x * far, high * [1.0, 0.84, 0.50, 0.20, -0.02][ring], cos(a) * r.y * far)
	for ring in 4:
		for k in 28:
			var p := [on.call(ring, k), on.call(ring, k + 1), on.call(ring + 1, k + 1), on.call(ring + 1, k)]
			var out := (p[2] + p[3] - at * 2.0 as Vector3).slide(Vector3.UP).normalized()
			snow.quad(p[0], p[1], p[2], p[3], (Vector3.UP + out * 0.18 * ring).normalized(), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, SNOW.lerp(Color("cfdcf0"), 0.10 * ring), true)
	snow.put(root)


func _oak() -> Color:
	return OAK[_rng.randi() % 3]


# ---- the shrine on the summit ----

func _shrine(root: Node3D) -> void:
	const TOP := 0.6
	const TURN := PI / 8.0
	TownStone.drum(root, Vector3.ZERO, 7.55, 7.05, -3.6, TOP - 0.22, 0.46, STONES, 8, TURN, 31)
	var core := Palette.cyl(7.0, 7.5, 4.0, STONES[3].darkened(0.2), Vector3(0, TOP - 2.24, 0), false, 8)
	core.rotation.y = TURN
	root.add_child(core)
	var hull := CylinderShape3D.new()
	hull.radius = 6.95
	hull.height = 4.4
	_wall(root, hull, Transform3D(Basis(), Vector3(0, TOP - 2.2, 0)))
	var parts := []
	for k in 8:                                                              # the edge of the floor
		var a := TURN + TAU * (k + 0.5) / 8.0
		var out := Vector3(sin(a), 0, cos(a))
		var wide := 2.0 * 7.15 * sin(PI / 8.0)
		for q in 4:
			CottageKit._put(parts, Vector3(wide / 4.0 - 0.02, 0.24, 0.75), CREAMS[(k + q) % 4], out * (7.15 * cos(PI / 8.0) - 0.28) + Vector3(cos(a), 0, -sin(a)) * ((q + 0.5) / 4.0 - 0.5) * wide + Vector3(0, TOP - 0.12, 0), Basis(Vector3.UP, a))
	for ring in range(1, 7):                                                 # flags in rings
		var r := ring * 0.98 - 0.25
		var many := maxi(6, roundi(TAU * r / 1.1))
		for k in many:
			var a := TAU * (k + 0.5 * (ring % 2)) / many
			CottageKit._put(parts, Vector3(snappedf(TAU * r / many + (0.30 if ring < 3 else 0.02), 0.05), 0.14, 0.95), STONES[_rng.randi() % 5].darkened(_rng.randf() * 0.08), Vector3(sin(a) * r, TOP - 0.10 + _rng.randf_range(-0.008, 0.008) + 0.0007 * k, cos(a) * r), Basis(Vector3.UP, a))
	for side in 2:                                                           # steps, on the south and the north
		for q in 4:
			var z := 6.95 + q * 0.42
			for k in 3:
				CottageKit._put(parts, Vector3(1.05, 0.6, 0.62), CREAMS[(q + k) % 4].darkened(0.05), Vector3((k - 1) * 1.06, TOP - 0.42 - q * 0.22, z if side == 0 else -z))
		var ramp := Basis(Vector3.RIGHT, atan2(0.88, 1.9) * (1.0 if side == 0 else -1.0))
		_block(root, Vector3(3.2, 0.2, 2.3), Transform3D(ramp, Vector3(0, TOP - 0.52, 7.75 if side == 0 else -7.75)))
	CottageKit._join(root, parts)
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		var at := Vector3(sin(a), 0, cos(a)) * 4.6 + Vector3(0, TOP, 0)
		var dye: Color = CREAMS[i % 4]
		TownStone.put(root, TownStone.turned([[0.86, 0.0], [0.86, 0.20], [0.74, 0.24], [0.72, 0.30], [0.76, 0.38], [0.70, 0.46], [0.56, 0.52]], dye.darkened(0.06), 24), Transform3D(Basis(), at))
		for q in 5:                                                          # the shaft, of five drums
			var y := 0.52 + q * 0.95
			var r := 0.53 - q * 0.018
			TownStone.put(root, TownStone.turned([[r - 0.03, 0.0], [r, 0.03], [r - 0.012, 0.91], [r - 0.045, 0.95]], CREAMS[(i + q * 3) % 4], 24), Transform3D(Basis(Vector3.UP, q + i), at + Vector3(0, y, 0)))
		TownStone.put(root, TownStone.turned([[0.44, 0.0], [0.52, 0.05], [0.48, 0.12], [0.54, 0.24], [0.78, 0.46], [0.84, 0.50], [0.84, 0.62]], dye, 24), Transform3D(Basis(), at + Vector3(0, 5.27, 0)))
		_tube(root, 0.6, 6.0, at + Vector3(0, 3.0, 0))
	var ring := []
	for k in 24:                                                             # what they carry
		var a := TAU * k / 24.0
		var way := Basis(Vector3.UP, a)
		CottageKit._put(ring, Vector3(1.26, 0.62, 0.95), CREAMS[k % 4], Vector3(sin(a) * 4.65, TOP + 6.20, cos(a) * 4.65), way)
		CottageKit._put(ring, Vector3(1.42, 0.20, 1.25), CREAMS[(k + 1) % 4].lightened(0.05), Vector3(sin(a) * 4.85, TOP + 6.61, cos(a) * 4.85), way)
		CottageKit._put(ring, Vector3(0.22, 0.20, 0.24), STONES[1], Vector3(sin(a + 0.13) * 5.25, TOP + 6.40, cos(a + 0.13) * 5.25), way)
	CottageKit._join(root, ring)
	var over := []                                                           # rafters, and boards laid round on them
	for k in 12:
		var a := TAU * k / 12.0
		CottageKit._put(over, Vector3(0.24, 0.30, 4.3), OAK[k % 3], Vector3(sin(a) * 2.25, TOP + 6.42, cos(a) * 2.25), Basis(Vector3.UP, a))
	for r in 9:
		for k in 24:
			var a := TAU * (k + 0.5) / 24.0
			var far := 0.32 + r * 0.50
			CottageKit._put(over, Vector3(snappedf(TAU * far / 24.0 + 0.03, 0.01), 0.06, 0.49), Color("8a6a50").darkened(0.05 * ((r + k) % 3)), Vector3(sin(a) * far, TOP + 6.60, cos(a) * far), Basis(Vector3.UP, a))
	CottageKit._join(root, over)
	TownStone.put(root, TownStone.turned([[0.0, -0.42], [0.10, -0.38], [0.20, -0.24], [0.46, -0.10], [0.50, 0.0], [0.50, 0.3]], Color("c9a24a"), 20, 0, 0.0, 2), Transform3D(Basis(), Vector3(0, TOP + 6.30, 0)))
	TownStone.spire(root, Vector3(0, TOP + 6.70, 0), 5.95, 4.6, 12, TownStone.BLUES, 0.0, 0.42)
	TownStone.put(root, TownStone.turned([[0.40, -0.1], [0.42, 0.10], [0.16, 0.26], [0.12, 0.55], [0.26, 0.76], [0.26, 0.90], [0.08, 1.10], [0.05, 1.7], [0.0, 2.1]], Color("c9a24a"), 16, 0, 0.0, 2), Transform3D(Basis(), Vector3(0, TOP + 11.05, 0)))
	# a bowl for the light that hangs there
	TownStone.put(root, TownStone.turned([[0.75, 0.0], [0.75, 0.16], [0.42, 0.24], [0.34, 0.50], [0.62, 0.78], [1.02, 0.94], [1.06, 1.04], [0.94, 1.04], [0.55, 0.88], [0.0, 0.84]], STONES[2], 28), Transform3D(Basis(), Vector3(0, TOP, 0)))
	_tube(root, 0.9, 1.0, Vector3(0, TOP + 0.5, 0))
	for k in 5:
		var a := 0.8 + k * 1.3
		_drift(root, Vector3(sin(a) * 6.1, TOP - 0.03, cos(a) * 6.1), Vector2(0.9 + 0.2 * (k % 3), 0.7), 0.16)
	var cairn := Vector3(9.8, 0, 3.0)
	var pile := []
	var y := _low(root, cairn.x, cairn.z) + 0.1
	for k in 7:
		var r := 1.0 - k * 0.12
		pile.append([Vector3(cairn.x + _rng.randf_range(-0.07, 0.07), y + r * 0.26, cairn.z + _rng.randf_range(-0.07, 0.07)), Vector3(r * 1.1, r * 0.34, r)])
		y += r * 0.56
	_rocks(root, pile, Color("aaa3b6"), 1.0)
	_tube(root, 0.9, 2.2, cairn + Vector3(0, _low(root, cairn.x, cairn.z) + 1.1, 0))
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		var pole := Vector3(cos(a) * 12.5, 0, sin(a) * 12.5)
		pole.y = _low(root, pole.x, pole.z)
		var wood := []
		CottageKit._beam(wood, pole - Vector3(0, 0.5, 0), pole + Vector3(0, 5.1, 0), 0.17, 0.17, OAK[i % 3])
		CottageKit._put(wood, Vector3(0.24, 0.10, 0.24), IRON, pole + Vector3(0, 4.75, 0))
		CottageKit._join(root, wood)
		_rocks(root, [[pole + Vector3(0.24, 0.05, 0.1), Vector3(0.36, 0.26, 0.3)], [pole + Vector3(-0.2, 0.04, -0.2), Vector3(0.3, 0.24, 0.34)], [pole + Vector3(-0.1, 0.02, 0.3), Vector3(0.26, 0.2, 0.26)]])
		_flags(root, Vector3(cos(a) * 5.4, TOP + 6.45, sin(a) * 5.4), pole + Vector3(0, 4.85, 0), 1.3, 15)


## Small cloths on a string, each folded over it and worn at its foot.
func _flags(root: Node3D, a: Vector3, b: Vector3, sag: float, many: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	var at := func(t: float) -> Vector3: return a.lerp(b, t) - Vector3(0, sin(t * PI) * sag, 0)
	for k in 24:
		TownKit.tube(st, at.call(k / 24.0), at.call((k + 1) / 24.0), 0.016, 0.016, Color("5b4f47"), 5)
	var cloths := TownStone.Faces.new()
	var side := (b - a).cross(Vector3.UP).normalized()
	for i in many:
		var dye := Palette._tone(FLAGS[i % 5].lerp(Color("e8ddcc"), _rng.randf_range(0.0, 0.22)), 4)
		var blow := _rng.randf_range(0.06, 0.24)
		var t0 := (i + 0.14) / many
		var t1 := (i + 0.86) / many
		for row in 4:
			for face: float in [-1.0, 1.0]:
				var p := []
				for q: Array in [[t0, row], [t1, row], [t1, row + 1], [t0, row + 1]]:
					var down: float = q[1] / 4.0
					p.append(at.call(q[0]) + Vector3(0, -down * 0.62, 0) + side * (blow * down * down + 0.03 * sin(down * 5.0 + i + q[0] * 90.0) + face * 0.004))
				var u := Vector2(i * 0.7, row * 0.16)
				cloths.quad(p[0], p[1], p[2], p[3], (side * face + Vector3(0, 0.2, 0)).normalized(), u, u + Vector2(0.5, 0), u + Vector2(0.5, 0.16), u + Vector2(0, 0.16), dye, true)
	cloths.put(root)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = TownGrowth._material(TownKit.PAINT)
	mi.visibility_range_end = 140.0
	root.add_child(mi)


# ---- the watchtower ----

static func tower() -> RoundTower:
	if watch:
		return watch
	var t := RoundTower.new()
	t.front = 0.0
	t.outline = [[-4.0, 4.0], [0.0, 3.8], [10.2, 3.5]]
	t.base = -4.0
	t.foot = -3.2
	t.room = 2.9
	t.well = 1.5
	t.floors = [0.05, 4.65, 9.25]
	t.flights = [[35.0, 245.0], [265.0, 475.0]]
	t.doors = [[0.0, 0.66, 0.0, 2.1]]
	t.windows = [[90.0, 3.3, 0.5, 1.0], [180.0, 6.4, 0.55, 1.1], [320.0, 8.0, 0.5, 1.0]]
	t.blind = [[270.0, 2.6, 0.45, 0.9]]
	t.plaster = Color("cdbfa9")
	t.rings = [[-0.3, 0.0, 0.14], [4.45, 4.65, 0.10], [9.05, 9.25, 0.12]]
	t.roofed = false
	t.luck = 41
	watch = t
	return t


func _watchtower(root: Node3D) -> void:
	var t := tower()
	root.add_child(t.build())
	TownStone.round_lining(root, t.room, t.floors[2], 10.2, t.spot, [], [], t.dyes, 63)
	var high := func(a: float) -> float: return 10.2 + maxf(0.0, 2.9 * sin(deg_to_rad(a - 40.0)) + 0.5 * sin(deg_to_rad(a * 5.0)))
	var parts := []
	var row := 0
	while 10.2 + row * 0.42 < 13.6:                                          # what's left of its head: more on one side
		var y := 10.2 + row * 0.42
		for k in 26:
			var a := 360.0 * (k + 0.5 * (row % 2)) / 26.0
			if high.call(a) > y + 0.2:
				CottageKit._put(parts, Vector3(0.80, 0.41, 0.58), TownStone.SANDS[_rng.randi() % 6], t.spot(a, 3.21, y + 0.21) + Vector3(_rng.randf_range(-0.015, 0.015), 0, 0), Basis(Vector3.UP, t.turn(a)))
				if high.call(a) < y + 0.62:
					_drift(root, t.spot(a, 3.21, y + 0.41), Vector2(0.36, 0.32), 0.10)
					_block(root, Vector3(0.82, y + 0.42 - 10.2, 0.6), Transform3D(Basis(Vector3.UP, t.turn(a)), t.spot(a, 3.21, (y + 0.42 + 10.2) / 2.0)))
		row += 1
	CottageKit._join(root, parts)
	RoundTower.pennant(root, t.spot(130.0, 2.5, t.floors[2]), 2.0)
	var fallen := []
	for i in 12:
		var a := _rng.randf_range(100.0, 330.0)
		var r := _rng.randf_range(4.8, 9.5)
		var at: Vector3 = t.spot(a, r, 0.0)
		at.y = _low(root, at.x, at.z) + 0.12
		CottageKit._put(fallen, Vector3(0.95, 0.44, 0.62), TownStone.SANDS[i % 6].darkened(0.06), at, Basis.from_euler(Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf() * TAU, _rng.randf_range(-0.4, 0.4))))
	CottageKit._join(root, fallen)
	for k in 4:                                                              # snow that came in from above
		_drift(root, t.spot(k * 97.0 + 150.0, 0.9, t.floors[2]), Vector2(0.7, 0.5), 0.10)
	var things := []
	for k in 2:                                                              # a bench and a brazier for whoever kept watch
		CottageKit._put(things, Vector3(0.10, 0.42, 0.36), OAK[2], t.spot(190.0 + (k * 2 - 1) * 14.0, 2.35, t.floors[2] + 0.21), Basis(Vector3.UP, t.turn(190.0 + (k * 2 - 1) * 14.0)))
	CottageKit._put(things, Vector3(1.6, 0.08, 0.42), OAK[1], t.spot(190.0, 2.42, t.floors[2] + 0.46), Basis(Vector3.UP, t.turn(190.0)))
	CottageKit._join(root, things)
	TownStone.put(root, TownStone.turned([[0.30, 0.0], [0.26, 0.05], [0.08, 0.10], [0.07, 0.62], [0.34, 0.84], [0.38, 0.92], [0.32, 0.92], [0.0, 0.80]], IRON, 18, 0, 0.0, 2), Transform3D(Basis(), t.spot(0.0, 0.0, t.floors[2])))


# ---- the hot springs ----

func _springs(root: Node3D) -> void:
	var water := ShaderMaterial.new()
	water.shader = Shade.of(FishPond.WATER.replace("here = VERTEX;", "here = VERTEX * 1.13;").replace("ALPHA = 0.24", "ALPHA = 0.52"))
	var rocks := []
	for i in 3:
		var at := Vector3(POOLS[i][0].x, 0, POOLS[i][0].y)
		var r: float = POOLS[i][1]
		at.y = _low(root, at.x, at.z)
		var bed := TownStone.turned([[r + 0.45, -0.7], [r + 0.42, 0.34], [r + 0.10, 0.40], [r - 0.10, 0.26], [r - 0.35, 0.10], [r * 0.5, 0.05], [0.0, 0.05]], Color("8f9fa4"), 40)
		TownStone.put(root, bed, Transform3D(Basis(), at))
		_tube(root, r + 0.4, 0.8, at + Vector3(0, -0.22, 0))
		var disc := MeshInstance3D.new()
		var top := CylinderMesh.new()
		top.top_radius = 1.0
		top.bottom_radius = 1.0
		top.height = 0.002
		top.radial_segments = 40
		disc.mesh = top
		disc.scale = Vector3(r + 0.06, 1.0, r + 0.06)
		disc.position = at + Vector3(0, 0.32, 0)
		disc.material_override = water
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(disc)
		var many := roundi(TAU * (r + 0.4) / 0.82)
		for k in many:
			var a := TAU * k / many + _rng.randf_range(-0.08, 0.08)
			var big := _rng.randf_range(0.40, 0.66)
			if k % 4 == 1:
				big *= 0.62
			rocks.append([at + Vector3(cos(a) * (r + 0.46), 0.20 + big * 0.12, sin(a) * (r + 0.46)), Vector3(big * 1.1, big * _rng.randf_range(0.6, 0.85), big)])
		for k in 5:                                                          # stones on the bottom
			var a := k * 2.4 + i
			rocks.append([at + Vector3(cos(a), 0, sin(a)) * r * (0.35 + 0.1 * k) + Vector3(0, 0.10, 0), Vector3(0.28, 0.10, 0.24)])
	_rocks(root, rocks, Color("a79fb0"), 0.9)
	var sign := Vector3(7.5, 0, 3.0)
	sign.y = _low(root, sign.x, sign.z)
	var wood := []
	for s: float in [-0.55, 0.55]:
		CottageKit._beam(wood, sign + Vector3(s, -0.4, 0), sign + Vector3(s, 1.95, 0), 0.12, 0.12, _oak())
	for k in 2:
		CottageKit._put(wood, Vector3(1.42, 0.30, 0.06), Color("a87d56").darkened(0.06 * k), sign + Vector3(0.01 * k, 1.30 + k * 0.32, 0.08))
	for s: float in [-1.0, 1.0]:
		CottageKit._put(wood, Vector3(1.75, 0.05, 0.34), OAK[2], sign + Vector3(0, 2.02, s * 0.13), Basis(Vector3.RIGHT, s * 0.5))
	for k in 3:                                                              # three wisps of steam, carved
		for q in 5:
			CottageKit._put(wood, Vector3(0.045, 0.10, 0.03), Color("e9f3f4"), sign + Vector3((k - 1) * 0.26 + sin(q * 1.4) * 0.045, 1.29 + q * 0.085, 0.125), Basis(Vector3.BACK, -cos(q * 1.4) * 0.5))
	var seat := Vector3(7.9, 0, -0.6)
	seat.y = _low(root, seat.x, seat.z)
	for s: float in [-0.7, 0.7]:
		CottageKit._put(wood, Vector3(0.34, 0.60, 0.14), OAK[2], seat + Vector3(0, 0.12, s))
	for k in 2:
		CottageKit._put(wood, Vector3(0.21, 0.07, 1.9), OAK[k], seat + Vector3(k * 0.22 - 0.11, 0.45, 0))
	for k in 3:                                                              # towels, folded
		CottageKit._put(wood, Vector3(0.30, 0.07, 0.42), [Color("e9dfd2"), Color("c9a0b4"), Color("e9dfd2")][k], seat + Vector3(0, 0.52 + k * 0.072, -0.55), Basis(Vector3.UP, 0.05 * k))
	CottageKit._join(root, wood)
	_block(root, Vector3(0.5, 0.6, 1.9), Transform3D(Basis(), seat + Vector3(0, 0.2, 0)))
	_block(root, Vector3(1.3, 2.0, 0.2), Transform3D(Basis(), sign + Vector3(0, 1.0, 0)))
	TownStone.put(root, TownStone.turned([[0.15, 0.0], [0.19, 0.28], [0.17, 0.28], [0.135, 0.05], [0.0, 0.05]], Color("a87d56"), 14, 0, 0.0, 1), Transform3D(Basis(), seat + Vector3(-0.1, 0.49, 0.5)))


# ---- the crystal mine ----

func _mine(root: Node3D) -> void:
	var door := Vector3(0, _low(root, 0.0, -6.4), -7.0)
	var rocks := []
	for k in 15:                                                             # the mouth in the rock
		var a := lerpf(-0.12, PI + 0.12, k / 14.0)
		rocks.append([door + Vector3(cos(a) * 3.5, sin(a) * 4.0 + 0.3, -0.9 + _rng.randf_range(-0.2, 0.2)), Vector3(_rng.randf_range(1.0, 1.5), _rng.randf_range(0.9, 1.3), 1.3)])
	for k in 9:
		rocks.append([door + Vector3((1.0 if k % 2 else -1.0) * _rng.randf_range(2.9, 4.6), 0.1, _rng.randf_range(0.2, 2.2)), Vector3.ONE * _rng.randf_range(0.3, 0.75)])
	_rocks(root, rocks, Color("9a93a6"), 0.7, 9)
	root.add_child(Palette.box(Vector3(4.6, 4.6, 0.3), Color("0f0d12"), door + Vector3(0, 1.8, -1.9)))
	for s: float in [-1.0, 1.0]:
		root.add_child(Palette.box(Vector3(0.3, 4.6, 2.0), Color("1d1a20"), door + Vector3(s * 2.25, 1.8, -1.0)))
	root.add_child(Palette.box(Vector3(4.6, 0.3, 2.0), Color("1d1a20"), door + Vector3(0, 4.25, -1.0)))
	_block(root, Vector3(9.0, 6.0, 1.2), Transform3D(Basis(), door + Vector3(0, 2.4, -1.4)))
	var wood := []
	for frame in 2:                                                          # two frames, one behind the other
		var z := 0.35 - frame * 1.35
		for s: float in [-1.0, 1.0]:
			CottageKit._beam(wood, door + Vector3(s * 2.12, -0.4, z), door + Vector3(s * 1.86, 3.85, z), 0.42, 0.42, _oak())
			CottageKit._beam(wood, door + Vector3(s * 1.95, 2.75, z), door + Vector3(s * 1.0, 3.85, z), 0.20, 0.24, _oak())
			if frame == 0:
				_block(root, Vector3(0.5, 4.2, 0.5), Transform3D(Basis(), door + Vector3(s * 2.0, 1.9, z)))
		CottageKit._put(wood, Vector3(5.3, 0.46, 0.52), _oak(), door + Vector3(0, 4.05, z), Basis(Vector3.BACK, 0.015))
	for k in 9:                                                              # boards that keep the slope off it
		CottageKit._put(wood, Vector3(0.54, 0.09, 1.9), _oak().darkened(0.05), door + Vector3((k - 4) * 0.56, 4.36 + _rng.randf() * 0.03, -0.2), Basis(Vector3.UP, _rng.randf_range(-0.03, 0.03)))
	CottageKit._put(wood, Vector3(2.3, 0.62, 0.09), Color("a87d56"), door + Vector3(0, 4.72, 0.62), Basis(Vector3.BACK, -0.03))
	for s: float in [-1.0, 1.0]:                                             # two picks, crossed, on the board
		CottageKit._beam(wood, door + Vector3(-s * 0.24, 4.50, 0.70 + s * 0.01), door + Vector3(s * 0.20, 4.93, 0.70 + s * 0.01), 0.045, 0.03, OAK[2])
		CottageKit._put(wood, Vector3(0.34, 0.06, 0.04), IRON, door + Vector3(s * 0.20, 4.93, 0.70 + s * 0.01), Basis(Vector3.BACK, -s * 0.78))
	var rail := func(x: float, z: float) -> Vector3: return Vector3(x, _low(root, x, z) + 0.17, z)
	for k in 20:
		var z := door.z + 0.9 + k * 0.62
		CottageKit._put(wood, Vector3(1.9 + 0.2 * _rng.randf(), 0.14, 0.24), _oak().darkened(0.12), Vector3(0, _low(root, 0, z) + 0.05, z), Basis(Vector3.UP, _rng.randf_range(-0.05, 0.05)))
	for s: float in [-0.6, 0.6]:
		for k in 12:
			var a: Vector3 = rail.call(s, door.z + 0.9 + k * 0.98)
			var b: Vector3 = rail.call(s, door.z + 0.9 + (k + 1) * 0.98)
			CottageKit._put(wood, Vector3(0.07, 0.11, a.distance_to(b) + 0.01), IRON.lightened(0.12), (a + b) / 2.0, Basis(Vector3.RIGHT, -atan2(b.y - a.y, b.z - a.z)))
	var cart := Vector3(0, 0, door.z + 7.0)
	cart.y = _low(root, 0, cart.z) + 0.20
	for s: float in [-1.0, 1.0]:                                             # planks between iron hoops, wider at the top
		for q in 3:
			CottageKit._put(wood, Vector3(0.07, 0.29, 2.0), _oak(), cart + Vector3(s * (0.60 + q * 0.055), 0.62 + q * 0.29, 0), Basis(Vector3.BACK, -s * 0.18))
			CottageKit._put(wood, Vector3(1.24 + q * 0.11, 0.29, 0.07), _oak(), cart + Vector3(0, 0.62 + q * 0.29, s * 0.97))
		for z: float in [-0.70, 0.0, 0.70]:
			CottageKit._put(wood, Vector3(0.03, 0.92, 0.09), IRON, cart + Vector3(s * 0.705, 0.92, z), Basis(Vector3.BACK, -s * 0.18))
		CottageKit._put(wood, Vector3(0.06, 0.07, 2.14), IRON, cart + Vector3(s * 0.80, 1.36, 0))
		CottageKit._put(wood, Vector3(1.66, 0.07, 0.06), IRON, cart + Vector3(0, 1.36, s * 1.03))
	CottageKit._put(wood, Vector3(1.15, 0.12, 2.1), OAK[2], cart + Vector3(0, 0.44, 0))
	CottageKit._put(wood, Vector3(1.15, 0.08, 1.8), Color("6a6470"), cart + Vector3(0, 1.12, 0))
	var by := Vector3(3.1, _low(root, 3.1, -4.4), -4.4)                       # a pick somebody left leaning there
	CottageKit._beam(wood, by, by + Vector3(0.25, 1.05, -0.35), 0.06, 0.05, OAK[1])
	CottageKit._put(wood, Vector3(0.62, 0.08, 0.06), IRON, by + Vector3(0.25, 1.05, -0.35), Basis.from_euler(Vector3(0.3, 0.9, 0.15)))
	CottageKit._join(root, wood)
	_block(root, Vector3(1.6, 1.5, 2.1), Transform3D(Basis(), cart + Vector3(0, 0.75, 0)))
	for x: float in [-0.6, 0.6]:
		for z: float in [-0.62, 0.62]:
			var wheel := TownStone.turned([[0.0, -0.05], [0.10, -0.05], [0.11, -0.02], [0.22, -0.02], [0.24, -0.05], [0.29, -0.05], [0.29, 0.04], [0.24, 0.04], [0.0, 0.05]], Color("4b4754"), 18, 0, 0.0, 2)
			TownStone.put(root, wheel, Transform3D(Basis(Vector3.BACK, PI / 2.0), cart + Vector3(x, 0.24, z)))
	for k in 9:
		var gem := Gem.shard(0.24 + 0.05 * (k % 3), 0.55 + 0.12 * (k % 4), [Color("9fe7ff"), Color("c9a6ff"), Color("ffc4de")][k % 3], k)
		gem.position = cart + Vector3(-0.42 + (k % 3) * 0.42, 1.30, -0.62 + int(k / 3.0) * 0.62)
		gem.rotation = Vector3(_rng.randf_range(-0.5, 0.5), k * 1.3, _rng.randf_range(-0.5, 0.5))
		root.add_child(gem)
	root.add_child(ShopInteriors.lantern(door + Vector3(1.35, 3.78, 0.72), 1.1))
	root.add_child(MushroomHouse.glim(door + Vector3(1.35, 3.3, 1.1), 7.0, 0.9))
