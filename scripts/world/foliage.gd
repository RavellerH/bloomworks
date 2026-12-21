class_name Foliage
extends Node3D
## Ground cover over the island: grass tufts, bushes, wildflowers and small rocks, scattered in
## noisy clumps and batched into one MultiMesh per kind per square. Visual only (no collision);
## each kind fades out at its own distance. Keeps clear of the factory meadow, paths, the plaza,
## town buildings, water and steep ground.

const SHADER := preload("res://scripts/world/foliage.gdshader")
const CHUNK := 64.0
const REACH := 7  # chunks from the centre in each direction
const SEED := 4242
const MEADOW_CLEAR := 42.0
## Ground textures where nothing green grows (rocks still do).
const BARREN := [Biomes.Tex.SNOW, Biomes.Tex.SAND, Biomes.Tex.SANDSTONE, Biomes.Tex.ASH, Biomes.Tex.LAVA]
const FLOWER_COLORS := [Color("ff9cc6"), Color("fff4c2"), Color("c9b6ff"), Color("ffffff"), Color("ffb37a"), Color("8fd3ff")]
## kind: [visible to (m), fade margin (m), casts shadow, sway, tint leaves, flat normals]
const KINDS := {
	"grass": [95.0, 25.0, false, 0.2, true, true],
	"flower": [110.0, 25.0, false, 0.22, false, true],
	"bush": [170.0, 35.0, true, 0.035, true, false],
	"rock": [320.0, 50.0, true, 0.0, true, false],
}

var _meshes := {}
var _clumps := FastNoiseLite.new()
var _blooms := FastNoiseLite.new()
var _blobs := FastNoiseLite.new()


func _ready() -> void:
	_clumps.seed = SEED
	_clumps.frequency = 0.022
	_blooms.seed = SEED + 1
	_blooms.frequency = 0.03
	_blobs.frequency = 1.6
	_meshes.grass = _grass_mesh()
	_meshes.flower = _flower_mesh()
	_meshes.bush = _bush_mesh()
	_meshes.rock = _rock_mesh()
	var materials := {}
	for kind in KINDS:
		var k: Array = KINDS[kind]
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter("sway", k[3])
		mat.set_shader_parameter("tint_leaves", k[4])
		mat.set_shader_parameter("flat_normals", k[5])
		materials[kind] = mat
	for cx in range(-REACH, REACH):
		for cz in range(-REACH, REACH):
			var placed := _scatter(cx, cz)
			for kind in placed:
				if placed[kind].is_empty():
					continue
				_batch(kind, placed[kind], materials[kind], Vector3((cx + 0.5) * CHUNK, 0, (cz + 0.5) * CHUNK))


