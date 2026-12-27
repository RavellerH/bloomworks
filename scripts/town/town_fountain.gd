class_name TownFountain
extends Node3D
## The plaza fountain: round steps, a ring garden behind a low wall, an eight-sided basin of
## sandstone blocks, four little stone witches pouring water, and a rune tower that holds up the
## moon crystal in a cage of gold. It stands dry and dark until wake().

const SAND := Color("c8ae8c")
const TRIM := Color("d9c7a8")
const SHADE := Color("a98f74")
const GOLD := Color("e8b84a")
const STATUE := Color("b9aeb0")
const RUNE := Color("5f9cff")
const CRYSTAL := Color("8566ff")
const FLOWERS := [Color("ff9cc6"), Color("fffaf0"), Color("c9b6ff"), Color("ffd56b"), Color("ff8a65")]
const WATER := preload("res://scripts/world/water.gdshader")

const BASIN := 2.6
const WATER_Y := 0.82
const CRYSTAL_Y := 4.0
const DRY := 0.44             # the bottom of the basin
## Pippa's boats: where each lies, which way it looks, what it was folded from; and how far
## out, how high and how far over while it waits: two on the rim, one on the bottom.
const BOATS := [[0.03, 0.5, Color("fff6e4"), 2.24, 1.145, 0.0], [0.21, 1.2, Color("ffb9d0"), 2.28, 1.145, 0.0], [-0.30, -0.9, Color("a9d0ff"), 1.7, 0.44, 0.3]]

var _live: Node3D
var _surface: MeshInstance3D
var _jets: Array[GPUParticles3D] = []
var _runes: Array[MeshInstance3D] = []
var _crystal: Node3D
var _gems: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _pool_light: OmniLight3D
var _awake := false
var _boats: Array[Node3D] = []


func _ready() -> void:
	_steps_and_garden()
	_basin()
	_tower()
	_live = Node3D.new()
	_live.set_meta("y", 0.0)  # keeps its own meshes when the town is merged
	add_child(_live)
	_water()
	for i in 3:
		_boat(i)
	for i in 4:
		_witch(PI / 4.0 + PI / 2.0 * i)
	_moon_crystal()
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 3.65
	cyl.height = 1.2
	shape.shape = cyl
	body.position.y = 0.6
	body.add_child(shape)
	add_child(body)


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in _boats.size():     # on the bottom until there is something to float on
		var afloat := maxf(_surface.position.y + 0.05 - DRY, 0.0) if _surface.visible else 0.0
		var up := smoothstep(0.0, 0.25, afloat)
		var out := lerpf(BOATS[i][3], 1.6 + 0.13 * sin(t * 0.23 + i * 2.0), up)
		_boats[i].position = Vector3(cos(BOATS[i][0]), 0, sin(BOATS[i][0])) * out + Vector3(0, lerpf(BOATS[i][4], DRY + afloat + 0.012 * sin(t * 1.7 + i), up), 0)
		_boats[i].rotation = Vector3(0.05 * sin(t * 1.3 + i) * up, BOATS[i][1] + (0.9 * sin(t * 0.17 + i * 1.7)) * up, lerpf(BOATS[i][5], 0.07 * sin(t * 1.5 + i * 0.8), up))
	if _awake:
		_crystal.rotation.y = t * 0.5
		_crystal.position.y = CRYSTAL_Y + sin(t * 1.2) * 0.07
		var h := Town.hour()
		var dark := 1.0 - smoothstep(5.5, 7.5, h) * (1.0 - smoothstep(17.0, 19.0, h))
		_light.light_energy = lerpf(0.8, 4.0, dark) * (0.94 + 0.06 * sin(t * 1.7))
		_pool_light.light_energy = lerpf(0.4, 1.8, dark)


## Wakes or stills the fountain, at once or over some seconds: the basin fills, the witches pour,
## the runes light from the bottom up and the crystal rises.
func wake(on: bool, seconds: float) -> void:
	_awake = false
	for jet in _jets:
		jet.emitting = on
		jet.visible = on
	_surface.visible = on
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for i in _runes.size():
		var lit := func() -> void: _runes[i].material_override = Palette.toon(RUNE if on else SHADE, 1.0, on)
		if seconds > 0.0 and on:
			tween.tween_callback(lit).set_delay(seconds * (0.2 + 0.12 * (i % 5)))
		else:
			lit.call()
	var gem := Gem.paint(CRYSTAL if on else Color("8f8aa6"), 0.9 if on else 0.0)
	for g in _gems:
		g.material_override = gem
	_light.visible = on
	_pool_light.visible = on
	if on and seconds > 0.0:
		_surface.position.y = WATER_Y - 0.6
		tween.tween_property(_surface, "position:y", WATER_Y, seconds)
		_crystal.position.y = CRYSTAL_Y - 0.55
		tween.tween_property(_crystal, "position:y", CRYSTAL_Y, seconds)
		_light.light_energy = 0.0
		tween.tween_property(_light, "light_energy", 0.8, seconds)
		tween.chain().tween_callback(func(): _awake = true)
	else:
		_surface.position.y = WATER_Y
		_crystal.position.y = CRYSTAL_Y if on else CRYSTAL_Y - 0.55
		_light.light_energy = 0.8
		_awake = on
		tween.tween_interval(0.01)


