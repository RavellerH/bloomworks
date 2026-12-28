class_name RiverBridge
extends Node3D
## The bridge over the river west of Moonwell: oak on two feet of stone, wide enough for two carts. Everybody who
## brings something from the west comes over it.

const WEST := Vector3(-112.6, 0, -60.0)
const EAST := Vector3(-85.4, 0, -60.0)
const HALF := 1.95                    # from the middle to the rail
const CROWN := 0.55
const FEET := [-0.19, 0.19]           # where the stone stands, as a share of the way from the middle
const STONE := Color("b3ab9b")

static var _banks := Vector2.INF


static func _bank() -> Vector2:
	if _banks == Vector2.INF:
		_banks = Vector2(Island.height(WEST.x, WEST.z), Island.height(EAST.x, EAST.z))
	return _banks


## How high the planks are at x.
static func deck(x: float) -> float:
	var u := clampf((x - WEST.x) / (EAST.x - WEST.x), 0.0, 1.0)
	return lerpf(_bank().x, _bank().y, u) + CROWN * sin(PI * u) + 0.05


static func on(p: Vector2, wide := HALF) -> bool:
	return p.x > WEST.x and p.x < EAST.x and absf(p.y - WEST.z) < wide


## The ground, or the bridge where there is one.
static func height(p: Vector2) -> float:
	return deck(p.x) if on(p, HALF + 0.3) else Island.height(p.x, p.y)


## Nothing grows on it or in front of it.
static func keeps(p: Vector2) -> bool:
	return absf(p.y - WEST.z) < HALF + 1.4 and p.x > WEST.x - 3.0 and p.x < EAST.x + 3.0


static func _soil(x: float, z := 0.0) -> float:
	return Island.height(x, WEST.z + z)


