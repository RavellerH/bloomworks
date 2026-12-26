class_name UnderLand
extends FarPlace
## The green country in the west, as it is built: an island with a gorge down the middle of it, what's left of
## a very great city standing about in the trees, something white and gold lying right across the gorge, and
## the people who live beside it, under one tree. What happens there is in Undercloud.

const ACROSS := 1400.0
const CELL := 5.0
const LEVEL := 50.0               # how high the ground is where they live
const HOME := Vector3(104, LEVEL, -52)
const SHIP := Vector3(-44, LEVEL + 1.0, -92)
const SHIP_TURN := -0.13
const LONG := 168.0               # how long she is
const FLOOR := -3.2               # her floor, from the middle of her
const RING_Z := 96.0
const RING := 36.0                # how wide the great ring is, to the middle of the stone
const TREE := HOME + Vector3(16, 0, -13)
const DOORS := [2.85, 2.15, 1.45, 0.75, -0.15]
## Flat ground: [x, z, how wide, how high].
const FLATS := [[2.0, -48.0, 30.0, LEVEL - 7.0], [104.0, -52.0, 50.0, LEVEL], [-150.0, -84.0, 24.0, LEVEL], [24.0, -92.0, 36.0, LEVEL], [150.0, 332.0, 30.0, 4.0]]
## What's left of the city: [x, z, how wide, storeys, sides, whether the top's still on].
const TOWERS := [
	[-196.0, 74.0, 18.0, 15, 12, true], [-232.0, 34.0, 3.6, 16, 6, true], [168.0, 118.0, 13.0, 17, 8, false], [-120.0, 210.0, 12.0, 14, 10, false],
	[118.0, 214.0, 10.0, 19, 8, false], [-262.0, -120.0, 15.0, 21, 12, false], [-168.0, -262.0, 13.0, 26, 8, false], [30.0, -292.0, 17.0, 29, 12, false],
	[196.0, -232.0, 12.0, 24, 10, false], [288.0, -110.0, 14.0, 19, 8, false], [272.0, 60.0, 11.0, 14, 12, false], [-330.0, 60.0, 11.0, 17, 8, false],
	[-60.0, 330.0, 9.0, 11, 8, false], [66.0, 392.0, 11.0, 15, 12, false], [-210.0, 372.0, 10.0, 12, 10, false], [262.0, 336.0, 12.0, 17, 8, false],
	[-366.0, -226.0, 12.0, 19, 10, false], [356.0, -262.0, 13.0, 23, 12, false], [-420.0, 260.0, 13.0, 21, 8, false], [470.0, 190.0, 14.0, 24, 10, false],
	[110.0, -420.0, 13.0, 27, 8, false], [-86.0, -430.0, 11.0, 24, 10, false], [-560.0, 40.0, 14.0, 17, 12, false], [560.0, -90.0, 12.0, 20, 8, false],
	[-300.0, 540.0, 11.0, 14, 8, false], [330.0, 560.0, 13.0, 18, 10, false]]
const STOREY := 5.4
## Water coming down into the gorge: [how far north, which side, how wide].
const FALLS := [[-54.0, 1.0, 9.0], [-128.0, 1.0, 6.0], [-124.0, -1.0, 12.0], [-20.0, -1.0, 8.0], [34.0, 1.0, 8.0], [-206.0, 1.0, 14.0], [-236.0, -1.0, 9.0], [-306.0, -1.0, 16.0], [64.0, -1.0, 6.0], [130.0, 1.0, 7.0]]
const IVORY := Color("dccdae")
const HOLLOW := Color("1d2320")
const WHITE := Color("e9e4d8")
const GOLD := Color("d9a441")
const CLOUD := Vector3(-560, 560, -1500)

var _noise: ImageTexture
var _sky: ShaderMaterial
var _land: ShaderMaterial
var _stone: ShaderMaterial
var _ring_stone: ShaderMaterial
var _plate: ShaderMaterial
var _sea: ShaderMaterial
var _falls: ShaderMaterial
var _mist: ShaderMaterial
var _heap: ShaderMaterial
var _spires: ShaderMaterial
var _windows: ShaderMaterial
var _leaf: ShaderMaterial
var _low: ShaderMaterial          # small growth
var _paint: StandardMaterial3D
var _bark: ShaderMaterial
var _sun: DirectionalLight3D
var _late := 0.0
var _lie := FastNoiseLite.new()
var _bump := FastNoiseLite.new()
var _tall: PackedFloat32Array     # how high the ground is, over a grid
var _many := 0
var _cloud: Node3D
var _ship: Node3D
var _birds: Array = []
var _chart: ImageTexture


func _init() -> void:
	id = "under"
	title = "Undercloud"
	middle = Vector3(-3600, 640, 2400)
	wide = 1300.0
	low = -30.0
	high = 700.0
	sight = 2600.0
	_lie.frequency = 0.0062
	_lie.seed = 12
	_bump.frequency = 0.024
	_bump.seed = 5


# ---- the lie of the land ----

## Where the middle of the gorge is, that far north or south, and how far it is to the side of it.
static func gorge(z: float) -> float:
	return 70.0 * sin(z * 0.0085) + 26.0 * sin(z * 0.021 + 1.0)


static func half(z: float) -> float:
	return lerpf(lerpf(20.0, 34.0, smoothstep(-420.0, -160.0, z)) - 7.0 * exp(-pow((z + 90.0) / 45.0, 2.0)), 190.0, smoothstep(140.0, 430.0, z))


func _shape(x: float, z: float) -> float:
	var inland := smoothstep(320.0, -160.0, z)
	var b := lerpf(6.0, 58.0, inland) + _lie.get_noise_2d(x, z) * lerpf(9.0, 44.0, inland) + _bump.get_noise_2d(x, z) * lerpf(2.0, 6.0, inland)
	var step := b / 19.0
	b = lerpf(b, 19.0 * (floorf(step) + smoothstep(0.32, 0.62, step - floorf(step))), inland)
	var d := Vector2(x / 590.0, z / 520.0).length() + _lie.get_noise_2d(x + 900.0, z) * 0.16
	var h := lerpf(-14.0, b, smoothstep(1.0, lerpf(0.66, 0.86, inland), d))
	for one: Array in FLATS:
		h = lerpf(h, one[3], smoothstep(one[2] + 26.0, one[2], Vector2(x - one[0], z - one[1]).length()))
	var bank := half(z) + _bump.get_noise_2d(x * 0.8, z * 0.8) * 9.0
	var k := smoothstep(bank, bank + lerpf(15.0, 60.0, smoothstep(120.0, 320.0, z)), absf(x - gorge(z)))
	return lerpf(minf(h, -5.5), h, k)


## How high the ground is over a point, from the middle of the place.
func ground(x: float, z: float) -> float:
	var u := clampf((x + ACROSS / 2.0) / CELL, 0.0, _many - 1.001)
	var v := clampf((z + ACROSS / 2.0) / CELL, 0.0, _many - 1.001)
	var i := int(u)
	var j := int(v)
	var fu := u - i
	var fv := v - j
	var a := _tall[j * _many + i]
	var b := _tall[j * _many + i + 1]
	var c := _tall[(j + 1) * _many + i]
	var d := _tall[(j + 1) * _many + i + 1]
	return a + (b - a) * fu + (c - a) * fv if fu + fv < 1.0 else d + (c - d) * (1.0 - fu) + (b - d) * (1.0 - fv)


func _steep(x: float, z: float) -> float:
	return Vector2(ground(x + 2.5, z) - ground(x - 2.5, z), ground(x, z + 2.5) - ground(x, z - 2.5)).length() / 5.0


func on_land(p: Vector3) -> Vector3:
	return Vector3(p.x, ground(p.x, p.z) + p.y, p.z)