func _disc(radius: float, height: float, y: float, color: Color, motif := "", sides := 48, top := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = radius
	cm.top_radius = top if top >= 0.0 else radius
	cm.height = height
	cm.radial_segments = sides
	cm.rings = 0
	mi.mesh = cm
	mi.position.y = y + height / 2.0
	if sides == 8:
		mi.rotation.y = PI / 8.0
	mi.material_override = Palette.toon(color)
	if motif == "brick":
		TownStone.drum(self, Vector3.ZERO, radius, top if top >= 0.0 else radius, y, y + height, 0.25 if height > 1.0 else 0.27, TownStone.SANDS, sides if sides < 12 else 0, PI / 8.0 if sides == 8 else 0.0, int(radius * 100.0))
	elif motif == "" and color != GOLD or motif == "plaster":
		var step := minf(0.025, height * 0.3)
		var up := top if top >= 0.0 else radius
		mi.mesh = TownStone.turned([[radius - step, 0.0], [radius, step], [up, height - step], [up - step, height], [0.0, height]], color, sides) if sides > 8 else Palette.cyl(up, radius, height, color, Vector3.ZERO, false, sides).mesh
		mi.material_override = Palette.craft()
		if sides > 8:
			mi.position.y = y
	add_child(mi)
	return mi


## A box standing at an angle round the centre, its +Z facing out.
func _around(a: float, r: float, size: Vector3, y: float, color: Color, motif := "") -> MeshInstance3D:
	var mi := Palette.box(size, color, Vector3(cos(a) * r, y, sin(a) * r))
	mi.rotation.y = PI / 2.0 - a
	add_child(mi)
	if motif == "brick":
		TownStone.clad(self, size, mi.transform, 0.18 if size.y < 0.5 else 0.24, TownStone.SANDS, int(a * 50.0), [1, 3] if size.x > 0.5 else [])
	return mi


func _ball(r: float, color: Color, at: Vector3, squash := Vector3.ONE, parent: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 14 if r > 0.1 else 8
	sm.rings = 7 if r > 0.1 else 4
	mi.mesh = sm
	mi.material_override = Palette.toon(color)
	mi.position = at
	mi.scale = squash
	parent.add_child(mi)
	return mi


func _steps_and_garden() -> void:
	_disc(4.45, 0.1, 0.05, TRIM)
	_disc(4.05, 0.12, 0.12, SAND, "plaster")
	# The garden wall: short curved lengths between eight posts, open soil and planting inside.
	_disc(3.45, 0.24, 0.2, Color("6b4f3f"))
	_disc(3.4, 0.05, 0.42, Color("6fa04a"))
	for i in 40:
		var a := TAU * (i + 0.5) / 40.0
		_around(a, 3.55, Vector3(0.58, 0.36, 0.26), 0.4, SAND, "brick")
		_around(a, 3.55, Vector3(0.6, 0.07, 0.34), 0.61, TRIM)
	for i in 8:
		var a := TAU * i / 8.0 + PI / 8.0
		_around(a, 3.55, Vector3(0.44, 0.6, 0.44), 0.5, SAND, "plaster")
		_around(a, 3.55, Vector3(0.52, 0.08, 0.52), 0.83, TRIM)
		TownStone.ball(self, Vector3(cos(a) * 3.55, 0.86, sin(a) * 3.55), 0.15)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var kit := Foliage.new()
	var leaves: Array[Transform3D] = []
	var blooms: Array[Transform3D] = []
	for i in 34:
		var a := TAU * i / 34.0 + rng.randf_range(-0.05, 0.05)
		var at := Vector3(cos(a), 0, sin(a)) * rng.randf_range(2.92, 3.18)
		leaves.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.0, 0.85, 1.0) * rng.randf_range(0.26, 0.36)), at + Vector3(0, 0.42, 0)))
	for i in 58:
		var a := TAU * i / 58.0 + rng.randf_range(-0.05, 0.05)
		var at := Vector3(cos(a), 0, sin(a)) * rng.randf_range(2.78, 3.32)
		blooms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.75, 1.05)), at + Vector3(0, 0.43, 0)))
	var petals := ShaderMaterial.new()
	petals.shader = Foliage.SHADER
	petals.set_shader_parameter("sway", 0.06)
	petals.set_shader_parameter("tint_leaves", false)
	petals.set_shader_parameter("flat_normals", true)
	_grow(kit._bush_mesh(0.6), leaves, [Color(0.95, 1.0, 0.9), Color(1.08, 1.05, 0.9), Color(0.85, 0.95, 0.88)], TreeKit.material("leaf", 0.006, true), rng)
	_grow(kit._flower_mesh(), blooms, FLOWERS, petals, rng)
	kit.free()


