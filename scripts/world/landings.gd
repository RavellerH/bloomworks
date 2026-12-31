class_name Landings
extends Node3D
## The old landings by the island's rivers and shores (Fishing.WATERS): a few planks over the water, a stool and a rod.
## Each one is put up when she comes near it. Whoever built something there before keeps what's theirs.

const DECK := 0.6                     # over the water
const HALF := 1.25
const OUT := 5.2                      # how far it goes out from the water's edge
const SEEN := 230.0
const STEEP := 0.78                   # how steep the steps down the bank may be
const WAY := 10.5                     # and how far they go back at most
const WOOD := {"ember": Color("5a4540"), "frost": Color("8d8a8a"), "bamboo": Color("a89a5e"), "coast": Color("a08c78"), "elder": Color("6f6248")}

var main: Node
var _up := {}                         # water -> its landing
var _look := 0.0
var _built := -1
var _shut := {}


static func at(id: String) -> Transform3D:
	var about: Dictionary = Fishing.WATERS[id]
	return Transform3D(Basis(Vector3.UP, deg_to_rad(about.yaw)), Vector3(about.at.x, Island.SEA_LEVEL + DECK, about.at.y))


## How high the bank is behind the landing (from its planks), and never steeper than one can walk.
static func rise(g: Transform3D, as_it_is := false) -> PackedFloat32Array:
	var soil := PackedFloat32Array()
	for k in int((WAY + OUT) / 0.25) + 1:
		var top := -INF
		for x: float in [-0.7, 0.0, 0.7]:
			var p := g * Vector3(x, 0, OUT - k * 0.25)
			top = maxf(top, Island.height(p.x, p.z) - g.origin.y)
		soil.append(top)
	if as_it_is:
		return soil
	var out := soil.duplicate()
	for k in out.size():
		for j in soil.size():
			out[k] = maxf(out[k], soil[j] - STEEP * 0.25 * absi(k - j))
	return out


static func _up_at(bank_: PackedFloat32Array, z: float) -> float:
	var k := clampf((OUT - z) / 0.25, 0.0, bank_.size() - 1.001)
	return lerpf(bank_[int(k)], bank_[int(k) + 1], k - int(k))


## Where the planks begin: where the bank comes up to them.
static func bank(id: String) -> float:
	var up := rise(at(id))
	var z := OUT - 1.4
	while z > -7.0 and _up_at(up, z) < -0.06:
		z -= 0.1
	return z


## Nothing grows on it or in front of it.
static func keeps(p: Vector2) -> bool:
	for id: String in Fishing.WATERS:
		var about: Dictionary = Fishing.WATERS[id]
		if about.has("at") and p.distance_squared_to(about.at) < 196.0:
			var q := at(id).affine_inverse() * Vector3(p.x, 0, p.y)
			if absf(q.x) < HALF + 0.9 and q.z > -WAY and q.z < OUT + 5.0:
				return true
	return false


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.7
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if _built != Factory.machines.size() + Decor.items.size() + Structures.pieces.size():
		_survey()
	for id: String in Fishing.WATERS:
		if Fishing.WATERS[id].has("at") and not _up.has(id) and not _shut.has(id) and cam.global_position.distance_to(at(id).origin) < SEEN:
			_up[id] = _put_up(id)
			return


func _survey() -> void:
	_built = Factory.machines.size() + Decor.items.size() + Structures.pieces.size()
	_shut.clear()
	var hers: Array[Vector3] = []
	for cell: Vector2i in Factory.machines:
		hers.append(Factory.cell_to_world(cell))
	for piece: String in Structures.pieces:
		hers.append(Structures.piece_transform(piece, 0).origin)
	for id: String in Fishing.WATERS:
		if not Fishing.WATERS[id].has("at") or _up.has(id):
			continue
		var g := at(id).affine_inverse()
		for p in hers:
			var q := g * p
			if absf(q.x) < HALF + 1.5 and q.z > -4.0 and q.z < OUT + 1.5:
				_shut[id] = true
				break