func _build() -> void:
	_noise = drift(512)
	_sky = sky(UnderLight.SKY.replace("LIGHTS", EverLight.LIGHTS))
	_sky.set_shader_parameter("drift", _noise)
	world.fog_enabled = true
	world.fog_sky_affect = 0.0
	world.fog_sun_scatter = 0.12
	world.adjustment_enabled = true
	world.adjustment_contrast = 1.12
	world.adjustment_saturation = 1.05
	world.ssao_enabled = Graphics.detail().ssao
	world.ssao_radius = 2.0
	world.ssao_intensity = 1.6
	world.glow_intensity = 0.4
	world.glow_bloom = 0.03
	_sun = sun(Color("fff0d2"), 1.7, Vector3.ZERO, true)
	_sun.directional_shadow_max_distance = 230.0
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_land = UnderLight.paint(UnderLight.LAND, _noise)
	_stone = UnderLight.paint(UnderLight.STONE, _noise)
	_ring_stone = UnderLight.paint(UnderLight.STONE, _noise)
	_plate = UnderLight.paint(UnderLight.PLATE, _noise)
	_falls = UnderLight.paint(UnderLight.FALL, _noise)
	_mist = UnderLight.paint(UnderLight.MIST, _noise)
	_heap = UnderLight.paint(UnderLight.HEAP, _noise)
	_spires = UnderLight.paint(UnderLight.SPIRE, _noise)
	_leaf = TreeKit.material("leaf", 0.0012, true)
	_low = ShaderMaterial.new()
	_low.shader = Foliage.SHADER
	_low.set_shader_parameter("sway", 0.05)
	_paint = Palette.vertex_paint().duplicate()
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_bark = ShaderMaterial.new()
	_bark.shader = load("res://scripts/world/bark.gdshader")
	_bark.set_shader_parameter("stone_map", load("res://assets/textures/rock.png"))
	for mat: ShaderMaterial in [_land, _stone, _ring_stone]:
		mat.set_shader_parameter("stone_map", load("res://assets/textures/rock.png"))
	_earth()
	_water()
	_city()
	_great_ring()
	_wreck()
	_home()
	_houses()
	_forest()
	_growth()
	_waterfalls()
	_banks()
	_far_off()
	_flocks()
	hour(0.0)


func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _mesh(mesh: Mesh, mat: Material, shadows := true, on: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(mi)
	return mi


func _earth() -> void:
	_many = int(ACROSS / CELL) + 1
	_tall.resize(_many * _many)
	for j in _many:
		for i in _many:
			_tall[j * _many + i] = _shape(i * CELL - ACROSS / 2.0, j * CELL - ACROSS / 2.0)
	var tiles := 7
	var each := (_many - 1) / tiles
	for tj in tiles:
		for ti in tiles:
			var verts := PackedVector3Array()
			var norms := PackedVector3Array()
			var index := PackedInt32Array()
			var top := -99.0
			for j in range(tj * each, (tj + 1) * each + 1):
				for i in range(ti * each, (ti + 1) * each + 1):
					var h := _tall[j * _many + i]
					top = maxf(top, h)
					verts.append(Vector3(i * CELL - ACROSS / 2.0, h, j * CELL - ACROSS / 2.0))
					norms.append(Vector3(_tall[j * _many + maxi(i - 1, 0)] - _tall[j * _many + mini(i + 1, _many - 1)], 2.0 * CELL, _tall[maxi(j - 1, 0) * _many + i] - _tall[mini(j + 1, _many - 1) * _many + i]).normalized())
			if top < -8.0:
				continue
			for j in each:
				for i in each:
					var k := j * (each + 1) + i
					index.append_array([k, k + 1, k + each + 1, k + 1, k + each + 2, k + each + 1])
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = verts
			arrays[Mesh.ARRAY_NORMAL] = norms
			arrays[Mesh.ARRAY_INDEX] = index
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			_mesh(mesh, _land)
			solid(mesh.create_trimesh_shape(), Vector3.ZERO)


func _water() -> void:
	var bed := Image.create(_many, _many, false, Image.FORMAT_RF)
	for j in _many:
		for i in _many:
			bed.set_pixel(i, j, Color(_tall[j * _many + i], 0, 0))
	_sea = UnderLight.paint(UnderLight.SEA, _noise)
	_sea.set_shader_parameter("bed", ImageTexture.create_from_image(bed))
	_sea.set_shader_parameter("across", ACROSS)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(6400, 6400)
	sheet.subdivide_width = 40
	sheet.subdivide_depth = 40
	_mesh(sheet, _sea, false)


# ---- the city ----

## How many storeys have gone from each side of a tower.
static func _gone(i: int) -> PackedInt32Array:
	var t: Array = TOWERS[i]
	var rng := RandomNumberGenerator.new()
	rng.seed = i * 13 + 3
	var out := PackedInt32Array()
	for k in t[4]:
		out.append(0 if t[5] else int(clampf((sin(k * TAU / t[4] + i * 2.0) * 0.5 + 0.5) * t[3] * 0.34 + rng.randf_range(0, 2.6), 0, t[3] - 3)))
	return out


## Where a tower's foot is: a little way into the ground.
func foot_of(i: int) -> Vector3:
	var t: Array = TOWERS[i]
	return Vector3(t[0], minf(ground(t[0], t[1]), LEVEL) - 5.0, t[1])


func top_of(i: int) -> Vector3:
	return foot_of(i) + Vector3(0, TOWERS[i][3] * STOREY, 0)


## How high that way round of it still stands.
func _top_side(i: int, a: float) -> float:
	return (TOWERS[i][3] - _gone(i)[int(fposmod(a, TAU) / TAU * TOWERS[i][4]) % int(TOWERS[i][4])]) * STOREY


## A round house of a great many storeys: a rib up every corner, a pointed window in every side of every
## floor, and as much of the top gone as the weather has had time for.
func _tower(st: SurfaceTool, i: int) -> void:
	var foot := foot_of(i)
	var r: float = TOWERS[i][2]
	var floors: int = TOWERS[i][3]
	var sides: int = TOWERS[i][4]
	var whole: bool = TOWERS[i][5]
	var gone := _gone(i)
	var rng := RandomNumberGenerator.new()
	rng.seed = i
	var at := func(k: float, y: float, out: float) -> Vector3:
		var a := k * TAU / sides
		var taper := out * r * (1.0 - 0.10 * y / (floors * STOREY))
		return foot + Vector3(cos(a) * taper, y, sin(a) * taper)
	var line := [[0.0, 1.15], [0.12, 1.15], [0.12, 3.2], [0.30, 4.25], [0.50, 4.75], [0.70, 4.25], [0.88, 3.2], [0.88, 1.15], [1.0, 1.15]]
	for k in sides:
		var top := floors - gone[k]
		var tall := top * STOREY
		var stone := IVORY.darkened(rng.randf_range(0.0, 0.14))
		var rib := maxi(top, floors - gone[(k + sides - 1) % sides]) * STOREY + (0.0 if whole else rng.randf_range(0.5, 4.0))
		var across := [[-0.10, 1.0], [-0.07, 1.09], [0.07, 1.09], [0.10, 1.0]]
		for s in 3:      # the rib at the corner
			Masonry.quad(st, at.call(k + across[s][0], 0, across[s][1]), at.call(k + across[s][0], rib, across[s][1]), at.call(k + across[s + 1][0], rib, across[s + 1][1]), at.call(k + across[s + 1][0], 0, across[s + 1][1]), stone)
		Masonry.quad(st, at.call(k - 0.10, rib, 1.0), at.call(k - 0.07, rib, 1.09), at.call(k + 0.07, rib, 1.09), at.call(k + 0.10, rib, 1.0), stone)
		Masonry.quad(st, at.call(k, 0, 0.86), at.call(k, tall, 0.86), at.call(k + 1, tall, 0.86), at.call(k + 1, 0, 0.86), HOLLOW)
		for f in top:
			var y := f * STOREY
			Masonry.quad(st, at.call(k, y, 1.0), at.call(k, y + 1.15, 1.0), at.call(k + 1, y + 1.15, 1.0), at.call(k + 1, y, 1.0), stone)
			Masonry.quad(st, at.call(k, y + 1.15, 1.0), at.call(k, y + 1.15, 0.86), at.call(k + 1, y + 1.15, 0.86), at.call(k + 1, y + 1.15, 1.0), stone)
			if f % 4 == 0 and f > 0:
				Masonry.quad(st, at.call(k, y - 0.5, 1.0), at.call(k, y - 0.1, 1.12), at.call(k + 1, y - 0.1, 1.12), at.call(k + 1, y - 0.5, 1.0), stone.lightened(0.1))
				Masonry.quad(st, at.call(k, y - 0.1, 1.12), at.call(k, y + 0.2, 1.0), at.call(k + 1, y + 0.2, 1.0), at.call(k + 1, y - 0.1, 1.12), stone.lightened(0.1))
			if f == top - 1 and not whole and rng.randf() < 0.75:
				continue
			for q in line.size() - 1:
				var a: Array = line[q]
				var b: Array = line[q + 1]
				if a[0] == b[0]:
					Masonry.quad(st, at.call(k + a[0], y + a[1], 1.0), at.call(k + a[0], y + b[1], 1.0), at.call(k + a[0], y + b[1], 0.86), at.call(k + a[0], y + a[1], 0.86), stone)
				else:
					Masonry.quad(st, at.call(k + a[0], y + a[1], 1.0), at.call(k + a[0], y + STOREY, 1.0), at.call(k + b[0], y + STOREY, 1.0), at.call(k + b[0], y + b[1], 1.0), stone)
		var lid := [foot + Vector3(0, tall, 0), at.call(k, tall, 1.0), at.call(k + 1, tall, 1.0)]
		for v: Vector3 in lid:
			st.set_normal(Vector3.UP)
			st.set_color(stone)
			st.add_vertex(v)
		var o := (floors - gone[(k + 1) % sides]) * STOREY
		if not is_equal_approx(o, tall):
			Masonry.quad(st, foot + Vector3(0, tall, 0), foot + Vector3(0, o, 0), at.call(k + 1, o, 1.0), at.call(k + 1, tall, 1.0), HOLLOW.lightened(0.12))
	if whole:
		Masonry.lathe(st, foot + Vector3(0, floors * STOREY - 0.9, 0), [[0.0, r * 0.90], [0.5, r * 1.06], [0.9, r * 1.06], [0.901, 0.0]], IVORY, sides * 2)


func _city() -> void:
	for i in TOWERS.size():
		var t: Array = TOWERS[i]
		var st := _begin()
		_tower(st, i)
		_mesh(st.commit(), _stone)
		var hull := CylinderShape3D.new()
		hull.radius = t[2]
		hull.height = t[3] * STOREY * (1.0 if t[5] else 0.80)
		solid(hull, foot_of(i) + Vector3(0, hull.height / 2.0, 0))
	# Bits of it that have come down: arches, and pieces of wall.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var st := _begin()
	for i in 60:
		var x := rng.randf_range(-430, 430)
		var z := rng.randf_range(-380, 400)
		var y := ground(x, z)
		if y < 1.0 or _steep(x, z) > 0.5 or not _clear(x, z, 5.0):
			continue
		var turn := Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12)), Vector3(x, y - 1.0, z))
		var span := rng.randf_range(7.0, 13.0)
		if i % 3 == 0:
			for s: float in [-1.0, 1.0]:
				Masonry.box(st, turn * Transform3D(Basis(), Vector3(s * span / 2.0, 4.0, 0)), Vector3(1.8, 8.0 + s, 2.0), IVORY)
			var line := Masonry.ogive(span, span * 0.62, 6)
			Masonry.rib(st, turn * Transform3D(Basis(), Vector3(0, 7.6, 0)), line.slice(0, line.size() if i % 2 == 0 else 8), 1.3, 1.7, IVORY)
		else:
			Masonry.box(st, turn * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.5, 0.5)), Vector3(0, 1.0, 0)), Vector3(span * 0.7, rng.randf_range(2.0, 5.0), 1.6), IVORY.darkened(0.08))
	_mesh(st.commit(), _stone)