func _scatter(cx: int, cz: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(cx, cz)) + SEED
	var out := {"grass": [], "flower": [], "bush": [], "rock": []}
	var x0 := cx * CHUNK
	var z0 := cz * CHUNK
	for i in 260:
		var c := Vector2(x0 + rng.randf() * CHUNK, z0 + rng.randf() * CHUNK)
		if _clumps.get_noise_2dv(c) < -0.3:
			continue
		var golden := _blooms.get_noise_2dv(c * 0.5) > 0.35
		for j in rng.randi_range(4, 9):
			var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 1.8
			var y := _ground(p, 0.45)
			if not is_nan(y):
				var tint := Color(rng.randf_range(0.85, 1.1), rng.randf_range(0.92, 1.08), rng.randf_range(0.8, 1.0))
				if golden:
					tint = Color(1.35, 1.12, 0.55)
				out.grass.append([_xform(rng, p, y, rng.randf_range(0.75, 1.35)), tint])
	for i in 40:
		var c := Vector2(x0 + rng.randf() * CHUNK, z0 + rng.randf() * CHUNK)
		if _blooms.get_noise_2dv(c) < 0.0:
			continue
		var color: Color = FLOWER_COLORS[rng.randi() % FLOWER_COLORS.size()]
		for j in rng.randi_range(3, 8):
			var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 2.2
			var y := _ground(p, 0.4)
			if not is_nan(y):
				out.flower.append([_xform(rng, p, y, rng.randf_range(0.8, 1.25)), color])
	for i in 55:
		var c := Vector2(x0 + rng.randf() * CHUNK, z0 + rng.randf() * CHUNK)
		if _clumps.get_noise_2dv(c * 1.3) < -0.2:
			continue
		for j in rng.randi_range(1, 3):
			var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 1.6
			var y := _ground(p, 0.5)
			if not is_nan(y):
				var g := rng.randf_range(0.85, 1.15)
				out.bush.append([_xform(rng, p, y - 0.1, rng.randf_range(0.7, 1.4)), Color(g * rng.randf_range(0.9, 1.1), g, g * rng.randf_range(0.85, 1.0))])
	for id in Town.BUILDINGS:
		var bd: Dictionary = Town.BUILDINGS[id]
		var rect := Rect2(Vector2(bd.tile) * Town.TILE, Vector2(bd.size) * Town.TILE).grow(0.75)
		if not Rect2(x0, z0, CHUNK, CHUNK).has_point(rect.get_center()):
			continue
		var d: Array = Town.door(id)
		var door := Vector2(d[0].x, d[0].z)
		var corners := [rect.position, rect.position + Vector2(rect.size.x, 0), rect.end, rect.position + Vector2(0, rect.size.y)]
		for e in 4:
			var a: Vector2 = corners[e]
			var b: Vector2 = corners[(e + 1) % 4]
			var steps := int(a.distance_to(b) / 1.3)
			for k in steps + 1:
				var p := a.lerp(b, float(k) / steps) + Vector2(rng.randf_range(-0.15, 0.15), rng.randf_range(-0.15, 0.15))
				if p.distance_to(door) < 2.4 or rng.randf() < 0.3:
					continue
				var y := Island.height(p.x, p.y)
				if Island.data != null and Island.data.get_control_base_id(Vector3(p.x, y, p.y)) == 2:
					continue
				var g := rng.randf_range(0.85, 1.15)
				out.bush.append([_xform(rng, p, y - 0.1, rng.randf_range(0.55, 0.9)), Color(g, g, g * 0.95)])
				if rng.randf() < 0.35:
					out.flower.append([_xform(rng, p + Vector2(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.6, 0.6)), y, 1.0), FLOWER_COLORS[rng.randi() % FLOWER_COLORS.size()]])
	for i in 18:
		var p := Vector2(x0 + rng.randf() * CHUNK, z0 + rng.randf() * CHUNK)
		var y := _ground(p, 9.0)
		if is_nan(y) or (_slope(p, y) < 0.3 and rng.randf() > 0.25):
			continue
		var s := rng.randf_range(0.35, 1.3)
		var t := _xform(rng, p, y - s * 0.18, s)
		t.basis = t.basis * Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)))
		var g := rng.randf_range(0.88, 1.08)
		out.rock.append([t, Color(g, g, g)])
	return out


func _xform(rng: RandomNumberGenerator, p: Vector2, y: float, s: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(p.x, y - 0.02, p.y))


func _slope(p: Vector2, y: float) -> float:
	return maxf(absf(Island.height(p.x + 1.0, p.y) - y), absf(Island.height(p.x, p.y + 1.0) - y))


## Ground height at `p`, or NAN where nothing should grow.
func _ground(p: Vector2, max_slope: float) -> float:
	var r := p.length()
	if r > 418.0 or r < MEADOW_CLEAR:
		return NAN
	if absf(p.x) < 4.5 and p.y < 6.0 and p.y > -80.0:
		return NAN
	var lake: Vector2 = Island.LAKE[0]
	if p.distance_to(lake) < Island.LAKE[1] + 3.0:
		return NAN
	var plaza := Vector2(Town.PLAZA.x, Town.PLAZA.z)
	var off := p - plaza
	if off.length() < Town.plaza_radius(off.angle()) + 1.2:
		return NAN
	for lane in Island.LANES:
		var a: Vector2 = lane[0]
		var b: Vector2 = lane[1]
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		if p.distance_to(a + (b - a) * t) < lane[2] + 0.8:
			return NAN
	for id in Town.BUILDINGS:
		var bd: Dictionary = Town.BUILDINGS[id]
		var rect := Rect2(Vector2(bd.tile) * Town.TILE, Vector2(bd.size) * Town.TILE).grow(0.3)
		if rect.has_point(p):
			return NAN
	var y := Island.height(p.x, p.y)
	if y < Island.SEA_LEVEL + 0.5:
		return NAN
	if Island.data != null:
		var tex := Island.data.get_control_base_id(Vector3(p.x, y, p.y))
		if tex == Biomes.Tex.PATH or (max_slope < 9.0 and tex in BARREN):
			return NAN
	if max_slope < 9.0 and _slope(p, y) > max_slope:
		return NAN
	return y


