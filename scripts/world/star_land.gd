class_name StarLand
extends FarPlace
## The country over the weather where the stars came down, as it is built: a gold morning at the rim, a ring
## of storm, and night in the middle, with islands in it, water that falls upward, and the bones of the first
## of them. What happens there is in FirstStar.

## Islands: [where the top of it is, how wide, how deep].
const NEST := Vector3(0, 40, 0)
const NEST_WIDE := 62.0
const LIGHTS := {"song": Vector3(196, 30, 176), "down": Vector3(-236, 66, 26), "under": Vector3(84, 12, -262)}
const TINTS := {"song": Color("9cc8ff"), "down": Color("ffd79a"), "under": Color("a8f0cf")}
const SMALL := [[Vector3(118, 78, 60), 13], [Vector3(-120, 20, 128), 16], [Vector3(-86, 96, -96), 11], [Vector3(150, 40, -90), 15], [Vector3(-168, 10, -152), 18], [Vector3(30, 8, 168), 12],
	[Vector3(250, 90, 10), 12], [Vector3(-60, 60, 230), 10], [Vector3(-290, 30, -90), 14], [Vector3(216, 6, -190), 17], [Vector3(-20, 110, 100), 8], [Vector3(-150, 118, -10), 9], [Vector3(10, 84, -190), 12]]
const STORM := 430.0
const FLOOR := -62.0              # the cloud underneath
const BED := Vector3(0, 0, 41)    # where the old dragon lies down, by the nest; heights are from its ground
const SEATS := Vector3(-37, 0, 25)
const SHOES := Vector3(-13, 0, 35)
const LAMP := Vector3(0, 58, -42)
## Water going up: [foot, how high it goes], from the nest's ground.
const RISES := [[Vector3(15, 0, -31), 28.0], [Vector3(36, 22, -47), 46.0], [Vector3(12, 40, -62), 63.0]]
const STEPS := [[Vector3(28, 22, -42), 6.0], [Vector3(22, 40, -58), 6.0]]
## Where her memories are kept, a long way off to the north.
const FIRE := Vector3(-500, 60, -1450)
const SINKING := Vector3(700, 0, -1450)
const GRASS := Color("4f7f78")
const MOSS := Color("6f9f86")
const ROCK := Color("8d88b4")
const ROOT := Color("4a4778")
const BONE := Color("dfe3f2")

var now: Node3D                   # what's there now
var then := {}                    # what she remembers: which -> Node3D
var _noise: Texture2D
var _sky: ShaderMaterial
var _sea: ShaderMaterial
var _puffs: ShaderMaterial
var _land: ShaderMaterial
var _pale: ShaderMaterial
var _falls: ShaderMaterial
var _petals: ShaderMaterial
var _lawn: ShaderMaterial
var _sun: DirectionalLight3D
var _rain: CPUParticles3D
var _motes: CPUParticles3D
var _beams := {}
var _lamp: Node3D
var _under: MeshInstance3D
var _deep := 0.0
var _wet := 0.0


func _init() -> void:
	id = "star"
	title = "Where They Came Down"
	middle = Vector3(3700, 640, 0)
	wide = 1900.0
	low = -140.0
	high = 900.0
	sight = 2600.0


## How high the ground of the nest is over a point, from the middle of the place.
func ground(x: float, z: float) -> float:
	var t := Vector2(x, z).length() / NEST_WIDE
	return NEST.y + 1.4 * (1.0 - t * t) + sin(x * 0.13) * cos(z * 0.11) * 0.35


func on_nest(p: Vector3) -> Vector3:
	return Vector3(p.x, ground(p.x, p.z) + p.y, p.z)


func _build() -> void:
	_noise = drift(512)
	_sky = sky(StarLight.SKY.replace("LIGHTS", EverLight.LIGHTS))
	_sky.set_shader_parameter("drift", _noise)
	world.fog_enabled = true
	world.fog_sky_affect = 0.0
	world.glow_intensity = 0.5
	world.glow_bloom = 0.08
	_sun = sun(Color("ffd9b0"), 1.0, Vector3(deg_to_rad(-30), deg_to_rad(-141), 0), true)
	_sun.directional_shadow_max_distance = 130.0
	_sea = StarLight.paint(StarLight.SEA, _noise)
	_puffs = StarLight.paint(StarLight.PUFF, _noise)
	_land = StarLight.paint(StarLight.LAND, _noise)
	_pale = StarLight.paint(StarLight.PALE, _noise)
	_falls = StarLight.paint(StarLight.FALL, _noise)
	_petals = ShaderMaterial.new()
	_petals.shader = Foliage.SHADER
	_petals.set_shader_parameter("sway", 0.12)
	_petals.set_shader_parameter("tint_leaves", false)
	_petals.set_shader_parameter("flat_normals", true)
	_petals.set_shader_parameter("glow", 0.16)
	_lawn = ShaderMaterial.new()
	_lawn.shader = Foliage.SHADER
	_lawn.set_shader_parameter("flat_normals", true)
	_floor_of_cloud(Vector3.ZERO)
	var first := get_child_count()
	_islands()
	_heaps()
	_ribbons()
	_the_nest()
	_bones_of_her()
	_what_they_left()
	_way_up()
	now = _gather(first)
	first = get_child_count()
	_fire_place()
	then.down = _gather(first)
	first = get_child_count()
	_sinking_place()
	then.under = _gather(first)
	then.song = then.down
	for which: String in then:
		then[which].visible = false
	_weather()