func _grow(mesh: Mesh, where: Array[Transform3D], dyes: Array, mat: Material, rng: RandomNumberGenerator) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = where.size()
	for i in where.size():
		mm.set_instance_transform(i, where[i])
		mm.set_instance_custom_data(i, dyes[rng.randi() % dyes.size()])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	add_child(mmi)


func _basin() -> void:
	var apothem := BASIN * cos(PI / 8.0)
	var side := 2.0 * BASIN * sin(PI / 8.0)
	_disc(BASIN + 0.12, 0.2, 0.32, SHADE, "plaster", 8)
	for i in 8:
		var a := TAU * i / 8.0
		_around(a, apothem - 0.16, Vector3(side - 0.12, 0.72, 0.32), 0.68, SAND, "brick")
		_around(a, apothem - 0.16, Vector3(side - 0.02, 0.12, 0.46), 1.08, TRIM)
		_around(a, apothem + 0.015, Vector3(0.62, 0.34, 0.03), 0.7, TRIM)
		var moon := Palette.cyl(0.11, 0.11, 0.03, SHADE, Vector3(cos(a) * (apothem + 0.035), 0.7, sin(a) * (apothem + 0.035)))
		moon.basis = Basis(Vector3.UP, PI / 2.0 - a) * Basis(Vector3.RIGHT, PI / 2.0)
		add_child(moon)
		var corner := a + PI / 8.0
		_around(corner, BASIN - 0.1, Vector3(0.4, 0.95, 0.4), 0.75, SAND.lightened(0.06), "plaster")
		_around(corner, BASIN - 0.1, Vector3(0.5, 0.1, 0.5), 1.26, TRIM)
	_disc(BASIN - 0.3, 0.02, 0.4, Color("6f9fc0"), "", 8)


## The tapering rune tower in the middle, buttressed on its corners.
func _tower() -> void:
	_disc(1.0, 0.55, 0.4, SAND, "brick", 8, 0.92)
	_disc(1.06, 0.1, 0.95, TRIM, "", 8)
	_disc(0.74, 1.75, 1.05, SAND, "brick", 8, 0.56)
	_disc(0.78, 0.12, 2.76, TRIM, "", 8, 0.84)
	_disc(0.7, 0.16, 2.88, SAND, "plaster", 8, 0.62)
	_disc(0.5, 0.1, 3.04, GOLD, "", 8, 0.42)
	for i in 4:
		var a := PI / 2.0 * i + PI / 4.0
		var rib := _around(a, 0.74, Vector3(0.2, 1.9, 0.24), 1.86, TRIM, "plaster")
		rib.rotate_object_local(Vector3.RIGHT, -0.1)
		_ball(0.12, GOLD, Vector3(cos(a) * 0.8, 3.0, sin(a) * 0.8))
		# A cage of gold ribs round the crystal.
		var last := Vector3.INF
		for k in 13:
			var t := k / 12.0
			var out := 0.44 + sin(t * PI) * 0.34 - t * 0.44
			var p := Vector3(cos(a) * out, 3.05 + t * 2.1, sin(a) * out)
			if last != Vector3.INF:
				var bar := Palette.cyl(0.028, 0.028, last.distance_to(p) + 0.02, GOLD, (last + p) / 2.0)
				bar.quaternion = Quaternion(Vector3.UP, (p - last).normalized())
				add_child(bar)
			last = p
	_ball(0.09, GOLD, Vector3(0, 5.18, 0))
	add_child(Palette.cyl(0.0, 0.05, 0.34, GOLD, Vector3(0, 5.4, 0)))