## Whether nothing else is standing there.
func _clear(x: float, z: float, r: float) -> bool:
	for t: Array in TOWERS:
		if Vector2(x - t[0], z - t[1]).length() < t[2] * 1.1 + r:
			return false
	if Vector2(x - HOME.x, z - HOME.z).length() < 46.0 + r or Vector2(x - FLATS[4][0], z - FLATS[4][1]).length() < 15.0 + r:
		return false
	for s in 9:
		var on := SHIP + Basis(Vector3.UP, SHIP_TURN) * Vector3(-96.0 + s * 24.0, 0, 0)
		if Vector2(x - on.x, z - on.z).length() < 15.0 + r:
			return false
	return true


func ring_at() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.10) * Basis(Vector3.BACK, 0.05), Vector3(gorge(RING_Z), RING - 3.0, RING_Z))


## It stands in the river with its feet wet, and it isn't a door to anything that one can see.
func _great_ring() -> void:
	var turn := ring_at()
	var st := _begin()
	var parts := 72
	for band: Array in [[RING, 3.4, 5.6, IVORY], [RING + 3.7, 0.7, 7.4, IVORY.lightened(0.12)], [RING - 3.6, 0.6, 6.6, IVORY.lightened(0.12)]]:
		for i in parts:
			if band[0] > RING and i % 24 in [5, 6, 7]:
				continue
			var p := func(k: float, out: float, z: float) -> Vector3:
				return turn * Vector3(cos(k * TAU / parts) * out, sin(k * TAU / parts) * out, z)
			var a: float = band[0] - band[1]
			var b: float = band[0] + band[1]
			var d: float = band[2] / 2.0
			band[3] = IVORY.lightened(0.06).darkened(0.30 * fposmod(sin((i / 3) * 12.9898 + band[1] * 4.0) * 43758.5, 1.0))
			Masonry.quad(st, p.call(i, a, d), p.call(i, b, d), p.call(i + 1, b, d), p.call(i + 1, a, d), band[3])
			Masonry.quad(st, p.call(i + 1, a, -d), p.call(i + 1, b, -d), p.call(i, b, -d), p.call(i, a, -d), band[3])
			Masonry.quad(st, p.call(i, b, d), p.call(i, b, -d), p.call(i + 1, b, -d), p.call(i + 1, b, d), band[3])
			Masonry.quad(st, p.call(i, a, -d), p.call(i, a, d), p.call(i + 1, a, d), p.call(i + 1, a, -d), band[3])
	for i in 18:       # marks, cut in the face of it
		var a := i * TAU / 18.0
		Masonry.box(st, turn * Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a) * RING, sin(a) * RING, 0)), Vector3(3.6, [0.8, 1.8, 1.2][i % 3], 6.3), IVORY.lightened(0.2))
	_mesh(st.commit(), _ring_stone)
	for i in 24:
		var a := i * TAU / 24.0
		var hull := BoxShape3D.new()
		hull.size = Vector3(7.4, 10.4, 6.6)
		solid(hull, Vector3.ZERO).transform = turn * Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a) * RING, sin(a) * RING, 0))


# ---- what lies across the gorge ----

## How wide and how high she is, that far along: 0 at the tail, which has gone, and 1 at the nose.
static func _girth(t: float) -> Vector2:
	var w := lerpf(6.4, 10.4, smoothstep(0.0, 0.42, t)) * (1.0 - 0.94 * pow(smoothstep(0.60, 1.0, t), 1.7))
	return Vector2(w, w * 0.86)


static func _keel(t: float) -> Vector3:
	return Vector3((t - 0.5) * LONG, -FLOOR + 3.0 * pow(maxf(t - 0.72, 0.0) / 0.28, 2.0), 0)


## A point on the outside of her: how far along, and which way round.
static func _skin(t: float, a: float, out := 1.0) -> Vector3:
	var g := _girth(t) * out
	return _keel(t) + Vector3(0, sin(a) * g.y, cos(a) * g.x)


## A point aboard, from the middle of the place. Her floor is at 0.
func aboard(p: Vector3) -> Vector3:
	return _ship.transform * p