## Everything made since the `first`th thing, under one roof.
func _gather(first: int) -> Node3D:
	var all_ := get_children().slice(first)
	var roof := Node3D.new()
	add_child(roof)
	for one in all_:
		one.reparent(roof, false)
	return roof


func _floor_of_cloud(at: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 260
	for i in n + 1:
		for j in n + 1:
			var u := i * 2.0 / n - 1.0
			var v := j * 2.0 / n - 1.0
			st.add_vertex(Vector3(signf(u) * (950.0 * absf(u) + 2600.0 * pow(absf(u), 6.0)), 0, signf(v) * (950.0 * absf(v) + 2600.0 * pow(absf(v), 6.0))))
	for i in n:
		for j in n:
			var k := i * (n + 1) + j
			for v: int in [k, k + n + 1, k + 1, k + 1, k + n + 1, k + n + 2]:
				st.add_index(v)
	var mi := _mesh(st.commit(), _sea, at + Vector3(0, FLOOR, 0), false)
	mi.name = "Floor"
	mi.custom_aabb = AABB(Vector3(-3600, -60, -3600), Vector3(7200, 120, 7200))
	_under = mi


func _mesh(mesh: Mesh, mat: Material, at := Vector3.ZERO, shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


# ---- islands ----

static func _rim(r: float, seed: int, a: float) -> float:
	return r * (1.0 + 0.07 * sin(3.0 * a + seed) + 0.04 * sin(7.0 * a + seed * 2.0))


## Moss on top, and rock hanging down. `tall`: how high the ground is at a point, if it isn't only a little round.
func _isle(at: Vector3, r: float, deep: float, seed: int, tall := Callable(), solid_ := true) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var spokes := 40 if r < 30.0 else 90
	var tops := 7 if r < 30.0 else 20
	var rows := []
	for i in tops + 1:
		var t := float(i) / tops
		var row := []
		for j in spokes:
			var a := TAU * j / spokes
			var p := Vector2.from_angle(a) * _rim(r, seed, a) * t
			var y: float = tall.call(at.x + p.x, at.z + p.y) - at.y if tall.is_valid() else r * 0.07 * (1.0 - t * t)
			row.append([Vector3(p.x, y, p.y), GRASS.lerp(MOSS, 0.5 + 0.5 * sin(p.x * 0.45 + seed) * cos(p.y * 0.4)).lerp(ROCK, smoothstep(0.93, 1.0, t) * 0.5)])
		rows.append(row)
	var levels := 11
	for i in range(1, levels + 1):
		var s := float(i) / levels
		var row := []
		for j in spokes:
			var a := TAU * j / spokes
			var crag := 0.12 * sin(a * 9.0 + seed + s * 3.0) + 0.08 * sin(a * 17.0 - s * 6.0) + rng.randf_range(-0.04, 0.04)
			var reach := _rim(r, seed, a) * (pow(1.0 - s, 0.62) * (1.0 + crag * smoothstep(0.0, 0.25, s)) + 0.02)
			var hang := deep * pow(s, 1.15) * (1.0 + 0.16 * sin(a * 3.0 + seed)) + 0.5
			row.append([Vector3(cos(a) * reach, (-hang if not tall.is_valid() else -hang - 1.0), sin(a) * reach), ROCK.lerp(ROOT, smoothstep(0.0, 0.9, s)).darkened(0.18 if crag < -0.06 else 0.0)])
		rows.append(row)
	var st := _begin()
	for i in rows.size() - 1:
		st.set_smooth_group(0 if i < tops else -1)
		for j in spokes:
			var k := (j + 1) % spokes
			for v: Array in [rows[i][j], rows[i + 1][j], rows[i][k], rows[i][k], rows[i + 1][j], rows[i + 1][k]]:
				st.set_color(v[1])
				st.add_vertex(v[0])
	st.generate_normals()
	var mi := _mesh(st.commit(), _land, at)
	if solid_:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = mi.mesh.create_trimesh_shape()
		body.add_child(shape)
		body.position = at
		add_child(body)


func _islands() -> void:
	_isle(NEST, NEST_WIDE, 74.0, 3, ground)
	for which: String in LIGHTS:
		_isle(LIGHTS[which], 21.0, 32.0, which.hash() % 90)
		_beams[which] = _beam(LIGHTS[which] + Vector3(0, 1.5, 0), TINTS[which], 3.2, 130.0)
	for i in SMALL.size():
		_isle(SMALL[i][0], SMALL[i][1], SMALL[i][1] * 1.7, 11 + i * 7)
	for one: Array in STEPS:
		_isle(NEST + one[0], one[1], 9.0, int(one[0].x))
	var tree := TreeKit.tree(9, Color("5a5480"), 6.4, 8, 2.8, 2.0, Color(0.62, 0.70, 0.98, 0), Color(1.10, 1.06, 1.20, 0), 16)
	var trees := []
	var flowers := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for one: Array in SMALL + LIGHTS.values().map(func(p: Vector3) -> Array: return [p, 21]):
		var r: float = one[1]
		for k in int(r / 4.0):
			var p := Vector2.from_angle(rng.randf() * TAU) * r * rng.randf_range(0.55, 0.8)
			trees.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.15)), one[0] + Vector3(p.x, r * 0.07 * (1.0 - p.length_squared() / (r * r)) - 0.2, p.y)), [Color("cfe0ff"), Color("ffd3ea"), Color("d9ccff")][rng.randi() % 3]])
		for k in int(r * 5.0):
			var p := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * r * 0.92
			flowers.append(_flower(rng, one[0] + Vector3(p.x, r * 0.07 * (1.0 - p.length_squared() / (r * r)), p.y)))
	many(tree, trees, TreeKit.material("blossom", 0.004, true, 0.22), true)
	many(BloomWalk.plant(), flowers, _petals)
	for one: Array in [[LIGHTS.song, 2.4, 17.0], [LIGHTS.down, 0.7, 17.0], [SMALL[1][0], 0.4, 13.0], [SMALL[3][0], 2.0, 12.0], [SMALL[4][0], 5.2, 15.0], [SMALL[9][0], 3.6, 14.0], [LIGHTS.under, 1.2, 17.0]]:
		_rise(one[0] + Vector3(cos(one[1]), 0, sin(one[1])) * one[2], 95.0, 1.7)