func _batch(kind: String, items: Array, mat: ShaderMaterial, centre: Vector3) -> void:
	var k: Array = KINDS[kind]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _meshes[kind]
	mm.instance_count = items.size()
	for i in items.size():
		mm.set_instance_transform(i, items[i][0])
		mm.set_instance_custom_data(i, items[i][1])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = kind.capitalize()
	mmi.set_meta("kind", kind)
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k[2] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = k[0]
	mmi.visibility_range_end_margin = k[1]
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(mmi)


## One tapered, bent blade from `base` toward `dir`, coloured dark at the root and light at the tip.
func _blade(st: SurfaceTool, base: Vector3, dir: Vector3, h: float, w: float, root: Color, tip: Color) -> void:
	var side := dir.cross(Vector3.UP).normalized() * w
	var mid := base + dir * h * 0.18 + Vector3(0, h * 0.55, 0)
	var top := base + dir * h * 0.45 + Vector3(0, h, 0)
	var mc := root.lerp(tip, 0.55)
	var quad := [[base - side, root], [base + side, root], [mid + side * 0.6, mc], [mid - side * 0.6, mc]]
	for idx in [0, 1, 2, 0, 2, 3]:
		st.set_color(quad[idx][1])
		st.add_vertex(quad[idx][0])
	st.set_color(mc)
	st.add_vertex(mid - side * 0.6)
	st.add_vertex(mid + side * 0.6)
	st.set_color(tip)
	st.add_vertex(top)


func _grass_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 11:
		var a := rng.randf() * TAU
		var dir := Vector3(cos(a), 0, sin(a))
		_blade(st, dir * rng.randf_range(0.0, 0.16), dir * rng.randf_range(0.25, 0.6), rng.randf_range(0.35, 0.7), 0.045, Color("4f8a3c"), Color("c6e887"))
	return st.commit()


func _flower_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 6:
		var a := rng.randf() * TAU
		var dir := Vector3(cos(a), 0, sin(a))
		_blade(st, dir * 0.05, dir * 0.5, rng.randf_range(0.18, 0.3), 0.04, Color("4f8a3c"), Color("9fd07c"))
	for i in 5:
		var a := TAU * i / 5.0 + rng.randf_range(-0.3, 0.3)
		var base := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.04, 0.16)
		var h := rng.randf_range(0.28, 0.46)
		var lean := Vector3(cos(a), 0, sin(a)) * 0.06
		_blade(st, base, lean, h, 0.012, Color("4f8a3c"), Color("6fb85a"))
		_blob(st, base + lean * h * 0.45 + Vector3(0, h, 0), 0.065, Color(1, 1, 1, 0), 0.15, Color(-1, 0, 0), Vector3.ONE, Vector2i(5, 2))
	return st.commit()


func _bush_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var parts := [[Vector3(0, 0.42, 0), 0.5]]
	for i in 4:
		var a := TAU * i / 4.0 + rng.randf_range(-0.3, 0.3)
		parts.append([Vector3(cos(a) * 0.38, rng.randf_range(0.25, 0.4), sin(a) * 0.38), rng.randf_range(0.3, 0.4)])
	for part in parts:
		_blob(st, part[0], part[1], Color("3f7a3a"), 0.28, Color("8cc867"), Vector3.ONE, Vector2i(6, 4))
	st.generate_normals()
	return st.commit()


func _rock_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_blob(st, Vector3(0, 0.22, 0), 0.5, Color("9a8fae"), 0.4, Color("cfc6da"), Vector3(1.0, 0.55, 0.85), Vector2i(8, 5))
	st.generate_normals()
	return st.commit()


## A lumpy low-poly sphere; vertex colour runs from `low` at the bottom to `high` on top.
func _blob(st: SurfaceTool, centre: Vector3, radius: float, low: Color, rough: float, high := Color(-1, 0, 0), squash := Vector3.ONE, detail := Vector2i(7, 4)) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = detail.x
	sphere.rings = detail.y
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for idx in indices:
		var v := verts[idx]
		var p := v * radius * (1.0 + _blobs.get_noise_3dv(v * 2.0 + centre * 3.0) * rough) * squash
		st.set_color(low if high.r < 0.0 else low.lerp(high, clampf(v.y * 0.5 + 0.5, 0.0, 1.0)))
		if high.r < 0.0:
			st.set_normal(v)
		st.add_vertex(centre + p)