func _wreck() -> void:
	_ship = Node3D.new()
	_ship.transform = Transform3D(Basis(Vector3.UP, SHIP_TURN), SHIP)
	add_child(_ship)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var rows := 88
	var sides := 32
	var hurt := FastNoiseLite.new()
	hurt.frequency = 0.11
	hurt.seed = 9
	var st := _begin()
	for i in rows:
		var t := i / float(rows)
		for k in sides:
			var a := (k + 0.5) * TAU / sides
			var up := sin(a)
			var y := _keel(t).y + _girth(t).y * up
			var open := hurt.get_noise_2d(i * 1.5, k * 1.2) > lerpf(0.36, 0.05, smoothstep(0.2, 0.9, up))
			if t < 0.05 and hurt.get_noise_2d(k * 4.0, 7.0) + t * 14.0 < 0.45:
				open = true
			if t > 0.30 and t < 0.56 and up > 0.62:
				open = true
			if up < -0.42:
				open = open and rng.randf() < 0.25
			if t > 0.738 and t < 0.79 and y > -0.4 and y < 4.4:      # the way out, at the other end
				open = true
			if open:
				continue
			var paint := GOLD if absf(up) < 0.10 or k in [6, 9] else WHITE.darkened(rng.randf_range(0.0, 0.05))
			for q: Array in [[i, k], [i, k + 1], [i + 1, k], [i + 1, k], [i, k + 1], [i + 1, k + 1]]:
				var on := _skin(q[0] / float(rows), q[1] * TAU / sides)
				st.set_normal((on - _keel(q[0] / float(rows))).normalized())
				st.set_color(paint)
				st.add_vertex(on)
	var d := Vector3(0.24, 0, 0)
	for i in range(0, rows, 5):        # her ribs, some of which are all there is
		var t := i / float(rows)
		for k in sides:
			var a0 := _skin(t, k * TAU / sides, 0.985)
			var a1 := _skin(t, (k + 1) * TAU / sides, 0.985)
			var b0 := _skin(t, k * TAU / sides, 0.90)
			var b1 := _skin(t, (k + 1) * TAU / sides, 0.90)
			Masonry.quad(st, b0 + d, a0 + d, a1 + d, b1 + d, GOLD)
			Masonry.quad(st, b1 - d, a1 - d, a0 - d, b0 - d, GOLD)
			Masonry.quad(st, b0 - d, b0 + d, b1 + d, b1 - d, GOLD)
			Masonry.quad(st, a0 + d, a0 - d, a1 - d, a1 + d, GOLD)
	var boards := _begin()
	for i in range(1, rows - 8):       # her floor, from end to end. They've worn it smooth
		var t := (i + 0.5) / rows
		var reach := _girth(t).x * sqrt(maxf(1.0 - pow(_keel(t).y / _girth(t).y, 2.0), 0.05)) * 0.93
		var shade := rng.randf_range(0.0, 0.25)
		for k in 4:        # it's built lying on its side, so that the grain runs along the boards
			Masonry.box(boards, Transform3D(Basis(), Vector3((t - 0.5) * LONG + (k - 1.5) * LONG / rows / 4.0, 0, -0.15 - 0.012 * ((i + k) % 3))), Vector3(LONG / rows / 4.0 - 0.025, reach * 2.0, 0.3), Color("a58a66").darkened(shade + 0.07 * ((i * 3 + k * 5) % 4)))
	var hold := StaticBody3D.new()
	_ship.add_child(hold)
	for part: MeshInstance3D in [_mesh(st.commit(), _plate, true, _ship), _mesh(boards.commit(), _planks(0.30, 0.10), true, _ship)]:
		var col := CollisionShape3D.new()
		col.shape = part.mesh.create_trimesh_shape()
		col.shape.backface_collision = true
		if hold.get_child_count() == 1:
			part.rotation.x = -PI / 2.0
			col.rotation.x = -PI / 2.0
		hold.add_child(col)
	# Her wings, in long gold-edged vanes: one down over the edge, one still up.
	var vanes := _begin()
	for i in 9:
		var root := _keel(0.36 + i * 0.030) + Vector3(0, 4.0, 8.0)
		_vane(vanes, root, Vector3(-0.95 + i * 0.13, -0.30 - 0.05 * i, 1.0), 44.0 + 17.0 * sin(i * 0.36 + 0.3) - (14.0 if i in [2, 6] else 0.0), 0.62, rng)
	for i in 8:
		var root := _keel(0.36 + i * 0.034) + Vector3(0, 5.0, -7.4)
		_vane(vanes, root, Vector3(-0.80 + i * 0.07, 1.05 - i * 0.055, -0.62), 40.0 + 20.0 * sin(i * 0.42 + 0.2) - (16.0 if i in [1, 5] else 0.0), 0.30, rng)
	for i in 5:         # and what was her tail, sticking up out of the trees
		_vane(vanes, Vector3(-74.0 + i * 1.8, 7.0, (i - 2) * 2.0), Vector3(-0.55, 1.0, (i - 2) * 0.20), 25.0 - absf(i - 2) * 4.0, 0.2, rng)
	var tip := _keel(1.0)
	for i in 7:         # a crest at her nose
		var a := (i - 3) * 0.30
		Loft.skin(vanes, [[tip + Vector3(-7.0, 1.2, sin(a) * 3.0), 0.5, 0.3, GOLD, GOLD], [tip + Vector3(-2.0, 3.6 + cos(a) * 2.0, sin(a) * 5.0), 0.42, 0.24, GOLD, WHITE], [tip + Vector3(-1.5, 6.0 + cos(a) * 5.0, sin(a) * 8.5), 0.05, 0.05, WHITE, WHITE]], 8)
	_mesh(vanes.commit(), _plate, true, _ship)
	for s: float in [-1.0, 1.0]:       # and most of a name
		var name_ := Label3D.new()
		name_.text = "N  E  V  E  L" if s > 0.0 else "E  V  E  L  L"
		name_.font = UiKit.heading_font()
		name_.font_size = 200
		name_.pixel_size = 0.019
		name_.outline_size = 0
		name_.modulate = Color("8a6a30")
		name_.shaded = true
		name_.double_sided = false
		name_.position = _skin(0.64, 0.30 if s > 0.0 else PI - 0.30, 1.02) + Vector3(0, 0, 0.12 * s)
		name_.rotation = Vector3(-0.34, 0.0 if s > 0.0 else PI, 0)
		_ship.add_child(name_)


## One long feather of a wing: a rib, and a blade on each side of it that droops.
func _vane(st: SurfaceTool, root: Vector3, way: Vector3, long: float, droop: float, rng: RandomNumberGenerator) -> void:
	way = way.normalized()
	var pts := []
	for k in 9:
		var u := k / 8.0
		pts.append(root + way * long * u - Vector3(0, droop * long * 0.42 * u * u, 0))
	var flat := way.cross(Vector3.UP if absf(way.y) < 0.6 else Vector3.RIGHT).normalized()
	for k in 8:
		var a: Vector3 = pts[k]
		var b: Vector3 = pts[k + 1]
		var wa := 2.9 * sin((k / 8.0 * 0.86 + 0.14) * PI) + 0.35
		var wb := 2.9 * sin(((k + 1) / 8.0 * 0.86 + 0.14) * PI) + 0.02
		var lift := (b - a).cross(flat).normalized() * 0.5
		for s: float in [-1.0, 1.0]:
			if k > 3 and rng.randf() < 0.16:
				continue
			Masonry.quad(st, a, b, b + flat * s * wb - lift, a + flat * s * wa - lift, WHITE.darkened(rng.randf_range(0.02, 0.10)))
	Loft.skin(st, [[pts[0], 0.62, 0.62, GOLD, GOLD], [pts[3], 0.44, 0.44, GOLD, GOLD], [pts[6], 0.26, 0.26, GOLD, GOLD], [pts[8], 0.04, 0.04, GOLD, GOLD]], 6)


## Sawn wood, for what they've built.
func _planks(size: float, along: float) -> ShaderMaterial:
	var mat: ShaderMaterial = _bark.duplicate()
	mat.set_shader_parameter("size", size)
	mat.set_shader_parameter("along", along)
	mat.set_shader_parameter("rough", 0.7)
	mat.set_shader_parameter("moss", 0.0)
	return mat


# ---- where they live ----

func _home() -> void:
	var st := _begin()
	var bark := Color("7a6248")
	var dark := Color("5c4834")
	var line := [[Vector3(0, -2, 0), 7.6], [Vector3(0.2, 2.5, 0), 6.0], [Vector3(0.6, 8, 0.4), 4.9], [Vector3(-0.4, 19, 1.0), 4.1], [Vector3(0.5, 28, 0.4), 3.5], [Vector3(1.6, 36, -0.6), 2.0], [Vector3(0.6, 44, 0.8), 0.6]]
	var rows := []
	for i in line.size() - 1:
		for j in 5:
			var t := j / 5.0
			var d: Array = line[mini(i + 2, line.size() - 1)]
			var c: Array = line[maxi(i - 1, 0)]
			var middle: Vector3 = TREE + line[i][0].cubic_interpolate(line[i + 1][0], c[0], d[0], t)
			var r := cubic_interpolate(line[i][1], line[i + 1][1], c[1], d[1], t)
			var row := []
			for k in 37:      # not quite round: it has grown in ropes
				var a := k * TAU / 36.0
				row.append(middle + Vector3(cos(a), 0, sin(a)) * r * (1.0 + 0.05 * sin(a * 7.0 + middle.y * 0.12) + 0.03 * sin(a * 11.0 - middle.y * 0.2)))
			rows.append(row)
	var wood := _begin()
	for i in rows.size() - 1:
		for k in 36:
			for q: Vector3 in [rows[i][k], rows[i + 1][k + 1], rows[i][k + 1], rows[i][k], rows[i + 1][k], rows[i + 1][k + 1]]:
				wood.set_color(bark)
				wood.add_vertex(q)
	wood.index()
	wood.generate_normals()
	_mesh(wood.commit(), _bark)
	var rng := RandomNumberGenerator.new()
	rng.seed = 61
	for i in 11:         # roots, some of them tall enough to walk under
		var a := i * TAU / 11.0 + rng.randf_range(-0.15, 0.15)
		var out := Vector3(cos(a), 0, sin(a))
		var far := rng.randf_range(12.0, 19.0)
		var aside := out.cross(Vector3.UP) * rng.randf_range(-2, 2)
		Loft.skin(st, [[TREE + out * 3.2 + Vector3(0, 11.0, 0), 0.9, 1.0, bark, dark], [TREE + out * 4.6 + Vector3(0, 6.6, 0), 1.45, 1.7, bark, dark], [TREE + out * 7.4 + aside * 0.3 + Vector3(0, 2.7, 0), 1.25, 1.7, bark, dark], [TREE + out * far * 0.76 + aside + Vector3(0, 0.7, 0), 0.85, 1.05, bark, dark], [TREE + out * far + aside * 0.4 + Vector3(0, -0.8, 0), 0.35, 0.4, dark, dark]], 11, false)
	var limbs := []
	for i in 9:          # each leaves the trunk where it's still thick, bends up, and forks
		var a := i * TAU / 9.0 + 0.2
		var up := rng.randf_range(24.0, 32.0)
		var tip := TREE + Vector3(cos(a) * rng.randf_range(17, 25), up + rng.randf_range(9, 14), sin(a) * rng.randf_range(17, 25))
		var out := Vector3(cos(a), 0, sin(a))
		var from := TREE + out * 1.6 + Vector3(0, up - 8.0 + 3.0 * (i % 3), 0)
		var elbow := from.lerp(tip, 0.42) + Vector3(0, rng.randf_range(-1.6, 0.4), 0) + out.cross(Vector3.UP) * rng.randf_range(-1.8, 1.8)
		var fork := from.lerp(tip, 0.72) + Vector3(0, 0.8, 0)
		Loft.skin(st, [[from, 2.1, 2.3, bark, dark], [from.lerp(elbow, 0.45) + Vector3(0, -0.3, 0), 1.45, 1.55, bark, dark], [elbow, 1.10, 1.15, bark, dark], [fork, 0.72, 0.72, bark, dark], [tip, 0.18, 0.18, dark, dark]], 11, false)
		for side: float in [-1.0, 1.0]:
			var end := tip + out.cross(Vector3.UP) * side * rng.randf_range(5.0, 8.0) + Vector3(0, rng.randf_range(-2.0, 2.5), 0) - out * 3.0
			var root := elbow.lerp(fork, 0.35 if side < 0.0 else 0.8)
			Loft.skin(st, [[root, 0.62, 0.62, bark, dark], [root.lerp(end, 0.5) + Vector3(0, 0.9, 0), 0.40, 0.40, bark, dark], [end, 0.10, 0.10, dark, dark]], 7, false)
		limbs.append(tip)
	_mesh(st.commit(), _bark)
	var trunk := CylinderShape3D.new()
	trunk.radius = 5.6
	trunk.height = 34.0
	solid(trunk, TREE + Vector3(0, 16, 0))
	var crown := TreeKit.begin()
	var mid := TREE + Vector3(0, 36, 0)
	var flat := Vector3(1.15, 0.62, 1.15)
	for tip: Vector3 in limbs:
		for q in 4:
			TreeKit.puff(crown, rng, tip + Vector3(rng.randf_range(-7, 7), rng.randf_range(-2, 6), rng.randf_range(-7, 7)), rng.randf_range(5.0, 7.2), mid, Color("2f5a26"), Color("9cc454"), 34, flat)
	for q in 11:
		TreeKit.puff(crown, rng, mid + Vector3(rng.randf_range(-13, 13), rng.randf_range(4, 13), rng.randf_range(-13, 13)), rng.randf_range(6.0, 8.0), mid, Color("2f5a26"), Color("aed05c"), 36, flat)
	_mesh(crown.commit(), TreeKit.material("leaf", 0.0, false))