func _flower(rng: RandomNumberGenerator, at: Vector3, big := 1.0) -> Array:
	return [Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.9, 1.7) * big), at), [Color("bfe0ff"), Color("e6d6ff"), Color("ffe3f1"), Color("d5fff0"), Color("fff3cf")][rng.randi() % 5]]


func _beam(at: Vector3, tint: Color, r: float, tall: float) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r * 1.6
	mesh.bottom_radius = r
	mesh.height = tall
	mesh.radial_segments = 24
	mesh.cap_top = false
	mesh.cap_bottom = false
	var mat := ShaderMaterial.new()
	mat.shader = Shade.of(StarLight.BEAM.replace("1.0 - UV.y", "clamp(UV.y * 2.0, 0.0, 1.0)").replace("smoothstep(0.0, 0.02, UV.y)", "1.0"))
	mat.set_shader_parameter("tint", tint)
	return _mesh(mesh, mat, at + Vector3(0, tall / 2.0, 0), false)


## Water that has thought better of it.
func _rise(foot: Vector3, tall: float, r: float) -> void:
	for ring: Array in [[r, r * 0.8, 0.0], [r * 0.55, r * 0.5, 0.4]]:
		var st := _begin()
		var sides := 16
		var levels := 14
		for i in levels + 1:
			var t := i / float(levels)
			for j in sides + 1:
				var a := TAU * j / sides
				var wide_: float = lerpf(ring[0], ring[1], minf(t * 4.0, 1.0)) * (1.0 + 0.5 * t)
				st.set_uv(Vector2(j / float(sides) * 2.0 + ring[2], t))
				st.set_normal(Vector3(cos(a), 0, sin(a)))
				st.add_vertex(Vector3(cos(a) * wide_ + sin(t * 5.0) * 0.5, t * tall, sin(a) * wide_ + cos(t * 4.0) * 0.5))
		for i in levels:
			for j in sides:
				var b := i * (sides + 1) + j
				for v: int in [b, b + sides + 1, b + 1, b + 1, b + sides + 1, b + sides + 2]:
					st.add_index(v)
		_mesh(st.commit(), _falls, foot, false)


# ---- weather ----

func _heaps() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 40
	ball.rings = 20
	var items := []
	for i in 250:      # the storm: a wall of it, with ways through
		var a := rng.randf() * TAU
		var r := STORM + rng.randfn(0.0, 34.0)
		if absf(angle_difference(a, PI / 2.0)) < 0.10 and rng.randf() < 0.75:
			continue
		var big := rng.randf_range(24, 62)
		items.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(big * 1.3, big * rng.randf_range(0.5, 0.8), big)), Vector3(cos(a) * r, rng.randf_range(-60, 190), sin(a) * r)), Color(1, rng.randf(), 0, 0)])
	for i in 54:       # and fair weather, outside it
		var a := rng.randf() * TAU
		var r := rng.randf_range(560, 1000)
		var c := Vector3(cos(a) * r, rng.randf_range(-40, 60), sin(a) * r)
		for k in 4:
			var big := rng.randf_range(14, 42)
			items.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(big * 1.35, big * 0.62, big)), c + Vector3(rng.randf_range(-40, 40), rng.randf_range(-8, 8), rng.randf_range(-24, 24))), Color(0, rng.randf(), 0, 0)])
	for i in 34:       # a little in the middle, low down
		var a := rng.randf() * TAU
		var r := rng.randf_range(90, 330)
		var big := rng.randf_range(12, 34)
		items.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(big * 1.5, big * 0.5, big)), Vector3(cos(a) * r, rng.randf_range(-56, -22), sin(a) * r)), Color(0, rng.randf(), 0, 0)])
	many(ball, items, _puffs)


