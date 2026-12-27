class_name ShrineGate
extends Node3D
## The red gate in the Verdant Bamboo: two lacquered trunks on stone feet, held from before and behind, under a
## curved beam with a small roof of slates on it. A straw rope and two lanterns hang in it.

const RED := Color("b0402c")
const DARK := Color("3a3430")
const IRON := Color("2f2c36")
const BRASS := Color("d9a441")
const STONE := Color("a8a296")
const STRAW := Color("c9a765")
const APART := 3.2                 # from the middle to either post
const TOP := 7.75


static func curve(x: float) -> float:
	return pow(absf(x) / 5.6, 2.4) * 0.75


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var wood := []
	for s: float in [-1.0, 1.0]:
		_post(s * APART, 0.0, TOP + 0.05, 0.47, 0.38)
		for z: float in [-1.75, 1.75]:
			_post(s * APART, z, 3.1, 0.25, 0.22)
			TownStone.put(self, TownStone.turned([[0.34, 0.0], [0.36, 0.08], [0.30, 0.16], [0.12, 0.30], [0.0, 0.34]], DARK, 14), Transform3D(Basis(), Vector3(s * APART, 3.1, z)))
		for y: float in [1.25, 2.55]:                                       # from the small posts through the big one
			CottageKit._put(wood, Vector3(0.17, 0.30, 4.1), _red(rng), Vector3(s * APART, y, 0))
			for z: float in [-2.02, 2.02]:
				CottageKit._put(wood, Vector3(0.20, 0.33, 0.06), DARK, Vector3(s * APART, y, z))
		for z: float in [-1.0, 1.0]:                                        # wedges, where the tie goes through
			CottageKit._put(wood, Vector3(0.42, 0.13, 0.16), DARK, Vector3(s * (APART + 0.52), 6.42, z * 0.12), Basis(Vector3.BACK, s * 0.16))
	for k in 3:                                                             # the tie, of three lengths
		CottageKit._put(wood, Vector3([1.55, 5.2, 1.55][k], 0.55, 0.36), _red(rng), Vector3((k - 1) * 3.40, 6.05, 0))
	for s: float in [-1.0, 1.0]:
		CottageKit._put(wood, Vector3(0.07, 0.60, 0.41), DARK, Vector3(s * 4.20, 6.05, 0))
	var many := 14
	for k in many:                                                          # the red beam and the dark one, bent up at the ends
		var x0 := lerpf(-5.0, 5.0, k / float(many))
		var x1 := lerpf(-5.0, 5.0, (k + 1) / float(many))
		_along(wood, x0, x1, TOP + 0.02, 0.42, 0.62, _red(rng))
		_along(wood, x0 * 1.06, x1 * 1.06, TOP + 0.42, 0.34, 0.86, DARK.lightened(rng.randf() * 0.05))
	for s: float in [-1.0, 1.0]:
		CottageKit._put(wood, Vector3(0.10, 0.44, 0.92), BRASS, Vector3(s * 5.32, TOP + 0.44 + curve(5.3), 0), Basis(Vector3.BACK, s * 0.27))
	_roof(wood, rng)
	CottageKit._put(wood, Vector3(0.40, 1.30, 0.34), _red(rng), Vector3(0, 6.90, 0))
	for s: float in [-1.0, 1.0]:                                            # the board in the middle, with the moon on it
		CottageKit._put(wood, Vector3(1.02, 1.22, 0.10), BRASS, Vector3(0, 6.92, s * 0.24), Basis(Vector3.RIGHT, s * 0.10))
		CottageKit._put(wood, Vector3(0.86, 1.06, 0.10), Color("2d3a5e"), Vector3(0, 6.92, s * 0.26), Basis(Vector3.RIGHT, s * 0.10))
		for q in 13:
			var a := lerpf(0.55, TAU - 0.55, q / 12.0)
			CottageKit._put(wood, Vector3(0.11 * sin(PI * (q + 1) / 14.0) + 0.02, 0.09, 0.05), BRASS, Vector3(s * cos(a) * 0.25, 6.92 + sin(a) * 0.25, s * 0.315), Basis(Vector3.BACK, s * a))
	CottageKit._join(self, wood)
	_rope(rng)
	for s: float in [-1.0, 1.0]:
		add_child(ShopInteriors.lantern(Vector3(s * 1.75, 5.72, 0.0), 1.15))
	var light := MushroomHouse.glim(Vector3(0, 4.6, 0), 9.0, 1.1)
	add_child(light)


func _red(rng: RandomNumberGenerator) -> Color:
	return RED.darkened(rng.randf() * 0.12)


func _along(out: Array, x0: float, x1: float, y: float, high: float, deep: float, dye: Color) -> void:
	var a := Vector3(x0, y + curve(x0), 0)
	var b := Vector3(x1, y + curve(x1), 0)
	CottageKit._put(out, Vector3(a.distance_to(b) + 0.02, high, deep), dye, (a + b) / 2.0, Basis(Vector3.BACK, atan2(b.y - a.y, b.x - a.x)))