## Where each of their houses is: round the open ground, looking in.
static func house(i: int) -> Vector3:
	return HOME + Vector3(cos(DOORS[i]) * 35.0, 0, sin(DOORS[i]) * 35.0)


## A great leaf laid on a roof: arched across, bent over its own weight, with a rib down the middle.
static func _thatch(st: SurfaceTool, top: Vector3, tip: Vector3, wide: float, up: Vector3, colour: Color) -> void:
	var way := tip - top
	var side := way.cross(up).normalized()
	var rise := side.cross(way).normalized()
	const LENGTHS := [[0.0, 0.42], [0.28, 0.86], [0.58, 1.0], [0.82, 0.62], [1.0, 0.0]]
	var on := func(i: int, x: float) -> Array:
		var u: float = LENGTHS[i][0]
		var half: float = wide * LENGTHS[i][1]
		var p := top + way * u + side * x * half + rise * (sin(u * PI) * 0.34 - absf(x) * half * 0.34 + (0.04 if x == 0.0 else 0.0)) - up * u * u * 0.22
		return [p, (rise + side * x * 0.75 + way.normalized() * (u - 0.4) * 0.5).normalized(), colour.lightened(0.16) if x == 0.0 else colour.darkened((0.20 if (i + int(x * 2.0 + 2.0)) % 2 else 0.05) + absf(x) * 0.12)]
	for i in 4:
		for k in 4:
			var x0 := k * 0.5 - 1.0
			for q: Array in [on.call(i, x0), on.call(i, x0 + 0.5), on.call(i + 1, x0), on.call(i + 1, x0), on.call(i, x0 + 0.5), on.call(i + 1, x0 + 0.5)]:
				st.set_normal(q[1])
				st.set_color(q[2])
				st.add_vertex(q[0])


func _houses() -> void:
	var st := _begin()
	var walls := _begin()
	var roof := _begin()
	var wood := Color("b89a70")
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for i in DOORS.size():
		var foot := house(i)
		var r := 3.9 - 0.25 * (i % 3)
		var toward := (HOME - foot).normalized()
		var yaw := atan2(toward.x, toward.z)
		Masonry.lathe(st, foot - Vector3(0, 0.4, 0), [[0.0, r + 0.5], [0.50, r + 0.5], [0.55, r + 0.44], [0.551, r]], IVORY.darkened(0.25), 28)
		Masonry.lathe(walls, foot, [[0.1, r], [1.7, r * 1.035], [3.3, r * 1.0]], wood, 36)
		for k in 14:          # posts, but not across a door or a window
			var a := yaw + (k + 0.5) * TAU / 14.0
			if absf(wrapf(a - yaw, -PI, PI)) < 0.95:
				a = yaw + [0.36, -0.36, 0.88, -0.88][[0, 13, 1, 12].find(k)] if k in [0, 1, 12, 13] else a
			var lean := Basis(Vector3.UP, a)
			var post := foot + lean * Vector3(0, 0, r + 0.06)
			Loft.skin(walls, [[post + Vector3(0, 0.05, 0), 0.17, 0.17, wood.darkened(0.42), wood.darkened(0.42)], [post + lean * Vector3(rng.randf_range(-0.05, 0.05), 1.7, 0.09), 0.12, 0.12, wood.darkened(0.36), wood.darkened(0.36)], [post + lean * Vector3(0, 3.35, 0.02), 0.14, 0.14, wood.darkened(0.42), wood.darkened(0.42)]], 7, false, 0.0, 2)
		for y: float in [0.62, 3.05]:      # withies, bound round it
			for k in 40:
				var a := k * TAU / 40.0
				if y < 2.0 and absf(wrapf(a + 0.08 - yaw, -PI, PI)) < 0.32:
					continue
				var p := foot + Vector3(sin(a), 0, cos(a)) * (r * 1.02 + 0.05) + Vector3(0, y + 0.03 * sin(k * 2.0), 0)
				var q := foot + Vector3(sin(a + TAU / 40.0), 0, cos(a + TAU / 40.0)) * (r * 1.02 + 0.05) + Vector3(0, y + 0.03 * sin(k * 2.0 + 2.0), 0)
				Masonry.box(walls, Transform3D(Basis.looking_at(q - p, Vector3.UP), (p + q) / 2.0), Vector3(0.09, 0.13, p.distance_to(q) * 1.06), wood.darkened(0.30))
		Masonry.lathe(roof, foot, [[3.2, r + 0.25], [5.0, r * 0.62], [7.3, 0.15], [7.6, 0.0]], Color("33421f"), 20)
		for k in 7:       # a roof of great leaves, laid like scales
			var out := (r + 1.5) * (1.0 - k * 0.142)
			var y := 2.62 + k * 0.76
			var leaves := 17 - k * 2
			for q in leaves:
				var a := (q + 0.5 * (k % 2)) * TAU / leaves + rng.randf_range(-0.05, 0.05)
				var o := Vector3(cos(a), 0, sin(a))
				var c := Color("4f6f34").lerp(Color("8c9a4c"), rng.randf()).lerp(Color("9a7c44"), 0.35 if rng.randf() < 0.16 else 0.0)
				_thatch(roof, foot + o * maxf(out - 1.95, 0.10) + Vector3(0, y + 1.75, 0), foot + o * out + Vector3(0, y - rng.randf_range(0.0, 0.16), 0), TAU * out / leaves * 0.66 + 0.10, (Vector3.UP + o * 0.8).normalized(), c)
		Loft.skin(walls, [[foot + Vector3(0, 6.9, 0), 0.34, 0.34, wood, wood], [foot + Vector3(0.05, 7.9, 0), 0.16, 0.16, wood, wood], [foot + Vector3(0.22, 8.5, 0.1), 0.02, 0.02, wood, wood]], 8, false, 0.0, 2)
		var door := Transform3D(Basis(Vector3.UP, yaw), foot + toward * (r + 0.06))
		for k in 5:        # a door of five boards
			Masonry.box(walls, door * Transform3D(Basis(), Vector3((k - 2) * 0.262, 1.1, 0.05 + 0.012 * (k % 2))), Vector3(0.25, 2.2, 0.16), Color("7a5a3c").darkened(0.08 * (k % 3)))
		for y: float in [0.55, 1.65]:
			Masonry.box(walls, door * Transform3D(Basis(), Vector3(0, y, 0.15)), Vector3(1.2, 0.13, 0.06), Color("4a3a2c"))
		Masonry.lathe(st, door * Vector3(0.42, 1.08, 0.19), [[-0.05, 0.0], [-0.04, 0.045], [0.04, 0.045], [0.05, 0.0]], GOLD, 8)
		Masonry.rib(walls, door * Transform3D(Basis(), Vector3(0, 1.2, 0.1)), Masonry.ogive(1.4, 1.25, 8), 0.20, 0.34, wood.darkened(0.12))
		for s: float in [-1.0, 1.0]:
			Masonry.box(walls, door * Transform3D(Basis(), Vector3(0.80 * s, 0.7, 0.1)), Vector3(0.20, 1.6, 0.34), wood.darkened(0.12))
			var aside := Basis(Vector3.UP, yaw + s * 0.62)
			var middle := Transform3D(aside, foot + aside * Vector3(0, 1.8, r * 1.035 + 0.03))
			for k in 16:       # a round window, with a cross in it
				var a := k * TAU / 16.0
				Masonry.box(walls, middle * Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a) * 0.50, sin(a) * 0.50, 0.04)), Vector3(0.13, 0.215, 0.20), wood.darkened(0.20))
			Masonry.box(walls, middle * Transform3D(Basis(), Vector3(0, 0, 0.07)), Vector3(0.05, 0.92, 0.06), wood.darkened(0.45))
			Masonry.box(walls, middle * Transform3D(Basis(), Vector3(0, 0, 0.07)), Vector3(0.92, 0.05, 0.06), wood.darkened(0.45))
			var pane := MeshInstance3D.new()
			pane.mesh = CylinderMesh.new()
			pane.mesh.top_radius = 0.46
			pane.mesh.bottom_radius = 0.46
			pane.mesh.height = 0.05
			pane.mesh.radial_segments = 20
			pane.mesh.rings = 1
			pane.material_override = Palette.toon(Color("ffc97a"), 1.0, true)
			pane.transform = middle * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, 0.02))
			add_child(pane)
		var hull := CylinderShape3D.new()
		hull.radius = r + 0.1
		hull.height = 5.0
		solid(hull, foot + Vector3(0, 2.5, 0))
	_mesh(walls.commit(), _planks(0.42, 0.12))
	_mesh(roof.commit(), _paint)
	# A ring of flat stones in the middle, for whoever comes down on it, and a way to the great wreck.
	for i in 40:
		var a := i * TAU / 20.0
		var r := 11.0 if i < 20 else 7.0
		Masonry.box(st, Transform3D(Basis(Vector3.UP, -a + 0.1), HOME + Vector3(cos(a) * r, -0.02, sin(a) * r)), Vector3(1.5, 0.16, 2.6 if i < 20 else 1.6), IVORY.darkened(0.1 + 0.1 * (i % 3)))
	var to := aboard(Vector3(LONG * 0.265, 0, 13))
	for i in 24:
		var p := HOME.lerp(Vector3(to.x, LEVEL, to.z), 0.14 + i * 0.037)
		Masonry.box(st, Transform3D(Basis(Vector3.UP, i * 1.7), p + Vector3(sin(i * 2.1) * 0.7, -0.03, cos(i * 1.3) * 0.7)), Vector3(1.5, 0.16, 1.1), IVORY.darkened(0.12))
	var trodden: ShaderMaterial = _stone.duplicate()
	trodden.set_shader_parameter("green", 0.25)
	_mesh(st.commit(), trodden)