## The northern lights, near enough to fly through.
func _ribbons() -> void:
	var mat := StarLight.paint(StarLight.RIBBON, _noise)
	for one: Array in [[250.0, 0.5, 2.6, 96.0, 60.0], [308.0, 3.0, 5.4, 60.0, 84.0], [150.0, 4.2, 6.6, 130.0, 70.0]]:
		var st := _begin()
		var steps := 90
		for i in steps + 1:
			var t := i / float(steps)
			var a: float = lerpf(one[1], one[2], t)
			var r: float = one[0] + sin(t * 11.0) * 22.0
			for v in 7:
				st.set_uv(Vector2(t, v / 6.0))
				st.set_normal(Vector3(cos(a), 0, sin(a)))
				st.add_vertex(Vector3(cos(a) * r, one[3] + sin(t * 7.0) * 12.0 + one[4] * v / 6.0, sin(a) * r))
		for i in steps:
			for v in 6:
				var b := i * 7 + v
				for q: int in [b, b + 7, b + 1, b + 1, b + 7, b + 8]:
					st.add_index(q)
		_mesh(st.commit(), mat, Vector3.ZERO, false)


func _weather() -> void:
	_rain = CPUParticles3D.new()
	_rain.amount = 420
	_rain.lifetime = 0.8
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain.emission_box_extents = Vector3(24, 14, 24)
	_rain.direction = Vector3(0.2, -1, 0)
	_rain.spread = 2.0
	_rain.initial_velocity_min = 34.0
	_rain.initial_velocity_max = 44.0
	var drop := BoxMesh.new()
	drop.size = Vector3(0.018, 0.9, 0.018)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(0.62, 0.70, 0.92, 0.42)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop.material = paint
	_rain.mesh = drop
	_rain.emitting = false
	add_child(_rain)
	_motes = CPUParticles3D.new()
	_motes.amount = 150
	_motes.lifetime = 7.0
	_motes.preprocess = 7.0
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_motes.emission_box_extents = Vector3(48, 3, 48)
	_motes.direction = Vector3.UP
	_motes.spread = 25.0
	_motes.gravity = Vector3.ZERO
	_motes.initial_velocity_min = 0.3
	_motes.initial_velocity_max = 1.2
	_motes.scale_amount_min = 0.5
	_motes.scale_amount_max = 1.4
	_motes.mesh = SpellLight._star_of(0.075)
	var glint := SpellLight.paint(Color("cfe4ff"))
	_motes.material_override = glint
	_motes.position = NEST + Vector3(0, 3, 0)
	_motes.reparent.call_deferred(now, false)
	add_child(_motes)


# ---- the nest ----

func _the_nest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var st := _begin()
	for i in 118:       # it was woven, out of whatever stars weave with
		var a := deg_to_rad(rng.randf_range(118.0, 422.0))
		var r := rng.randf_range(16.5, 20.5)
		var y := rng.randf_range(0.0, 4.6) * smoothstep(118.0, 170.0, rad_to_deg(a)) * smoothstep(422.0, 370.0, rad_to_deg(a)) + 0.2
		var long := rng.randf_range(0.22, 0.46)
		var pts := []
		for k in 5:
			var t := (k - 2) / 2.0
			var b := a + t * long
			var out := r + sin(t * 2.6 + i) * 1.1
			pts.append([on_nest(Vector3(cos(b) * out, y + sin(t * 3.0 + i * 2.0) * 0.7, sin(b) * out)), lerpf(0.42, 0.07, absf(t)), lerpf(0.42, 0.07, absf(t)), Color("dfe6ff"), Color("b9b4e8")])
		Loft.skin(st, pts, 7)
	_mesh(st.commit(), _pale)
	for k in 24:       # it stops her as a wall would
		var a := deg_to_rad(130.0 + k * 12.2)
		var hull := CylinderShape3D.new()
		hull.radius = 2.3
		hull.height = 5.0
		solid(hull, on_nest(Vector3(cos(a) * 18.5, 2.0, sin(a) * 18.5)))
	var moss := []
	for i in 7:        # seven hollows
		var a := deg_to_rad(64.0 + i * 51.4)
		var c := Vector3(cos(a) * 9.6, 0, sin(a) * 9.6)
		var pts := []
		for k in 15:
			var b := a + PI / 2.0 + deg_to_rad(k * 21.0)
			var r := lerpf(3.4, 1.6, k / 14.0)
			pts.append([on_nest(c + Vector3(cos(b) * r, 0.05, sin(b) * r)), 0.55 * sin((k + 1) / 16.0 * PI) + 0.10, 0.34, MOSS, GRASS])
		moss.append(pts)
	st = _begin()
	for pts: Array in moss:
		Loft.skin(st, pts, 9)
	_mesh(st.commit(), _land)
	touch("nest", Vector3(12, 2.0, 12), on_nest(Vector3(0, 1.0, 0)))
	var flowers := []
	for i in 2100:
		var p := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * NEST_WIDE * 0.95
		if p.length() < 21.0 and p.length() > 14.5 or p.distance_to(Vector2(BED.x, BED.z)) < 7.5 or p.distance_to(Vector2(SEATS.x, SEATS.z)) < 3.4 or p.distance_to(Vector2(SHOES.x, SHOES.z)) < 2.4:
			continue
		if p.length() < 14.5 and rng.randf() < 0.7:
			continue
		flowers.append(_flower(rng, on_nest(Vector3(p.x, 0, p.y)), 1.15))
	many(BloomWalk.plant(), flowers, _petals)
	var grass := []
	for i in 11000:
		var p := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * NEST_WIDE * 0.96
		if p.length() < 21.0 and p.length() > 14.5 or p.distance_to(Vector2(SEATS.x, SEATS.z)) < 3.0 or p.distance_to(Vector2(SHOES.x, SHOES.z)) < 1.6:
			continue
		grass.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.25)), on_nest(Vector3(p.x, -0.03, p.y))), Color("7fb8c4").lerp(Color("a6cfc0"), rng.randf())])
	_patches(Foliage.tuft(9, 2, 1.7), grass, _lawn, 24.0, 75.0)
	var trees := []
	var tree := TreeKit.tree(5, Color("5a5480"), 7.0, 8, 3.0, 2.2, Color(0.62, 0.70, 0.98, 0), Color(1.10, 1.06, 1.20, 0), 16)
	for i in 15:
		var a := deg_to_rad(20.0 + i * 23.0)
		if absf(angle_difference(a, PI / 2.0)) < 0.45:
			continue
		var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(47.0, 55.0)
		if p.distance_to(SEATS + Vector3(0, 0, 15)) < 19.0:
			continue
		trees.append([Transform3D(Basis(Vector3.UP, i * 1.9).scaled(Vector3.ONE * rng.randf_range(0.8, 1.25)), on_nest(p - Vector3(0, 0.2, 0))), [Color("cfe0ff"), Color("ffd3ea"), Color("d9ccff")][i % 3]])
	many(tree, trees, TreeKit.material("blossom", 0.004, true, 0.22), true)