func _put_up(id: String) -> Node3D:
	var root := Node3D.new()
	root.transform = at(id)
	add_child(root)
	var from := bank(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var wood: Color = WOOD.get(id, TeaHouse.OLD)
	var soil := func(x: float, z: float) -> float:
		var p := root.transform * Vector3(x, 0, z)
		return Island.height(p.x, p.z) - root.position.y
	var out := []
	var many := roundi((OUT - from) / 0.21)
	for k in many:                                                       # planks, no two of them quite as long
		var z := from + (k + 0.5) * (OUT - from) / many
		TeaHouse._block(out, Vector3(HALF * 2.0 + 0.04 * rng.randi_range(-3, 3), 0.06, (OUT - from) / many - 0.014), wood.lightened(0.10).darkened(0.055 * rng.randi_range(0, 5)), Transform3D(Basis(Vector3.UP, rng.randf_range(-0.012, 0.012)), Vector3(0.02 * rng.randi_range(-2, 2), -0.032 + 0.004 * rng.randi_range(-1, 1), z)))
	for s: float in [-1.0, 1.0]:
		TeaHouse._beam(out, Vector3(s * 0.88, -0.17, from), Vector3(s * 0.88, -0.17, OUT - 0.06), 0.13, 0.20, wood.darkened(0.18))
		for z: float in [OUT - 0.22, OUT - 2.3, OUT - 4.4]:
			if z < from + 0.3:
				continue
			var tall := 0.62 if z > OUT - 1.0 else 0.16
			TeaHouse._beam(out, Vector3(s * 1.16, soil.call(s * 1.16, z) - 0.5, z), Vector3(s * 1.16, tall, z), 0.17, 0.17, wood.darkened(0.10 + 0.05 * rng.randi_range(0, 2)))
		TeaHouse._beam(out, Vector3(s * 0.88, -0.62, OUT - 0.22), Vector3(s * 0.88, -0.24, OUT - 2.2), 0.08, 0.10, wood.darkened(0.2))
	for z: float in [OUT - 0.22, OUT - 2.3]:
		TeaHouse._beam(out, Vector3(-1.2, -0.32, z), Vector3(1.2, -0.32, z), 0.12, 0.14, wood.darkened(0.15))
	var body := GatheringView._joined(out)
	body.visibility_range_end = 240.0
	root.add_child(body)
	root.add_child(ShopInteriors.lantern(Vector3(-1.16, 0.66 + 0.56 * 0.62, OUT - 0.22), 0.62))       # low, on a post, where it's in nobody's way
	root.add_child(MushroomHouse.glim(Vector3(-1.0, 0.95, OUT - 0.35), 7.0, 1.3))

	var stool := DecorView.build_item("stool")
	stool.position = Vector3(0.30, 0, OUT - 0.95)
	root.add_child(stool)
	var angling := Angling.new()
	angling.main = main
	angling.water = id
	angling.position = stool.position
	root.add_child(angling)
	var stand := []
	TeaHouse._put(stand, Vector3(0.05, 0.86, 0.05), wood, Vector3(0.52, 0.43, 0.0))
	TeaHouse._put(stand, Vector3(0.24, 0.045, 0.07), wood, Vector3(0.52, 0.80, 0.02))
	TeaHouse._put(stand, Vector3(0.30, 0.05, 0.22), wood, Vector3(0.52, 0.025, 0.0))
	angling.add_child(GatheringView._joined(stand))
	var spare := Angling.rod()
	spare.position = Vector3(0.52, 0.32, 0.07)
	spare.rotation = Vector3(-0.05, 0, -0.03)
	spare.visibility_range_end = 60.0
	angling.add_child(spare)
	angling.spare = spare
	_dress(id, root, rng, from)
	_steps(id, root, rng, from, wood)

	var ground := StaticBody3D.new()
	root.add_child(ground)
	RiverBridge._wall(ground, Vector3(HALF * 2.0, 0.4, OUT - from), Transform3D(Basis(), Vector3(0, -0.202, (OUT + from) * 0.5)))
	RiverBridge._wall(ground, Vector3(0.40, 0.5, 0.40), Transform3D(Basis(), stool.position + Vector3(0, 0.25, 0)))
	var touch := StaticBody3D.new()
	touch.collision_layer = 2
	touch.collision_mask = 0
	touch.set_meta("story", "rod:" + id)
	RiverBridge._wall(touch, Vector3(0.8, 1.5, 0.8), Transform3D(Basis(), Vector3(0.12, 0.75, -0.05)))
	angling.add_child(touch)
	root.set_meta("angling", angling)
	return root


## Steps down the bank, where it's too steep to stroll down.
func _steps(id: String, root: Node3D, rng: RandomNumberGenerator, from: float, wood: Color) -> void:
	var up := rise(at(id))
	var till := from
	var z := from
	while z > -WAY + 1.0:
		if _up_at(up, z - 1.0) - _up_at(up, z) > 0.5:
			till = z - 1.0
		z -= 0.25
	if from - till < 1.0:                                                # only down from the planks to the grass
		_ramp(root, PackedVector3Array([Vector3(0, 0.005, from + 0.5), Vector3(0, 0.005, from), Vector3(0, -0.55, from - 1.1)]), HALF * 2.0)
		return
	var soil := rise(at(id), true)
	while till > -WAY + 0.3 and _up_at(up, till) - _up_at(soil, till) > 0.05:
		till -= 0.25
	var out := []
	var many := ceili((from - till) / 0.31)
	var high := func(k: float) -> Vector3:
		var there := lerpf(from, till, k / many)
		return Vector3(0, _up_at(up, there) + 0.07 * smoothstep(0.0, 1.5, there - till), there)
	for k in many:
		TeaHouse._block(out, Vector3(1.50 + 0.03 * rng.randi_range(-2, 2), 0.06, 0.30), wood.lightened(0.10).darkened(0.055 * rng.randi_range(0, 5)), Transform3D(Basis(Vector3.UP, rng.randf_range(-0.012, 0.012)), high.call(k + 0.5) - Vector3(0, 0.03, 0)))
	var bays := ceili((from - till) / 1.3)
	var line := PackedVector3Array([Vector3(0, 0.005, from + 0.7)])
	for k in many + 1:
		line.append(high.call(float(k)))
	line.append(line[-1] + Vector3(0, -0.5, -1.2))
	_ramp(root, line, 1.5)
	for k in bays * 2:
		var a: Vector3 = high.call(many * k / (bays * 2.0))
		var b: Vector3 = high.call(many * (k + 1) / (bays * 2.0))
		for x: float in [-0.66, 0.66]:
			TeaHouse._beam(out, a + Vector3(x, -0.17, 0), b + Vector3(x, -0.17, 0), 0.08, 0.20, wood.darkened(0.18))
	for k in bays + 1:                                                   # a rail on one side
		var a: Vector3 = high.call(many * k / float(bays)) + Vector3(-0.78, 0, 0)
		TeaHouse._beam(out, a - Vector3(0, 0.75, 0), a + Vector3(0, 0.92, 0), 0.09, 0.09, wood.darkened(0.12))
		if k < bays:
			var b: Vector3 = high.call(many * (k + 1) / float(bays)) + Vector3(-0.78, 0, 0)
			TeaHouse._beam(out, a + Vector3(0, 0.88, 0), b + Vector3(0, 0.88, 0), 0.07, 0.07, wood.darkened(0.05))
	var mi := GatheringView._joined(out)
	mi.visibility_range_end = 200.0
	root.add_child(mi)


## All in one piece, so that nobody's foot catches on a joint.
static func _ramp(root: Node3D, line: PackedVector3Array, wide: float) -> void:
	var faces := PackedVector3Array()
	var side := Vector3(wide * 0.5, 0, 0)
	for k in line.size() - 1:
		faces.append_array([line[k] - side, line[k + 1] - side, line[k] + side, line[k] + side, line[k + 1] - side, line[k + 1] + side])
	var shape := CollisionShape3D.new()
	shape.shape = ConcavePolygonShape3D.new()
	shape.shape.backface_collision = true
	shape.shape.set_faces(faces)
	var body := StaticBody3D.new()
	body.add_child(shape)
	root.add_child(body)


## What it has of the place round it.
func _dress(id: String, root: Node3D, rng: RandomNumberGenerator, from: float) -> void:
	var st := Happenings._begun()
	var ends := [Vector3(-1.16, 0.62, OUT - 0.22), Vector3(1.16, 0.62, OUT - 0.22)]
	for p: Vector3 in ends:                                              # rope round the posts
		for k in 3:
			TownKit.ring(st, p + Vector3(0, -0.20 - 0.035 * k, 0), 0.112, 0.018, Vector3.UP, Color("c9b48c").darkened(0.06 * k), 14)
	match id:
		"frost":
			for p: Vector3 in ends:
				TownKit.ball(st, p + Vector3(0, 0.03, 0), Vector3(0.13, 0.07, 0.13), Color("f4f8ff"))
			for k in 7:
				TownKit.ball(st, Vector3([-1.0, 1.0][k % 2] * rng.randf_range(0.85, 1.12), 0.0, rng.randf_range(from + 0.3, OUT - 0.6)), Vector3(rng.randf_range(0.10, 0.22), 0.05, rng.randf_range(0.14, 0.34)), Color("eef4ff"))
		"elder":
			for k in 26:
				var s: float = [-1.0, 1.0][k % 2]
				TownKit.ball(st, Vector3(s * rng.randf_range(1.02, 1.24), -0.01, rng.randf_range(from + 0.1, OUT - 0.4)), Vector3(rng.randf_range(0.05, 0.12), 0.035, rng.randf_range(0.06, 0.16)), [Color("6f9a4e"), Color("86ad58"), Color("5b8646")][k % 3], 8)
			for p: Vector3 in ends:
				TownKit.ball(st, p + Vector3(0, 0.01, 0), Vector3(0.12, 0.05, 0.12), Color("6f9a4e"))
		"grove":
			for k in 9:
				var p: Vector3 = ends[k % 2] + Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.50, -0.30) if k > 1 else 0.0, -0.09)
				var tall := rng.randf_range(0.05, 0.10)
				TownKit.kind(st, TownKit.MATTE)
				TownKit.tube(st, p, p + Vector3(0, tall, -0.03), 0.010, 0.008, Color("efe6ff"), 6)
				TownKit.kind(st, TownKit.GLOW)
				TownKit.ball(st, p + Vector3(0, tall, -0.03), Vector3(0.036, 0.022, 0.036), Color("b9a4ff"), 9)
		"marsh":
			for k in 34:
				var foot := Vector3(-1.34 - 0.30 * rng.randf(), -0.75, OUT - 0.5 - 2.4 * rng.randf())
				var top := foot + Vector3(rng.randf_range(-0.16, 0.16), rng.randf_range(1.2, 1.9), rng.randf_range(-0.16, 0.16))
				TownKit.tube(st, foot, top, 0.012, 0.005, Color("8a9a5a").lerp(Color("b9a86a"), rng.randf()), 4)
				if k % 4 == 0:
					TownKit.tube(st, top - Vector3(0, 0.16, 0), top, 0.026, 0.024, Color("6b4a30"), 7)
		"coast":
			for k in 8:
				TownKit.ball(st, Vector3(rng.randf_range(0.75, 1.1), 0.02, rng.randf_range(from + 0.6, OUT - 1.9)), Vector3(0.05, 0.026, 0.042), [Color("ffd9c8"), Color("fff3e2"), Color("f2b8a8")][k % 3], 9)
			for k in 4:
				TownKit.ring(st, Vector3(-0.80, 0.03 + 0.045 * k, OUT - 3.2), 0.20 - 0.02 * (k % 2), 0.030, Vector3.UP, Color("cdb88e").darkened(0.05 * (k % 2)), 22)
		"ember":
			for k in 9:
				TownKit.ball(st, Vector3([-1.0, 1.0][k % 2] * rng.randf_range(1.35, 1.7), -0.45 + 0.05 * rng.randf(), rng.randf_range(from, from + 1.9)), Vector3(0.24, 0.17, 0.20) * rng.randf_range(0.7, 1.3), Color("4a3d3c").lightened(0.05 * (k % 3)), 9)
		"bamboo":
			for s: float in [-1.0, 1.0]:
				for y: float in [0.34, 0.56]:
					TownKit.tube(st, Vector3(s * 1.16, y, from + 0.2), Vector3(s * 1.16, y, OUT - 0.22), 0.030, 0.030, Color("9ab25a").darkened(0.08 * float(y < 0.5)), 9)
				for k in 5:
					TownKit.ring(st, Vector3(s * 1.16, 0.56, lerpf(from + 0.4, OUT - 0.6, k / 4.0)), 0.032, 0.007, Vector3.BACK, Color("6f8a3e"), 10)
				TownKit.tube(st, Vector3(s * 1.16, -0.4, from + 0.2), Vector3(s * 1.16, 0.62, from + 0.2), 0.045, 0.045, Color("8aa650"), 9)
		_:
			for k in 2:                                                  # a tub with something growing in it
				var p := Vector3(-0.92 + 1.84 * k, 0, from + 0.75)
				TownKit.tube(st, p, p + Vector3(0, 0.30, 0), 0.17, 0.21, Color("8d6244"), 14)
				TownKit.ring(st, p + Vector3(0, 0.22, 0), 0.202, 0.012, Vector3.UP, Color("5e4a3e"), 20)
				TownKit.ball(st, p + Vector3(0, 0.30, 0), Vector3(0.19, 0.05, 0.19), Color("5d4636"), 12)
				for j in 16:
					var a := j * 2.4
					var top := p + Vector3(cos(a), 0, sin(a)) * (0.03 + 0.010 * j) + Vector3(0, 0.44 + 0.10 * rng.randf(), 0)
					TownKit.leaf(st, p + Vector3(cos(a) * 0.08, 0.33, sin(a) * 0.08), Vector3(cos(a), 0.9, sin(a)).normalized(), Vector3.UP, 0.16, [Color("5b8646"), Color("7ba455")][j % 2])
					if j % 2 == 0:
						TownKit.flower(st, top, Vector3(cos(a) * 0.5, 1, sin(a) * 0.5).normalized(), 0.045, ([Color("ff9cc4"), Color("ffd6e6")] if id == "fields" else [Color("8fa8e8"), Color("fff0f4")])[int(j / 2) % 2])
	Happenings._paint(root, st, 90.0)


func hint(_id: String) -> String:
	return "E  Sit down and fish"


func use(id: String) -> void:
	_up[id].get_meta("angling").use()