# ---- green things ----

## Many of one thing, in squares, so that what's behind her isn't drawn.
func _patches(mesh: Mesh, items: Array, mat: Material, side: float, until := 0.0, shadows := false, from := 0.0) -> void:
	var squares := {}
	for one: Array in items:
		var o: Vector3 = one[0].origin
		squares.get_or_add(Vector2i(floori(o.x / side), floori(o.z / side)), []).append(one)
	for key: Vector2i in squares:
		var c := Vector3((key.x + 0.5) * side, squares[key][0][0].origin.y, (key.y + 0.5) * side)
		var mmi := many(mesh, squares[key].map(func(one: Array) -> Array: return [Transform3D(one[0].basis, one[0].origin - c), one[1]]), mat, shadows)
		mmi.position = c
		if until > 0.0:
			mmi.visibility_range_end = until
		if from > 0.0:
			mmi.visibility_range_begin = from


static func _tree_mesh(seed: int) -> ArrayMesh:
	return TreeKit.tree(seed, Color("6a5a44"), 10.0, 9, 4.4, 2.5, Color(0.48, 0.56, 0.44, 0), Color(0.98, 1.0, 0.86, 0), 15)


## The same tree, a long way off: four lumps and a stick.
static func _far_tree() -> ArrayMesh:
	var st := TreeKit.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	TreeKit.limb(st, [Vector3(0, -0.5, 0), Vector3(0, 8, 0)], 0.8, 0.5, Color("6a5a44"), Color("6a5a44"), 4)
	for i in 4:
		var a := i * TAU / 3.0
		TreeKit.puff(st, rng, Vector3(cos(a) * 2.6, 8.4, sin(a) * 2.6) if i < 3 else Vector3(0, 10.6, 0), 3.4, Vector3(0, 8, 0), Color(0.48, 0.56, 0.44, 0), Color(0.98, 1.0, 0.86, 0), 6, Vector3(1.1, 0.72, 1.1))
	return st.commit()


static func _palm_mesh() -> ArrayMesh:
	var st := TreeKit.begin()
	var top := Vector3(1.5, 8.2, 0.3)
	TreeKit.limb(st, [Vector3(0, -0.4, 0), Vector3(0.2, 2.6, 0.1), Vector3(0.8, 5.6, 0.2), top], 0.30, 0.17, Color("7a6248"), Color("a58a66"), 7)
	for i in 13:
		var a := i * 2.4
		var lift := 0.75 - i * 0.075
		var out := Vector3(cos(a), 0, sin(a))
		var side := out.cross(Vector3.UP)
		var last := top
		for k in 12:
			var u := (k + 1) / 12.0
			var on := top + out * 3.9 * u + Vector3(0, lift * 3.4 * u - 3.9 * u * u, 0)
			var broad := 1.05 * sin(PI * (0.12 + 0.86 * u)) + 0.06
			var c := Color("4d8a30").lerp(Color("b4cc58"), u * 0.7 + 0.1 * (i % 3))
			for s: float in [-1.0, 1.0]:
				var tip := last.lerp(on, 0.9) + side * s * broad + out * 0.35 - Vector3(0, 0.34 * broad, 0)
				for v: Array in [[last, c.darkened(0.25)], [last.lerp(on, 0.62), c.darkened(0.15)], [tip, c]]:
					TreeKit._vertex(st, v[0], (Vector3.UP + out * 0.4).normalized(), v[1], Vector2.ZERO, Vector2.ZERO)
			last = on
	return st.commit()


## A curtain of something with small leaves, up to ten metres of it.
static func _vine_mesh() -> ArrayMesh:
	var st := TreeKit.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 15
	for strand in 5:
		var n := int(rng.randf_range(4.0, 10.0) / 0.75)
		for i in n:
			var c := Vector3((strand - 2) * 0.75 + sin(i * 0.7 + strand) * 0.25, -i * 0.75, 0.18 * sin(strand * 2.0) + 0.2)
			var size := lerpf(0.78, 0.34, i / float(n))
			var a := rng.randf_range(-0.7, 0.7)
			var u := Vector3(cos(a), 0, sin(a)) * size
			var w := Vector3(0, 1, 0.25).normalized() * size
			var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
			var on := [c - u - w, c + u - w, c + u + w, c - u + w]
			var shade := rng.randf_range(0.6, 1.15)
			var luck := rng.randf()
			for q: int in [0, 1, 2, 0, 2, 3]:
				TreeKit._vertex(st, on[q], Vector3(0, 0.35, 0.94), Color(shade, shade, shade, 0), uv[q], Vector2(1, luck))
	return st.commit()


func _green(rng: RandomNumberGenerator) -> Color:
	return Color("4f8030").lerp(Color("9db848"), rng.randf()).lerp(Color("2f6a3a"), rng.randf() * 0.5)