## The first one who came down. She lies round the nest with her chin on her tail, as she used to.
func _bones_of_her() -> void:
	var st := _begin()
	var spine := []
	var line := []
	var many_ := 40
	for i in many_:
		var t := i / float(many_ - 1)
		var a := deg_to_rad(lerpf(148.0, 392.0, t))
		var r := 28.0 + sin(t * 9.0) * 1.2
		var lift := 1.0 + 5.2 * pow(sin(minf(t * 1.45, 1.0) * PI), 1.3)
		var p := on_nest(Vector3(cos(a) * r, lift, sin(a) * r))
		line.append(p)
		var fat := lerpf(0.75, 0.16, t)
		spine.append([p, fat, fat * 0.9, BONE, BONE.darkened(0.16)])
	for i in many_ - 1:       # one after another, each a little fatter in the middle
		var a: Vector3 = line[i]
		var b: Vector3 = line[i + 1]
		var f: float = spine[i][1]
		Loft.skin(st, [[a.lerp(b, 0.02), f * 0.55, f * 0.5, BONE, BONE], [a.lerp(b, 0.3), f, f * 0.95, BONE, BONE.darkened(0.12)], [a.lerp(b, 0.7), f * 0.95, f * 0.9, BONE, BONE.darkened(0.12)], [a.lerp(b, 0.98), f * 0.5, f * 0.45, BONE, BONE]], 10)
		var top := a.lerp(b, 0.5)
		Loft.skin(st, [[top + Vector3(0, f * 0.6, 0), f * 0.20, f * 0.5, BONE, BONE], [top + Vector3(0.02, f * 2.4, 0.02), f * 0.08, f * 0.12, BONE, BONE]], 7)
	var vines := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for i in range(5, 24):
		var ahead: Vector3 = (line[i + 1] - line[i - 1]).normalized()
		var across := ahead.cross(Vector3.UP).normalized()
		var up: float = line[i].y - on_nest(Vector3(line[i].x, 0, line[i].z)).y
		var reach := (up + 0.5) / 1.62
		for s: float in [-1.0, 1.0]:
			var pts := []
			for k in 9:
				var u := 2.25 * k / 8.0
				var p: Vector3 = line[i] + across * s * sin(u) * reach * 1.08 - Vector3(0, (1.0 - cos(u)) * reach, 0) + ahead * u * 0.25
				var f := lerpf(0.30, 0.07, u / 2.25)
				pts.append([p, f, f * 1.25, BONE, BONE.darkened(0.10)])
				for q in 3:
					if rng.randf() < 0.75:
						vines.append(_flower(rng, p + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.1, 0.35), rng.randf_range(-0.3, 0.3)), 0.8))
			Loft.skin(st, pts, 8)
	# Her head, with her chin down.
	var face: Vector3 = line[0] + (line[0] - line[1]).normalized() * 0.6
	var way: Vector3 = (line[0] - line[2]).slide(Vector3.UP).normalized()
	var turn := Basis(Vector3.UP, atan2(-way.x, -way.z)).scaled(Vector3.ONE * 1.9)
	var skull := Transform3D(turn, Vector3(face.x, on_nest(Vector3(face.x, 0, face.z)).y + 0.95, face.z))
	var parts := [
		[[Vector3(0, 0.25, 0.7), 0.20, 0.20], [Vector3(0, 0.40, 0.2), 0.66, 0.52], [Vector3(0, 0.38, -0.45), 0.74, 0.50], [Vector3(0, 0.20, -1.1), 0.50, 0.36], [Vector3(0, 0.08, -1.9), 0.40, 0.26], [Vector3(0, 0.0, -2.5), 0.26, 0.17], [Vector3(0, -0.02, -2.7), 0.05, 0.04]],
		[[Vector3(0, -0.28, 0.4), 0.42, 0.12], [Vector3(0, -0.34, -0.6), 0.50, 0.12], [Vector3(0, -0.32, -1.7), 0.34, 0.10], [Vector3(0, -0.28, -2.4), 0.10, 0.06]]]
	for s: float in [-1.0, 1.0]:
		parts.append([[Vector3(0.40 * s, 0.72, 0.1), 0.17, 0.17], [Vector3(0.62 * s, 1.10, 0.8), 0.13, 0.13], [Vector3(0.74 * s, 1.26, 1.7), 0.08, 0.08], [Vector3(0.66 * s, 1.62, 2.5), 0.01, 0.01]])
	for part: Array in parts:
		Loft.skin(st, part.map(func(p: Array) -> Array: return [skull * (p[0] as Vector3), p[1] * 1.9, p[2] * 1.9, BONE, BONE.darkened(0.12)]), 16)
	_mesh(st.commit(), _pale)
	for s: float in [-1.0, 1.0]:      # flowers where she used to look out
		for q in 16:
			vines.append(_flower(rng, skull * (Vector3(0.62 * s, 0.42, -0.45) + Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.16, 0.16), rng.randf_range(-0.22, 0.22))), 0.9))
	for q in 60:
		vines.append(_flower(rng, skull * Vector3(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.55, -0.35), rng.randf_range(-2.8, 0.6)), 1.1))
	many(BloomWalk.plant(), vines, _petals)
	var hull := BoxShape3D.new()
	hull.size = Vector3(2.6, 3.0, 6.4)
	solid(hull, skull * Vector3(0, 0.2, -0.9), Vector3(0, atan2(-way.x, -way.z), 0))