## Folded out of paper: two sides, a flat bottom, and the peak in the middle.
func _boat(i: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bow := Vector3(0, 0.125, 0.25)
	var stern := Vector3(0, 0.125, -0.25)
	var peak := Vector3(0, 0.175, 0)
	for s: float in [-1.0, 1.0]:
		var rail := Vector3(0.085 * s, 0.085, 0)
		var low := [Vector3(0.035 * s, 0, 0.11), Vector3(0.035 * s, 0, -0.11)]
		for f: Array in [[bow, low[0], rail], [rail, low[0], low[1]], [rail, low[1], stern], [Vector3(0, 0.03, 0.10), peak, Vector3(0, 0.03, -0.10)], [low[0], low[1], Vector3(0, 0, 0)]]:
			for v: Vector3 in f:
				st.add_vertex(v)
	st.generate_normals()
	var boat := MeshInstance3D.new()
	boat.mesh = st.commit()
	var paper := Palette.toon(BOATS[i][2]).duplicate() as StandardMaterial3D
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	boat.material_override = paper
	_live.add_child(boat)
	_boats.append(boat)


func _water() -> void:
	_surface = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = BASIN - 0.22
	cm.bottom_radius = BASIN - 0.22
	cm.height = 0.02
	cm.radial_segments = 8
	cm.rings = 0
	_surface.mesh = cm
	_surface.rotation.y = PI / 8.0
	var mat := ShaderMaterial.new()
	mat.shader = WATER
	mat.set_shader_parameter("shallow", Color("7fd8ff"))
	mat.set_shader_parameter("deep", Color("3f8fe0"))
	_surface.material_override = mat
	_surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_live.add_child(_surface)
	_pool_light = OmniLight3D.new()
	_pool_light.light_color = Color("7fb8ff")
	_pool_light.light_energy = 0.7
	_pool_light.omni_range = 3.4
	_pool_light.position.y = 1.5
	_live.add_child(_pool_light)


## A little stone witch on a plinth in the water, tipping a jar toward the rim.
func _witch(a: float) -> void:
	var w := Node3D.new()
	w.position = Vector3(cos(a) * 1.5, 0.5, sin(a) * 1.5)
	w.rotation.y = PI / 2.0 - a
	add_child(w)
	TownStone.put(w, TownStone.turned([[0.32, -0.03], [0.32, 0.05], [0.27, 0.09], [0.24, 0.16], [0.23, 0.46], [0.26, 0.53], [0.31, 0.57], [0.31, 0.655], [0.0, 0.655]], SAND), Transform3D())
	var hers := func(line: Array, sides: int, flutes: int, deep: float, dye: Color, xf := Transform3D()) -> void:
		TownStone.put(w, TownStone.turned(line, dye, sides, flutes, deep), xf)
	hers.call([[0.255, 0.65], [0.245, 0.69], [0.205, 0.80], [0.155, 0.93], [0.105, 1.04], [0.078, 1.09]], 48, 9, 0.09, STATUE)       # the skirt falls in folds
	hers.call([[0.080, 1.08], [0.088, 1.13], [0.108, 1.20], [0.100, 1.245], [0.045, 1.275], [0.038, 1.32]], 20, 0, 0.0, STATUE, Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.8)), Vector3.ZERO))
	hers.call([[0.092, 1.075], [0.092, 1.105]], 20, 0, 0.0, STATUE.darkened(0.18))
	hers.call([[0.0, 1.29], [0.050, 1.30], [0.088, 1.345], [0.100, 1.40], [0.096, 1.46]], 20, 0, 0.0, STATUE)
	hers.call([[0.0, 1.14], [0.05, 1.14], [0.095, 1.20], [0.118, 1.30], [0.116, 1.40], [0.10, 1.46]], 24, 8, 0.10, STATUE.darkened(0.10), Transform3D(Basis(), Vector3(0, 0, -0.035)))    # her hair
	var tilt := Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(0, 1.445, 0))
	hers.call([[0.0, -0.012], [0.16, -0.020], [0.255, 0.004], [0.262, 0.014], [0.17, 0.006], [0.112, 0.020], [0.100, 0.085], [0.080, 0.17], [0.046, 0.27], [0.012, 0.37], [0.0, 0.385]], 28, 0, 0.0, STATUE.darkened(0.06), tilt)
	hers.call([[0.114, 0.020], [0.107, 0.060]], 24, 0, 0.0, STATUE.darkened(0.2), tilt)
	for side: float in [-1.0, 1.0]:
		var from := Vector3(side * 0.098, 1.215, 0.01)
		var hand := Vector3(side * 0.072, 1.15, 0.31)
		var way := (hand - from).normalized()
		var x := Vector3.UP.cross(way).normalized()
		hers.call([[0.0, -0.045], [0.036, -0.028], [0.045, 0.0], [0.040, 0.10], [0.052, 0.20], [0.064, 0.235], [0.026, 0.238], [0.024, 0.29], [0.028, 0.315], [0.0, 0.335]], 14, 0, 0.0, STATUE, Transform3D(Basis(x, way, x.cross(way)), from))
	hers.call([[0.0, -0.13], [0.052, -0.13], [0.080, -0.07], [0.086, -0.01], [0.066, 0.06], [0.046, 0.085], [0.062, 0.12], [0.050, 0.12], [0.036, 0.08], [0.0, 0.06]], 20, 0, 0.0, STATUE.darkened(0.15), Transform3D(Basis(Vector3.RIGHT, 1.15), Vector3(0, 1.17, 0.36)))
	_jets.append(_stream(w.transform * Vector3(0, 1.14, 0.47), Vector3(cos(a), 0.5, sin(a))))