func _forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var trees := []
	var palms := []
	for i in 9500:
		var x := rng.randf_range(-560, 560)
		var z := rng.randf_range(-500, 500)
		var y := ground(x, z)
		if y < 2.0 or _steep(x, z) > 1.0 or not _clear(x, z, 3.0):
			continue
		var turn := Basis(Vector3.UP, rng.randf() * TAU)
		if y < 11.0 and z > 60.0 and rng.randf() < 0.75:
			if rng.randf() < 0.55:
				palms.append([Transform3D(turn.scaled(Vector3.ONE * rng.randf_range(0.8, 1.4)), Vector3(x, y - 0.2, z)), Color.WHITE])
			continue
		if _lie.get_noise_2d(x * 2.0 + 300.0, z * 2.0) < -0.18 and rng.randf() < 0.7:
			continue
		var big := rng.randf_range(0.85, 1.5) * (1.55 if rng.randf() < 0.22 else 1.0)
		trees.append([Transform3D(turn.scaled(Vector3(big, big * rng.randf_range(0.85, 1.15), big)), Vector3(x, y - 0.4, z)), _green(rng)])
	for i in TOWERS.size():         # they've got up on top of things, too
		var t: Array = TOWERS[i]
		if t[5]:
			continue
		for k in 12:
			var a := rng.randf() * TAU
			var r: float = t[2] * sqrt(rng.randf()) * 0.75
			trees.append([Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * rng.randf_range(0.5, 1.0)), foot_of(i) + Vector3(cos(a) * r, _top_side(i, a) - 0.3, sin(a) * r)), _green(rng)])
	for one: Array in [[0.20, 0.6], [0.29, 0.55], [0.62, 0.7], [0.70, 0.5], [0.77, 0.6]]:
		trees.append([Transform3D(Basis(Vector3.UP, one[0] * 9.0).scaled(Vector3.ONE * one[1]), aboard(_skin(one[0], PI / 2.0) + Vector3(0, -0.5, 0))), _green(rng)])
	for s in 2:
		_patches(_tree_mesh([3, 8][s]), trees.filter(func(t: Array) -> bool: return absi(int(t[0].origin.x)) % 2 == s), _leaf, 100.0, 210.0, true)
	_patches(_far_tree(), trees, _leaf, 100.0, 0.0, false, 210.0)
	_patches(_palm_mesh(), palms, _leaf, 140.0, 0.0, true)


func _growth() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90
	var vines := []
	for i in TOWERS.size():
		var t: Array = TOWERS[i]
		for k in int(t[2] * 5.0):
			var a := rng.randf() * TAU
			var top := _top_side(i, a)
			var y := top + 0.4 if rng.randf() < 0.55 and i != 1 else rng.randf_range(12.0, top - 5.0)
			var out := Vector3(cos(a), 0, sin(a))
			vines.append([Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)).scaled(Vector3(rng.randf_range(0.8, 1.5), rng.randf_range(0.8, 2.2), 1.0)), foot_of(i) + out * t[2] * (1.05 - 0.10 * y / (t[3] * STOREY)) + Vector3(0, y, 0)), _green(rng)])
	for i in 620:                    # over the lip of the gorge
		var z := rng.randf_range(-400.0, 170.0)
		var s := 1.0 if rng.randf() < 0.5 else -1.0
		var x := gorge(z) + s * (half(z) + rng.randf_range(4.0, 17.0))
		if ground(x, z) < 14.0:
			continue
		vines.append([Transform3D(Basis(Vector3.UP, -s * PI / 2.0).scaled(Vector3(rng.randf_range(1.0, 2.2), rng.randf_range(1.0, 2.4), 1.0)), Vector3(x - s * 1.6, ground(x, z) + 0.8, z)), _green(rng)])
	for i in 110:                    # and off the wreck
		var a := rng.randf_range(-0.7, 0.5)
		var far := rng.randf() < 0.5
		vines.append([_ship.transform * Transform3D(Basis(Vector3.UP, PI if far else 0.0).scaled(Vector3(rng.randf_range(0.8, 1.6), rng.randf_range(0.6, 1.7), 1.0)), _skin(rng.randf_range(0.04, 0.90), PI - a if far else a)), _green(rng)])
	for i in 46:
		var a := rng.randf_range(0.25, PI - 0.25)
		var s := 1.0 if rng.randf() < 0.5 else -1.0
		vines.append([ring_at() * Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI).scaled(Vector3(1.1, rng.randf_range(0.5, 1.5), 1.0)), Vector3(cos(a) * RING, sin(a) * RING - 2.0, s * 3.2)), _green(rng)])
	_patches(_vine_mesh(), vines, _leaf_still(), 120.0, 420.0)
	var grass := []
	var ferns := []
	var bushes := []
	var blooms := []
	for spot: Array in [[HOME, 62.0, 8500], [Vector3(-150, 0, -84), 34.0, 1500], [Vector3(22, 0, -98), 30.0, 1500], [Vector3(150, 0, 332), 40.0, 900]]:
		for i in int(spot[2]):
			var p: Vector2 = Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * spot[1]
			var x: float = spot[0].x + p.x
			var z: float = spot[0].z + p.y
			var y := ground(x, z)
			if y < 3.0 or _steep(x, z) > 0.8 or _walked(x, z):
				continue
			var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.3)), Vector3(x, y - 0.03, z))
			var luck := rng.randf()
			if luck < 0.80:
				grass.append([xf, Color("a8c878").lerp(Color("d8dc88"), rng.randf())])
			elif luck < 0.90:
				blooms.append([xf, [Color("ffffff"), Color("ffd66b"), Color("ff9fb0"), Color("b9a4ff")][rng.randi() % 4]])
			elif p.length() > spot[1] * 0.55:
				if luck < 0.975:
					ferns.append([xf.scaled_local(Vector3.ONE * rng.randf_range(1.0, 2.2)), Color("e0f0c0")])
				else:
					bushes.append([xf.scaled_local(Vector3.ONE * rng.randf_range(1.2, 2.4)), _green(rng).lightened(0.15)])
	for i in 4200:                   # a rougher sort, wherever there's light
		var x := rng.randf_range(-430, 430)
		var z := rng.randf_range(-380, 420)
		var y := ground(x, z)
		if y < 3.0 or _steep(x, z) > 0.9 or not _clear(x, z, 1.0):
			continue
		ferns.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.6, 3.4)), Vector3(x, y - 0.05, z)), Color("d0e8a8")])
		if i % 3 == 0:
			bushes.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(2.0, 4.2)), Vector3(x + 2.0, ground(x + 2.0, z) - 0.1, z)), _green(rng).lightened(0.12)])
	var kit := Foliage.new()
	_patches(kit._grass_mesh(), grass, _low, 24.0, 70.0)
	_patches(kit._flower_mesh(), blooms, _low, 24.0, 90.0)
	_patches(kit._fern_mesh(), ferns, _low, 60.0, 130.0)
	_patches(kit._bush_mesh(), bushes, _leaf, 80.0, 240.0)
	kit.free()


func _leaf_still() -> ShaderMaterial:
	return TreeKit.material("leaf", 0.0, true)


## Where feet go, and nothing grows.
func _walked(x: float, z: float) -> bool:
	if Vector2(x - HOME.x, z - HOME.z).length() < 13.0 or Vector2(x - TREE.x, z - TREE.z).length() < 8.0:
		return true
	for i in DOORS.size():
		if Vector2(x - house(i).x, z - house(i).z).length() < 4.6:
			return true
	if Vector2(x - house(1).x, z - house(1).z - 6.0).length() < 5.0:
		return true
	var q := _ship.transform.affine_inverse() * Vector3(x, LEVEL, z)
	if absf(q.x) < LONG / 2.0 + 1.0 and absf(q.z) < 9.5:
		return true
	return false


# ---- water, and what comes off it ----

func _waterfalls() -> void:
	var st := _begin()
	for one: Array in FALLS:
		var z: float = one[0]
		var s: float = one[1]
		var pts := []
		for k in 40:
			var x := gorge(z) + s * (half(z) + 27.0 - k)
			if pts.is_empty() and ground(x, z) - ground(x - s * 2.0, z) < 1.6:
				continue
			pts.append(Vector3(x - s * 0.8, maxf(ground(x, z), -0.2) + 0.7, z))
			if ground(x, z) < 0.0:
				break
		var run := 0.0
		for k in pts.size() - 1:
			var a: Vector3 = pts[k]
			var b: Vector3 = pts[k + 1]
			var la := Vector3(0, 0, one[2] * lerpf(0.50, 0.85, k / 20.0))
			var lb := Vector3(0, 0, one[2] * lerpf(0.50, 0.85, (k + 1) / 20.0))
			var next := run + a.distance_to(b)
			for v: Array in [[a - la, 0.0, run], [b - lb, 0.0, next], [a + la, 1.0, run], [a + la, 1.0, run], [b - lb, 0.0, next], [b + lb, 1.0, next]]:
				st.set_uv(Vector2(v[1], v[2]))
				st.set_uv2(Vector2(z * 0.013, 0))
				st.set_normal(Vector3(-s, 0, 0))
				st.add_vertex(v[0])
			run = next
	_mesh(st.commit(), _falls, false)