func _ready() -> void:
	var mid := Vector3((WEST.x + EAST.x) * 0.5, 0, WEST.z)
	position = mid
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var out := []
	var small := []
	var at := func(x: float, y: float, z: float) -> Vector3: return Vector3(x - mid.x, deck(x) + y, z)
	var long := EAST.x - WEST.x
	var many := int(long / 0.24)
	for k in many:                                                       # planks
		var x := WEST.x + (k + 0.5) * long / many
		var lean := Basis(Vector3.BACK, atan((deck(x + 0.1) - deck(x - 0.1)) / 0.2))
		var turn := lean * Basis(Vector3.UP, rng.randf_range(-0.010, 0.010))
		TeaHouse._block(out, Vector3(long / many - 0.014, 0.075, HALF * 2.0 + 0.22 + 0.04 * rng.randi_range(-2, 2)), TeaHouse.PINE.lerp(TeaHouse.OLD, 0.35).darkened(0.055 * rng.randi_range(0, 4)), Transform3D(turn, at.call(x, -0.045 + 0.004 * rng.randi_range(-1, 1), 0)))
	var steps := 14
	for k in steps:                                                      # what they lie on, and the rails, in lengths
		var a := WEST.x + long * k / steps
		var b := WEST.x + long * (k + 1) / steps
		for z: float in [-1.45, 0.0, 1.45]:
			TeaHouse._beam(out, at.call(a, -0.25, z), at.call(b, -0.25, z), 0.22, 0.32, TeaHouse.OAK)
		for s: float in [-1.0, 1.0]:
			TeaHouse._beam(out, at.call(a, 1.02, s * HALF), at.call(b, 1.02, s * HALF), 0.13, 0.09, TeaHouse.OAK)
			TeaHouse._beam(out, at.call(a, 0.52, s * HALF), at.call(b, 0.52, s * HALF), 0.06, 0.10, TeaHouse.PINE.darkened(0.15))
			for j in 2:                                                  # a cross in every bay
				TeaHouse._beam(small, at.call(a + 0.07, 0.10 if j == 0 else 0.92, s * (HALF + 0.03 * (j * 2 - 1))), at.call(b - 0.07, 0.92 if j == 0 else 0.10, s * (HALF + 0.03 * (j * 2 - 1))), 0.04, 0.06, TeaHouse.PINE.darkened(0.22))
	for k in steps + 1:
		var x := WEST.x + long * k / steps
		for s: float in [-1.0, 1.0]:
			var tall := 1.18
			TeaHouse._beam(out, at.call(x, -0.42, s * HALF), at.call(x, tall, s * HALF), 0.15, 0.15, TeaHouse.OAK.darkened(0.05 * (k % 2)))
			TeaHouse._block(small, Vector3(0.21, 0.05, 0.21), TeaHouse.OAK.darkened(0.12), Transform3D(Basis(), at.call(x, tall + 0.02, s * HALF)))
	for f: float in FEET:                                                # the two feet, and the timbers that lean out from them
		var x := (WEST.x + EAST.x) * 0.5 + f * long
		var low := minf(_soil(x), Island.SEA_LEVEL - 0.6) - 0.6
		var top := Island.SEA_LEVEL + 1.35
		var rows := ceili((top - low) / 0.42)
		for row in rows:
			var y := top - (row + 0.5) * 0.42
			var wide := 1.35 + 0.05 * row
			for j in 5:
				for i in 2:
					var c := STONE.darkened(0.055 * rng.randi_range(0, 4))
					if y < Island.SEA_LEVEL + 0.5:
						c = c.lerp(Color("71805a"), 0.4)
					TeaHouse._block(out, Vector3(wide * 0.5 - 0.02, 0.405, 0.90 - 0.02), c, Transform3D(Basis(), Vector3(x - mid.x + (i - 0.5) * wide * 0.5 + 0.10 * (row % 2) * (i - 0.5), y, (j - 2) * 0.90)))
		TeaHouse._block(out, Vector3(1.62, 0.20, 4.75), STONE.lightened(0.05), Transform3D(Basis(), Vector3(x - mid.x, top + 0.09, 0)))
		for z: float in [-1.45, 1.45]:
			TeaHouse._beam(out, Vector3(x - mid.x, top + 0.15, z), at.call(x, -0.35, z), 0.26, 0.26, TeaHouse.OAK)
			for s: float in [-1.0, 1.0]:
				TeaHouse._beam(out, Vector3(x - mid.x + s * 0.25, top + 0.15, z), at.call(x + s * 3.1, -0.38, z), 0.20, 0.20, TeaHouse.OAK.darkened(0.08))
		TeaHouse._beam(out, Vector3(x - mid.x, deck(x) - 1.2, -1.75), Vector3(x - mid.x, deck(x) - 1.2, 1.75), 0.18, 0.20, TeaHouse.OAK)
	for e: Vector3 in [WEST, EAST]:                                      # stone where it comes to land
		var s := -1.0 if e == WEST else 1.0
		for row in 5:
			for j in 5:
				TeaHouse._block(out, Vector3(0.72, 0.40, 0.94), STONE.darkened(0.055 * rng.randi_range(0, 4)), Transform3D(Basis(), Vector3(e.x - mid.x - s * (0.30 + 0.06 * (row % 2)), deck(e.x) - 0.33 - row * 0.41, (j - 2) * 0.95)))
		for j in 6:
			TeaHouse._block(out, Vector3(0.55, 0.16, 0.70), STONE.darkened(0.05 * rng.randi_range(0, 3)), Transform3D(Basis(Vector3.UP, 0.02 * rng.randi_range(-2, 2)), Vector3(e.x - mid.x + s * 0.25, deck(e.x) - 0.10, (j - 2.5) * 0.72)))
		for z: float in [-1.0, 1.0]:                                     # a lamp on either side
			var foot := Vector3(e.x - mid.x, deck(e.x) - 0.4, z * (HALF + 0.02))
			TeaHouse._beam(out, foot, foot + Vector3(0, 3.0, 0), 0.17, 0.17, TeaHouse.OAK)
			TeaHouse._beam(out, foot + Vector3(-s * 0.05, 2.88, 0), foot + Vector3(-s * 0.72, 2.88, 0), 0.09, 0.09, TeaHouse.OAK)
			TeaHouse._beam(out, foot + Vector3(0, 2.45, 0), foot + Vector3(-s * 0.42, 2.84, 0), 0.06, 0.06, TeaHouse.OAK)
			add_child(ShopInteriors.lantern(foot + Vector3(-s * 0.62, 2.80, 0), 0.5))
			if z > 0.0:
				add_child(MushroomHouse.glim(foot + Vector3(-s * 0.62, 2.3, -HALF), 11.0, 2.6))
	var body := GatheringView._joined(out)
	body.visibility_range_end = 420.0
	add_child(body)
	var fine := GatheringView._joined(small)
	fine.visibility_range_end = 130.0
	add_child(fine)
	var green := Happenings._begun()                                     # ivy on the feet and over a rail or two
	for f: float in FEET:
		var x := (WEST.x + EAST.x) * 0.5 + f * long - mid.x
		for s: float in [-1.0, 1.0]:
			TownKit.climber(green, Vector3(x + 0.35, Island.SEA_LEVEL + 0.25, s * 2.32), 1.2, Vector3.RIGHT, Vector3(0, 0, s), [Color("5b8646"), Color("7ba455")], rng, 0.5)
	Happenings._paint(self, green, 90.0)

	var ground := StaticBody3D.new()
	add_child(ground)
	for k in steps:
		var x := WEST.x + long * (k + 0.5) / steps
		var lean := Basis(Vector3.BACK, atan((deck(x + 0.4) - deck(x - 0.4)) / 0.8))
		_wall(ground, Vector3(long / steps + 0.06, 0.4, HALF * 2.0 + 0.2), Transform3D(lean, at.call(x, -0.205, 0)))
		for s: float in [-1.0, 1.0]:
			_wall(ground, Vector3(long / steps + 0.06, 1.1, 0.14), Transform3D(lean, at.call(x, 0.5, s * HALF)))
	for f: float in FEET:
		_wall(ground, Vector3(1.5, 4.0, 4.6), Transform3D(Basis(), Vector3(f * long, Island.SEA_LEVEL - 0.6, 0)))
	for e: Vector3 in [WEST, EAST]:
		_wall(ground, Vector3(0.9, 2.0, 4.6), Transform3D(Basis(), Vector3(e.x - mid.x, deck(e.x) - 1.06, 0)))


static func _wall(body: StaticBody3D, size: Vector3, at: Transform3D) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.transform = at
	body.add_child(shape)