func _post(x: float, z: float, high: float, low: float, top: float) -> void:
	var big := low > 0.4
	var r := low * 1.55
	TownStone.put(self, TownStone.turned([[r * 1.08, -0.7], [r * 1.06, 0.10], [r * 0.98, 0.20], [r * 0.80, 0.30], [low * 1.08, 0.40], [low * 0.9, 0.42]], STONE.darkened(0.05 if big else 0.12), 20), Transform3D(Basis(Vector3.UP, x + z), Vector3(x, 0, z)))
	var line := []
	for k in 9:
		var t := k / 8.0
		line.append([lerpf(low, top, t) + sin(PI * t) * 0.02, lerpf(0.36, high, t)])
	TownStone.put(self, TownStone.turned(line, RED.darkened(0.03 if big else 0.10), 22, 0, 0.0, 1), Transform3D(Basis(Vector3.UP, x * 2.0 + z), Vector3(x, 0, z)))
	for y: float in ([0.42, 5.55] if big else [0.42]):
		var at := lerpf(low, top, y / high) + 0.015
		TownStone.put(self, TownStone.turned([[at - 0.03, 0.0], [at + 0.03, 0.02], [at + 0.03, 0.42 if y < 1.0 else 0.16], [at - 0.03, 0.44 if y < 1.0 else 0.18]], IRON, 22, 0, 0.0, 2), Transform3D(Basis(), Vector3(x, y, z)))
	var body := StaticBody3D.new()
	var it := CollisionShape3D.new()
	var round_it := CylinderShape3D.new()
	round_it.radius = r
	round_it.height = 0.9
	if big:
		round_it.radius = low
		round_it.height = high
	it.shape = round_it
	it.position = Vector3(x, high / 2.0 if big else 0.45, z)
	body.add_child(it)
	if not big:
		var tie := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.5, 3.1, 1.6)
		tie.shape = box
		tie.position = Vector3(x, 1.55, z * 0.62)
		body.add_child(tie)
	add_child(body)


## Two rows of slates on either side of the dark beam, and a ridge over them.
func _roof(out: Array, rng: RandomNumberGenerator) -> void:
	var many := 34
	for s: float in [-1.0, 1.0]:
		for row in 2:
			for k in many:
				var x := lerpf(-5.45, 5.45, (k + 0.5 * (row % 2) + 0.25) / many)
				var lean := Basis(Vector3.BACK, atan2(curve(x + 0.1) - curve(x - 0.1), 0.2)) * Basis(Vector3.RIGHT, s * 0.52)
				CottageKit._put(out, Vector3(0.31, 0.045, 0.40), TownStone.BLUES[rng.randi() % 6].lerp(DARK, 0.45), Vector3(x, TOP + 0.74 + curve(x) + row * 0.13 + rng.randf() * 0.012, s * (0.42 - row * 0.25)), lean)
	for k in 18:
		_along(out, lerpf(-5.5, 5.5, k / 18.0), lerpf(-5.5, 5.5, (k + 1) / 18.0), TOP + 1.02, 0.15, 0.24, DARK.lightened(rng.randf() * 0.06))


## A rope of straw twisted from two strands, with tassels and small bells.
func _rope(rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	var at := func(t: float) -> Vector3: return Vector3(lerpf(-2.85, 2.85, t), 5.62 - 0.55 * sin(PI * t), 0.30)
	for strand in 2:
		var last := Vector3.ZERO
		for k in 73:
			var t := k / 72.0
			var a := t * 46.0 + strand * PI
			var thick := 0.045 + 0.055 * sin(PI * t)
			var p: Vector3 = at.call(t) + Vector3(0, sin(a), cos(a)) * thick * 0.8
			if k > 0:
				TownKit.tube(st, last, p, thick, thick, STRAW.darkened(0.10 * strand + 0.05 * (k % 2)), 7)
			last = p
	for k in 5:
		var top: Vector3 = at.call((k + 0.5) / 5.0) - Vector3(0, 0.08, 0)
		for q in 16:
			var a := TAU * q / 16.0
			var out := Vector3(cos(a), 0, sin(a))
			TownKit.tube(st, top + out * 0.015, top + out * rng.randf_range(0.05, 0.085) - Vector3(0, rng.randf_range(0.40, 0.52), 0), 0.013, 0.007, STRAW.lightened(rng.randf() * 0.15), 4)
		TownKit.tube(st, top - Vector3(0, 0.07, 0), top - Vector3(0, 0.12, 0), 0.035, 0.035, RED, 8)
	TownKit.kind(st, TownKit.BRASS)
	for k in 4:
		var top: Vector3 = at.call((k + 1) / 5.0) - Vector3(0, 0.10, 0)
		TownKit.tube(st, top, top - Vector3(0, 0.12, 0), 0.008, 0.008, BRASS, 5)
		TownKit.ball(st, top - Vector3(0, 0.18, 0), Vector3(0.075, 0.08, 0.075), BRASS, 12)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = TownGrowth._material(TownKit.PAINT)
	mi.visibility_range_end = 90.0
	add_child(mi)