## A pouring arc of water: many small drops along one path.
func _stream(at: Vector3, toward: Vector3) -> GPUParticles3D:
	var parts := GPUParticles3D.new()
	parts.amount = 70
	parts.lifetime = 0.36
	parts.preprocess = 0.5
	var pm := ParticleProcessMaterial.new()
	pm.direction = toward
	pm.spread = 3.5
	pm.initial_velocity_min = 0.36
	pm.initial_velocity_max = 0.48
	pm.gravity = Vector3(0, -9.8, 0)
	pm.scale_min = 0.04
	pm.scale_max = 0.075
	parts.process_material = pm
	var drop := SphereMesh.new()
	drop.radius = 0.5
	drop.height = 1.6
	drop.radial_segments = 6
	drop.rings = 3
	drop.material = Palette.toon(Color("d8f3ff"), 0.85)
	parts.draw_pass_1 = drop
	parts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parts.position = at
	_live.add_child(parts)
	return parts


func _moon_crystal() -> void:
	# Rune windows on the four faces: a pointed arch of light with a sign in it.
	for i in 4:
		var a := PI / 2.0 * i
		for part: Array in [[Vector3(0.24, 0.62, 0.04), 0.0, 1.62], [Vector3(0.17, 0.17, 0.04), PI / 4.0, 1.93]]:
			var pane := Palette.box(part[0], RUNE, Vector3.ZERO)
			pane.basis = Basis(Vector3.UP, PI / 2.0 - a) * Basis(Vector3.RIGHT, -0.1) * Basis(Vector3.BACK, part[1])
			pane.position = Vector3(cos(a), 0, sin(a)) * (0.655 - (part[2] - 1.62) * 0.1) + Vector3(0, part[2], 0)
			_live.add_child(pane)
			_runes.append(pane)
		var mark := Palette.box(Vector3(0.05, 0.3, 0.02), TRIM, Vector3.ZERO)
		mark.basis = Basis(Vector3.UP, PI / 2.0 - a) * Basis(Vector3.RIGHT, -0.1)
		mark.position = Vector3(cos(a), 0, sin(a)) * 0.685 + Vector3(0, 1.66, 0)
		_live.add_child(mark)
	_crystal = Node3D.new()
	_crystal.position.y = CRYSTAL_Y
	_live.add_child(_crystal)
	var gem := Gem.shard(1.0, 1.67, CRYSTAL, 1, 0.9, true)
	gem.position.y = 0.215
	_crystal.add_child(gem)
	_gems.append(gem)
	_light = OmniLight3D.new()
	_light.light_color = Color("b9a8ff")
	_light.omni_range = 12.0
	_light.position.y = CRYSTAL_Y
	_live.add_child(_light)
	# Motes of light rising off the crystal.
	var motes := GPUParticles3D.new()
	motes.amount = 26
	motes.lifetime = 3.2
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.35
	pm.direction = Vector3.UP
	pm.spread = 14.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 0.8
	pm.gravity = Vector3(0.05, 0.1, 0)
	pm.scale_min = 0.03
	pm.scale_max = 0.07
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0.2))
	fade.add_point(Vector2(0.3, 1.0))
	fade.add_point(Vector2(1, 0))
	var fade_tex := CurveTexture.new()
	fade_tex.curve = fade
	pm.scale_curve = fade_tex
	motes.process_material = pm
	var mote := SphereMesh.new()
	mote.radial_segments = 6
	mote.rings = 3
	mote.material = Palette.toon(Color("d8ccff"), 1.0, true)
	motes.draw_pass_1 = mote
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.position.y = CRYSTAL_Y + 0.6
	_live.add_child(motes)
	_jets.append(motes)