## Eleven stones to sit on, eleven pairs of shoes, and a saucer.
func _what_they_left() -> void:
	var st := _begin()
	for i in 11:
		var a := _seat(i)
		Masonry.lathe(st, on_nest(SEATS + Vector3(cos(a), 0, sin(a)) * 4.4 - Vector3(0, 0.2, 0)), [[0.0, 0.40], [0.45, 0.46], [0.62, 0.40], [0.621, 0.0]], Color("a9a6c8"), 9)
	Masonry.box(st, Transform3D(Basis(Vector3.UP, 0.25), on_nest(SHOES + Vector3(0, 0.10, 0))), Vector3(5.4, 0.34, 1.3), Color("a9a6c8"))
	_mesh(st.commit(), _pale)
	var shoes := _begin()
	var dyes := ["7a3b4a", "3d4f7a", "6b4a35", "35302f", "8a5a72", "44614a", "b0884e", "5b4680", "7d2f35", "2f4a5a", "c08a90"]
	var turn := Transform3D(Basis(Vector3.UP, 0.25), on_nest(SHOES + Vector3(0, 0.27, 0)))
	for i in 11:
		for s: float in [-1.0, 1.0]:
			var x := -2.35 + i * 0.44 + s * 0.09
			var dye := Color(dyes[i])
			var foot := Vector3(x, 0, 0.05 + 0.02 * s)
			Loft.skin(shoes, [[turn * (foot + Vector3(0, 0.055, 0.15)), 0.035, 0.05, dye, dye], [turn * (foot + Vector3(0, 0.060, 0.10)), 0.045, 0.06, dye, dye.darkened(0.3)], [turn * (foot + Vector3(0, 0.040, 0.0)), 0.040, 0.036, dye, dye.darkened(0.3)], [turn * (foot + Vector3(0, 0.040, -0.10)), 0.050, 0.038, dye, dye.darkened(0.3)], [turn * (foot + Vector3(0, 0.030, -0.17)), 0.012, 0.015, dye, dye]], 10)
	_mesh(shoes.commit(), Palette.vertex_paint())
	var dish := Palette.cyl(0.13, 0.08, 0.03, Color("f4ead8"), turn * Vector3(2.52, 0.015, 0.05))
	dish.rotation.y = 0.25
	add_child(dish)
	touch("shoes", Vector3(4.6, 1.2, 1.4), on_nest(SHOES + Vector3(-0.35, 0.6, 0)))
	touch("saucer", Vector3(0.7, 1.2, 1.2), on_nest(SHOES + Vector3(2.45, 0.6, -0.6)))
	touch("seats", Vector3(3.0, 2.0, 3.0), on_nest(SEATS + Vector3(0, 1.0, 0)))


func _seat(i: int) -> float:
	return deg_to_rad(-62.0 + i * 28.0)