func _banks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var items := []
	var add := func(at: Vector3, broad: float, tall: float, thick: float) -> void:
		items.append([Transform3D(Basis.from_scale(Vector3(broad, tall, 1)), at), Color(thick, rng.randf(), 0, 0)])
	for one: Array in FALLS:
		for k in 2:
			add.call(Vector3(gorge(one[0]) + one[1] * (half(one[0]) - 6.0), 7.0 + k * 5.0, one[0] + rng.randf_range(-6, 6)), 42.0, 26.0, 0.55)
	for i in 20:
		var z := -400.0 + i * 32.0
		add.call(Vector3(gorge(z) + rng.randf_range(-14, 14), rng.randf_range(6, 16), z), rng.randf_range(70, 120), rng.randf_range(26, 44), 0.38)
	for i in 40:
		var a := rng.randf() * TAU
		var r := rng.randf_range(180, 620)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		p.y = maxf(ground(p.x, p.z), 0.0) + rng.randf_range(8, 26)
		add.call(p, rng.randf_range(130, 260), rng.randf_range(34, 70), rng.randf_range(0.20, 0.42))
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	many(card, items, _mist).custom_aabb = AABB(Vector3(-900, -60, -900), Vector3(1800, 260, 1800))


# ---- a long way off ----

## More of the city, standing in the sea, and the cloud.
func _far_off() -> void:
	var st := _begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 15:
		var a := i * TAU / 15.0 + rng.randf_range(-0.15, 0.15)
		var r := rng.randf_range(900, 1500)
		if absf(angle_difference(a, PI / 2.0)) < 0.35:
			continue
		var foot := Vector3(cos(a) * r, -6, sin(a) * r)
		var tall := rng.randf_range(60, 190)
		var fat := rng.randf_range(14, 30)
		Loft.skin(st, [[foot, fat * 1.9, fat * 1.9, IVORY.darkened(0.3), IVORY.darkened(0.3)], [foot + Vector3(3, tall * 0.3, 0), fat * 1.1, fat * 1.1, IVORY, IVORY.darkened(0.2)], [foot + Vector3(-2, tall * 0.8, 3), fat * 0.9, fat * 0.9, IVORY, IVORY], [foot + Vector3(0, tall, 0), fat * 0.5, fat * 0.4, IVORY, IVORY]], 9)
	_mesh(st.commit(), _stone, false)
	_cloud = Node3D.new()
	_cloud.position = CLOUD
	add_child(_cloud)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 40
	ball.rings = 20
	var heaps := []
	for i in 64:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 330.0
		var big := lerpf(120.0, 44.0, r / 330.0) * rng.randf_range(0.8, 1.2)
		heaps.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(big * 1.35, big * 0.62, big)), Vector3(cos(a) * r, -40.0 + 46.0 * (1.0 - r / 330.0) + rng.randf_range(-20, 14), sin(a) * r * 0.55)), Color(0, rng.randf(), 0, 0)])
	many(ball, heaps, _heap).reparent(_cloud, false)
	var white := _begin()
	for i in 17:                     # hardly there at all. One would have to be told
		var a := i * 2.4
		var k := sqrt(i / 17.0)
		var foot := Vector3(cos(a) * k * 150.0, 10.0, sin(a) * k * 90.0)
		var tall := lerpf(190.0, 74.0, k) * rng.randf_range(0.85, 1.1)
		var fat := lerpf(13.0, 6.0, k)
		Masonry.lathe(white, foot, [[0.0, fat], [tall * 0.62, fat * 0.86], [tall * 0.63, fat * 1.16], [tall * 0.66, fat * 1.16]], Color("fbf6ea"), 14)
		Masonry.lathe(white, foot, [[tall * 0.66, fat * 1.02], [tall * 0.80, fat * 0.50], [tall, 0.1]], Color("f0cd84"), 14)
	_mesh(white.commit(), _spires, false, _cloud)
	var lamps := []                  # and these aren't lit, yet
	for i in 240:
		var a := rng.randf() * TAU
		var up := rng.randf_range(-0.25, 1.0)
		lamps.append([Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(1.6, 3.4)), Vector3(cos(a / 2.0) * cos(up) * 350.0, 4.0 + sin(up) * 84.0, sin(a / 2.0) * cos(up) * 236.0)), Color(rng.randf(), 0, 0)])
	var globe := SphereMesh.new()
	globe.radius = 1.0
	globe.height = 2.0
	globe.radial_segments = 8
	globe.rings = 4
	_windows = UnderLight.paint(UnderLight.LAMP, _noise)
	many(globe, lamps, _windows).reparent(_cloud, false)


func _flocks() -> void:
	var wing := _begin()
	for s: float in [-1.0, 1.0]:
		for v: Vector3 in [Vector3(0, 0, -0.35), Vector3(0, 0, 0.35), Vector3(s, 0.22, 0.05), Vector3(s, 0.22, 0.05), Vector3(0.55 * s, 0.11, 0.28), Vector3(1.9 * s, 0.0, 0.42)]:
			wing.set_normal(Vector3.UP)
			wing.add_vertex(v)
	var bird := wing.commit()
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = """shader_type spatial;
render_mode cull_disabled, shadows_disabled;
void vertex() {
	float beat = sin(TIME * 5.0 + INSTANCE_CUSTOM.r * 40.0) * smoothstep(-0.4, 0.6, sin(TIME * 0.6 + INSTANCE_CUSTOM.r * 9.0));
	VERTEX.y += abs(VERTEX.x) * beat * 0.55;
}
void fragment() { ALBEDO = vec3(0.92, 0.93, 0.92); EMISSION = vec3(0.12); }"""
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for hub: Vector3 in [Vector3(-60, 96, 20), Vector3(40, 150, -260), Vector3(-190, 170, 60), Vector3(140, 70, 300)]:
		var items := []
		for i in 9:
			var a := i * 0.13
			items.append([Transform3D(Basis(Vector3.UP, a + PI / 2.0).scaled(Vector3.ONE * rng.randf_range(0.9, 1.4)), Vector3(0, rng.randf_range(-6, 6), 0) + Vector3.FORWARD.rotated(Vector3.UP, a) * rng.randf_range(34, 52)), Color(rng.randf(), 0, 0)])
		var flock := many(bird, items, paint)
		flock.position = hub
		_birds.append(flock)


# ---- a map of it ----

## What one would see from straight above, with the light from the north-west. Painted once.
func chart() -> ImageTexture:
	if _chart:
		return _chart
	var n := 440
	var step := ACROSS / n
	var image := Image.create(n, n, false, Image.FORMAT_RGB8)
	for j in n:
		for i in n:
			var x := (i + 0.5) * step - ACROSS / 2.0
			var z := (j + 0.5) * step - ACROSS / 2.0
			var h := ground(x, z)
			var c := Color("6fb0b8").lerp(Color("3f7f98"), clampf(-h / 9.0, 0.0, 1.0))
			if h > 0.0:
				c = Color("ecdcae") if h < 4.0 else Color("a9c878").lerp(Color("c4bb8c"), smoothstep(20.0, 86.0, h))
				var lit := ground(x + 4.0, z + 4.0) - ground(x - 4.0, z - 4.0)
				c = c.lightened(clampf(lit * 0.020, 0.0, 0.35)) if lit > 0.0 else c.darkened(clampf(-lit * 0.030, 0.0, 0.5))
				if h > 4.0 and _bump.get_noise_2d(x * 3.0, z * 3.0) > 0.08 and _clear(x, z, 3.0):
					c = c.lerp(Color("5f9450"), 0.55)
			image.set_pixel(i, j, c)
	_chart = ImageTexture.create_from_image(image)
	return _chart


# ---- what time it is there ----

## 0 is the middle of the afternoon, 1 is after sunset.
func hour(late: float) -> void:
	_late = late
	for mat: ShaderMaterial in [_sky, _sea, _falls, _mist, _heap, _spires]:
		mat.set_shader_parameter("late", late)
	_sun.basis = Basis.looking_at(-Vector3(-0.60, lerpf(0.62, 0.17, late), 0.50))
	_sun.light_color = Color("fff0d2").lerp(Color("ffb080"), late)
	_sun.light_energy = lerpf(1.7, 0.95, late)
	world.ambient_light_color = Color("a8c4d8").lerp(Color("a08ac0"), late)
	world.ambient_light_energy = lerpf(0.72, 0.62, late)
	world.fog_light_color = Color("9fc4d8").lerp(Color("c98c92"), late)
	world.fog_density = lerpf(0.00075, 0.0010, late)


func _wheel_about(delta: float) -> void:
	for i in _birds.size():
		_birds[i].rotation.y += delta * [0.16, 0.10, 0.12, 0.14][i]


func floor_at(x: float, z: float) -> float:
	return ground(x, z)