## The lamp, and the way up to it.
func _way_up() -> void:
	var st := _begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	for i in 7:        # a spire of what stars turn into, if they're left
		var a := i * TAU / 6.0
		var out := Vector3(cos(a), 0, sin(a)) * (0.0 if i == 6 else rng.randf_range(2.2, 4.0))
		var tall := LAMP.y - 1.0 if i == 6 else rng.randf_range(16.0, 44.0)
		var fat := 3.0 if i == 6 else rng.randf_range(1.4, 2.4)
		var foot := on_nest(Vector3(LAMP.x, -3, LAMP.z)) + out
		Loft.skin(st, [[foot, fat, fat, Color("9aa4e0"), Color("9aa4e0")], [foot + Vector3(0, tall * 0.4, 0) + out * 0.10, fat * 0.8, fat * 0.8, Color("c3ccff"), Color("a9b0ec")], [foot + Vector3(0, tall * 0.9, 0) + out * 0.2, fat * 0.42, fat * 0.42, Color("eef0ff"), Color("d6dcff")], [foot + Vector3(0, tall + 2.0, 0) + out * 0.24, 0.05 if i < 6 else fat * 0.3, 0.05 if i < 6 else fat * 0.3, Color("ffffff"), Color("ffffff")]], 6)
	Masonry.lathe(st, NEST + LAMP - Vector3(0, 1.6, 0), [[0.0, 1.0], [0.9, 4.2], [1.3, 5.0], [1.6, 5.0], [1.601, 0.0]], Color("cdd2f4"), 7)
	_mesh(st.commit(), _pale)
	var hull := CylinderShape3D.new()
	hull.radius = 4.8
	hull.height = 1.4
	solid(hull, NEST + LAMP - Vector3(0, 0.7, 0))
	var post := CylinderShape3D.new()
	post.radius = 2.6
	post.height = LAMP.y - 2.0
	solid(post, NEST + Vector3(LAMP.x, LAMP.y / 2.0 - 1.0, LAMP.z))
	_lamp = stand("sites/road_lamp", NEST + LAMP, 0.4, 1.0)
	touch("lamp", Vector3(1.4, 3.4, 1.4), NEST + LAMP + Vector3(0, 1.6, 0))
	_beams.lamp = _beam(NEST + LAMP + Vector3(0, 2.6, 0), Color("ffe2a8"), 0.9, 240.0)
	_beams.lamp.visible = false
	for one: Array in RISES:
		var foot: Vector3 = NEST + one[0]
		_rise(foot, one[1] - one[0].y + 9.0, 2.1)


# ---- what she remembers ----

## A small island at night, with a fire on it, a girl, and somebody very large.
func _fire_place() -> void:
	_isle(FIRE, 25.0, 30.0, 5)
	var on := FIRE + Vector3(0, 1.7, 2.0)
	for i in 5:
		var log_ := Palette.cyl(0.07, 0.09, 0.9, Color("5a4030"), on + Vector3(0, 0.12, 0))
		log_.rotation = Vector3(PI / 2.0 - 0.25, i * TAU / 5.0, 0)
		add_child(log_)
	for i in 3:
		var flame := Palette.cyl(0.0, 0.20 - i * 0.05, 0.75 - i * 0.16, [Color("ff9a4a"), Color("ffc46a"), Color("fff0b8")][i], on + Vector3(0, 0.42, 0), true)
		flame.name = "Flame%d" % i
		add_child(flame)
	var glow := OmniLight3D.new()
	glow.light_color = Color("ffb870")
	glow.light_energy = 3.2
	glow.omni_range = 20.0
	glow.position = on + Vector3(0, 1.4, 0)
	add_child(glow)
	var far_glow := MeshInstance3D.new()     # to be seen by, from a long way up
	far_glow.mesh = SpellLight._star_of(7.0)
	far_glow.material_override = SpellLight.paint(Color("ffc070"))
	far_glow.position = on + Vector3(0, 4, 0)
	far_glow.name = "Mark"
	far_glow.rotation.x = -PI / 2.0
	add_child(far_glow)
	var sister := SkyDragon.new()
	sister.name = "Sister"
	sister.rest = 1.0
	sister.sleepy = 1.0
	sister.scale = Vector3.ONE * 1.3
	var bed := Node3D.new()
	bed.position = FIRE + Vector3(3.0, 3.3, -5.4)
	bed.rotation.y = 1.75
	bed.add_child(sister)
	add_child(bed)
	sister.shine(0.45)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var trees := []
	for i in 9:
		var a := i * TAU / 9.0 + 0.5
		if sin(a) > -0.25:
			continue
		trees.append([Transform3D(Basis(Vector3.UP, i).scaled(Vector3.ONE * rng.randf_range(0.7, 1.0)), FIRE + Vector3(cos(a), 0, sin(a)) * 19.0 + Vector3(0, 0.6, 0)), Color("cfe0ff")])
	many(TreeKit.tree(5, Color("5a5480"), 7.0, 8, 3.0, 2.2, Color(0.50, 0.58, 0.86, 0), Color(0.92, 0.92, 1.10, 0), 14), trees, TreeKit.material("blossom", 0.004, true, 0.10), true)
	var flowers := []
	for i in 240:
		var p := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 22.0
		if p.distance_to(Vector2(0, 2)) > 2.6:
			flowers.append(_flower(rng, FIRE + Vector3(p.x, 1.75 * (1.0 - p.length_squared() / 625.0), p.y)))
	many(BloomWalk.plant(), flowers, _petals)


## An island with people on it, and the sea coming up.
func _sinking_place() -> void:
	var water := MeshInstance3D.new()
	water.mesh = PlaneMesh.new()
	water.mesh.size = Vector2(1400, 1400)
	water.material_override = EverLight.paint(EverLight.WATER, _noise)
	water.material_override.set_shader_parameter("much", 0.35)
	water.position = SINKING
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	var first := get_child_count()
	_isle(Vector3.ZERO, 27.0, 8.0, 14, Callable(), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var walls := _begin()
	for i in 8:
		var a := i * TAU / 8.0 + 0.3
		var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(10.0, 17.0)
		p.y = 27.0 * 0.07 * (1.0 - p.length_squared() / 729.0) - 0.2
		var xf := Transform3D(Basis(Vector3.UP, -a - PI / 2.0), p)
		var tall := rng.randf_range(2.6, 3.8)
		Masonry.box(walls, xf * Transform3D(Basis(), Vector3(0, tall / 2.0, 0)), Vector3(3.4, tall, 3.0), Color("cfc2c0").lerp(Color("a99bc0"), rng.randf()))
		for z: float in [-1.49, 1.49]:        # gables, and the timber in them
			var front := xf * Transform3D(Basis(), Vector3(0, tall, z))
			for s: float in [-1.0, 1.0]:
				var half := [front * Vector3(-1.7 * s, 0, 0), front * Vector3(-1.7 * s, 0.13, 0), front * Vector3(0, 1.62, 0), front * Vector3.ZERO]
				if s * z < 0.0:
					half.reverse()
				Masonry.quad(walls, half[0], half[1], half[2], half[3], Color("c4b6be"))
			var beam := Color("5a4038")
			for x: float in [-1.62, 0.0, 1.62]:
				Masonry.box(walls, xf * Transform3D(Basis(), Vector3(x, tall / 2.0, z * 1.02)), Vector3(0.16, tall, 0.10), beam)
			for y: float in [0.12, tall * 0.62, tall]:
				Masonry.box(walls, xf * Transform3D(Basis(), Vector3(0, y, z * 1.02)), Vector3(3.44, 0.15, 0.11), beam)
			Masonry.box(walls, front * Transform3D(Basis(), Vector3(0, 0.72, z * 0.02)), Vector3(0.13, 1.4, 0.10), beam)
		Masonry.box(walls, xf * Transform3D(Basis(), Vector3(0.0, tall + 1.9, -0.6)), Vector3(0.5, 1.3, 0.5), Color("8d8494"))
		for s: float in [-1.0, 1.0]:
			Masonry.box(walls, xf * Transform3D(Basis(Vector3.BACK, -0.72 * s), Vector3(1.05 * s, tall + 0.85, 0)), Vector3(2.9, 0.22, 3.7), Color("7a4a62").lerp(Color("4f4a80"), rng.randf()))
		add_child(Palette.box(Vector3(0.62, 0.78, 0.05), Color("ffd58a"), xf * Vector3(-0.8, 1.5, 1.52), true))
		add_child(Palette.box(Vector3(0.62, 0.78, 0.05), Color("ffd58a"), xf * Vector3(0.9, 1.5, 1.52), true))
	_mesh(walls.commit(), Palette.vertex_paint())
	var trees := []
	for i in 12:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(17.0, 23.0)
		trees.append([Transform3D(Basis(Vector3.UP, i).scaled(Vector3.ONE * rng.randf_range(0.5, 0.75)), Vector3(p.x, 0.5, p.y)), [Color("ffd3ea"), Color("d9ccff")][i % 2]])
	many(TreeKit.tree(5, Color("5a5480"), 7.0, 8, 3.0, 2.2, Color(0.50, 0.58, 0.86, 0), Color(0.92, 0.92, 1.10, 0), 14), trees, TreeKit.material("blossom", 0.004, true, 0.10), true)
	var land := _gather(first)
	land.name = "Land"
	land.position = SINKING


# ---- what the air is like, where she is ----

func _air(p: Vector3, seconds: float) -> void:
	var r := Vector2(p.x, p.z).length()
	var past: bool = now != null and not now.visible
	var deep := 1.0 if past else 1.0 - smoothstep(STORM - 60.0, STORM + 40.0, r)
	var wet := 0.0 if past else exp(-pow((r - STORM) / 58.0, 2.0)) * smoothstep(300.0, 200.0, p.y)
	var k := 1.0 if seconds <= 0.0 else 1.0 - exp(-seconds * 2.0)
	_deep = lerpf(_deep, deep, k)
	_wet = lerpf(_wet, wet, k)
	for mat: ShaderMaterial in [_sky, _sea, _puffs]:
		mat.set_shader_parameter("deep", _deep)
	_sky.set_shader_parameter("wet", _wet)
	_sea.set_shader_parameter("wet", _wet)
	world.ambient_light_color = Color("d9b6d6").lerp(Color("8f9ae6"), _deep).lerp(Color("7c7ca0"), _wet)
	world.ambient_light_energy = lerpf(0.75, 0.62, _deep)
	world.fog_light_color = Color("e8a898").lerp(Color("2a3068"), _deep).lerp(Color("4c4c70"), _wet)
	world.fog_density = lerpf(lerpf(0.0005, 0.0009, _deep), 0.013, _wet)
	_sun.light_color = Color("ffd2a4").lerp(Color("bcd0ff"), _deep)
	_sun.light_energy = lerpf(1.15, 0.65, _deep) * (1.0 - _wet * 0.6)
	_rain.emitting = _wet > 0.3
	_rain.global_position = player.camera.global_position
	_under.position = Vector3(snappedf(p.x, 8.0), FLOOR, snappedf(p.z, 8.0))


func floor_at(x: float, z: float) -> float:
	return ground(x, z)
