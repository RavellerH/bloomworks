class_name TownView
extends Node3D
## Draws Moonwell Town from Town's layout data: tiered terraces, ramps, plaza, buildings,
## market/cafe props, and trees. Spawns one NPC per entry in Town.NPCS.

const NPC := preload("res://scripts/town/npc.gd")
const TOWNSFOLK := preload("res://scripts/town/townsfolk.gd")
## Unnamed townsfolk per tier (plaza, Main Street, uptown).
const CROWD := [6, 3, 2]
const COBBLE := Color("bcb2c8")
const MEADOW_LANE := preload("res://scripts/world/meadow_lane.gdshader")
const WATER := preload("res://scripts/world/water.gdshader")
const STONE_PAINT := ["cec6da", "a397ba"]
const MOSS := Color("86b46a")
const SAKURA := [Color("ffb7d5"), Color("ffc9de"), Color("f7a1c4"), Color("ffd9e8")]
const FOREST := preload("res://scripts/world/forest_meshes.gd")
const STONE := Color("cfcade")
const AWNINGS := [Color("ff9cc6"), Color("8dd8ff"), Color("ffd56b"), Color("9fd88a")]
const TREE_SEED := 11
## Static town meshes are merged into one mesh per material per square of this size (metres):
## the same picture with a few hundred draws instead of tens of thousands, still frustum-culled.
const MERGE_CELL := 16.0

var _rocks: Array[ArrayMesh] = []
var _fountain_water: Array[GeometryInstance3D] = []
var _fountain_moon: Node3D
var _poles: Array[Vector3] = []
## Paints per building material: wall, wainscot, floor, roof.
const STYLE := {
	"timber": {"wall": "fff4e0:0.10:halftimber:6b4a3a", "low": "c98b5a:0.35:planks:6b4a3a", "floor": "c98b5a:0.40:boards:6b4a3a", "roof": "b5654f:0.25:shingle:000000"},
	"stone": {"wall": "efe8f4:0.12:plaster:cbbfd9", "low": "bdb7cf:0.30:brick:8f88a6", "floor": "c9c2d8:0.25:tiles:8f88a6", "roof": "6c8fb3:0.20:rooftile:000000"},
	"brick": {"wall": "e39a85:0.25:brick:f4e6dc", "low": "8f6a8a:0.25:planks:5a3d5c", "floor": "b8705f:0.30:herringbone:6b4a3a", "roof": "8a4f5c:0.25:shingle:000000"},
}


func _ready() -> void:
	_build_plaza()
	_build_terraces()
	_build_ramps()
	for id in Town.BUILDINGS:
		_build_building(id)
	for i in Town.STALLS.size():
		_build_stall(Town.STALLS[i], AWNINGS[i % AWNINGS.size()])
	for t in Town.CAFE_TABLES:
		_build_cafe_table(t)
	for bed in Town.FLOWER_BEDS:
		_build_flower_bed(bed)
	add_child(TownWalls.new())
	_build_trees()
	_build_pond_and_bridge()
	_build_railings()
	_build_street_furniture()
	_build_request_board()
	_build_plaza_strings()
	_build_market_clutter()
	for id in Town.BUILDINGS:
		_dress_building(id)
	add_child(TownStreet.new())
	_build_crowd()
	_merge_static()
	add_child(CaravanView.new())
	for id in Town.NPCS:
		if Town.NPCS[id].get("caravan", false):
			continue
		var npc := NPC.new()
		npc.id = id
		var spot: Vector3 = Town.place(Town.scheduled(id)[0])[0]
		npc.position = spot
		add_child(npc)


func _piece(type: String, material: String, key: String, dir := 0, p := {}) -> Node3D:
	# "town" as the collider key: the build ray sees it, but nothing can dismantle it.
	var node := StructureView.build_piece(type, material, "town", p)
	node.transform = Structures.piece_transform(key, dir)
	if type in StructureView.ROOF_TYPES:
		node.basis = Basis()
	add_child(node)
	return node


func _build_building(id: String) -> void:
	var b: Dictionary = Town.BUILDINGS[id]
	var t: Vector2i = b.tile
	var s: Vector2i = b.size
	var y := Town.building_y(id)
	var style: Dictionary = STYLE[b.material]
	var wall_p := {"paint": style.wall, "paint_b": style.wall, "paint_low": style.low, "paint_b_low": style.low}
	var door_key: String = {
		"S": "edge|%d|0|%d|0" % [t.x, t.y + s.y],
		"N": "edge|%d|0|%d|0" % [t.x, t.y],
		"E": "edge|%d|0|%d|1" % [t.x + s.x, t.y],
		"W": "edge|%d|0|%d|1" % [t.x, t.y],
	}[b.door]
	for x in s.x:
		for z in s.y:
			_piece("foundation", "stone", "tile|%d|0|%d" % [t.x + x, t.y + z], 0, {"paint": style.floor}).position.y += y
	for level in b.storeys:
		if level > 0:
			for x in s.x:
				for z in s.y:
					_piece("floor", b.material, "tile|%d|%d|%d" % [t.x + x, level, t.y + z], 0, {"paint": style.floor}).position.y += y
		var edges: Array[String] = []
		for x in s.x:
			edges.append("edge|%d|%d|%d|0" % [t.x + x, level, t.y])
			edges.append("edge|%d|%d|%d|0" % [t.x + x, level, t.y + s.y])
		for z in s.y:
			edges.append("edge|%d|%d|%d|1" % [t.x, level, t.y + z])
			edges.append("edge|%d|%d|%d|1" % [t.x + s.x, level, t.y + z])
		for i in edges.size():
			if edges[i] == door_key:
				var door := _piece("wall_door", b.material, edges[i], 0, wall_p)
				door.position.y += y
				door.get_node("Hinge").rotation_degrees.y = StructureView.DOOR_OPEN_DEG
			else:
				var kind: String = ["wall_window_box", "wall_window", "wall"][i % 3] if level == 0 else ["wall_window_arch", "wall_window", "wall"][i % 3]
				var wall := _piece(kind, b.material, edges[i], 0, wall_p)
				wall.position.y += y
				wall.set_meta("town_edge", edges[i])
	var roof_tiles := {}
	for x in s.x:
		for z in s.y:
			roof_tiles[Vector2i(t.x + x, t.y + z)] = true
	var roof: String = b.get("roof", "roof_auto")
	for tile: Vector2i in roof_tiles:
		_piece(roof, b.material, "tile|%d|%d|%d" % [tile.x, b.storeys, tile.y], 0,
			{"paint": style.roof, "paint_b": style.wall, "roof_tiles": roof_tiles, "tile": tile}).position.y += y
	var d: Array = Town.door(id)
	var out: Vector3 = d[1]
	var side := Vector3(out.z, 0, -out.x)
	var centre := Town.center(id)
	var depth: float = (s.y if out.z != 0 else s.x) * Town.TILE
	var width: float = (s.x if out.z != 0 else s.y) * Town.TILE
	if b.get("chimney", false):
		var base := centre - out * (depth / 2.0 - 0.9) + side * (width / 2.0 - 0.9) + Vector3(0, b.storeys * StructureView.S, 0)
		for i in 4:
			var block := StructureView.build_piece("chimney", "stone", "town" if i == 3 else "")
			block.position = base + Vector3(0, i, 0)
			add_child(block)
	if b.get("porch", false) and b.storeys > 1:
		_build_porch(id, roof_tiles, wall_p, style)
	if b.name != "":
		_build_sign(id, b.name)


## A balcony on the door side: floor tiles at level 1 on posts, railed round, a glass door out.
func _build_porch(id: String, house: Dictionary, wall_p: Dictionary, style: Dictionary) -> void:
	var b: Dictionary = Town.BUILDINGS[id]
	var y := Town.building_y(id)
	var step: Vector2i = {"S": Vector2i(0, 1), "N": Vector2i(0, -1), "E": Vector2i(1, 0), "W": Vector2i(-1, 0)}[b.door]
	var porch := {}
	for tile: Vector2i in house:
		if not house.has(tile + step):
			porch[tile + step] = true
	var posts := {}
	for tile: Vector2i in porch:
		_piece("floor", b.material, "tile|%d|1|%d" % [tile.x, tile.y], 0, {"paint": style.floor}).position.y += y
		var edges := {Vector2i(0, -1): "edge|%d|1|%d|0" % [tile.x, tile.y], Vector2i(0, 1): "edge|%d|1|%d|0" % [tile.x, tile.y + 1],
			Vector2i(-1, 0): "edge|%d|1|%d|1" % [tile.x, tile.y], Vector2i(1, 0): "edge|%d|1|%d|1" % [tile.x + 1, tile.y]}
		for dir: Vector2i in edges:
			var n: Vector2i = tile + dir
			if porch.has(n) or house.has(n):
				continue
			_piece("railing", b.material, edges[dir], 0, {"paint": wall_p.paint_low}).position.y += y
		var far := Vector2(tile.x + 0.5, tile.y + 0.5) + Vector2(step) * 0.45
		var across := Vector2(absf(step.y), absf(step.x)) * 0.45
		for c in [far + across, far - across]:
			posts[Vector2i(roundi(c.x * 10), roundi(c.y * 10))] = Vector3(c.x * Town.TILE, y, c.y * Town.TILE)
	for p: Vector3 in posts.values():
		var post := StructureView.build_piece("pillar", b.material, "town", {"paint": wall_p.paint_low})
		post.position = p
		add_child(post)
	var d: Array = Town.door(id)
	var key := ""
	var t: Vector2i = b.tile
	match b.door:
		"S": key = "edge|%d|1|%d|0" % [t.x, t.y + b.size.y]
		"N": key = "edge|%d|1|%d|0" % [t.x, t.y]
		"E": key = "edge|%d|1|%d|1" % [t.x + b.size.x, t.y]
		"W": key = "edge|%d|1|%d|1" % [t.x, t.y]
	for child in get_children():
		if child.has_meta("town_edge") and child.get_meta("town_edge") == key:
			child.queue_free()
	var door := _piece("wall_door_glass", b.material, key, 0, wall_p)
	door.position.y += y


func _build_sign(id: String, text: String) -> void:
	var d: Array = Town.door(id)
	var out: Vector3 = d[1]
	var sign := Node3D.new()
	sign.position = d[0] + out * 0.2 + Vector3(0, 2.65, 0)
	sign.rotation.y = atan2(out.x, out.z)
	add_child(sign)
	sign.add_child(Palette.box(Vector3(2.6, 0.5, 0.08), Color("fff4e0")))
	var label := Label3D.new()
	label.text = text
	label.position.z = 0.05
	label.pixel_size = 0.0035
	label.font_size = 64
	label.outline_size = 0
	label.modulate = Color("5a3d5c")
	sign.add_child(label)


func _build_plaza() -> void:
	add_child(_paving())
	# Lane from meadow up to the plaza gate.
	var lane_end: float = Town.PLAZA.z + Town.PLAZA_SIZE / 2.0
	var lane := MeshInstance3D.new()
	var surface := PlaneMesh.new()
	surface.size = Vector2(5.6, -lane_end + 2.4)
	lane.mesh = surface
	lane.position = Vector3(0, 0.026, lane_end / 2.0 + 1.2)
	lane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = MEADOW_LANE
	lane.material_override = material
	add_child(lane)

	var f := Town.PLAZA
	var before := get_child_count()
	_build_fountain(f)
	for i in range(before, get_child_count()):
		var part := get_child(i)
		if part is GPUParticles3D or part is MeshInstance3D and part.material_override is ShaderMaterial and part.material_override.shader == WATER:
			_fountain_water.append(part)
	set_fountain(StoryState.has_flag("fountain_fixed"), 0.0)
	for i in Town.PLAZA_TREES.size():
		_sakura(f + Town.PLAZA_TREES[i], i)
	for a in [0.0, PI]:
		_mound(f + Vector3(cos(a), 0, sin(a)) * 6.8, a)
	var wobble := [0.35, -0.3, 0.3, -0.35]
	for i in 4:
		var a: float = TAU * i / 4.0 + PI / 4.0 + wobble[i]
		var p := f + Vector3(cos(a), 0, sin(a)) * (Town.plaza_radius(a) + 0.7)
		_poles.append(p)
		_lamp(p, f - p)


## The plaza floor: a cobbled blob with a shallow kerb, its rim fraying into loose flagstones.
func _paving() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 144
	var rim: Array[Vector3] = []
	for i in n + 1:
		var a := TAU * i / n
		rim.append(Vector3(cos(a), 0, sin(a)) * Town.plaza_radius(a))
	var top := Vector3(0, 0.07, 0)
	var low := Vector3(0, -0.3, 0)
	for i in n:
		st.set_normal(Vector3.UP)
		st.add_vertex(top)
		st.add_vertex(rim[i] + top)
		st.add_vertex(rim[i + 1] + top)
		var out := (rim[i] + rim[i + 1]).normalized()
		st.set_normal(out)
		for v in [rim[i] + top, rim[i] + low, rim[i + 1] + top, rim[i + 1] + top, rim[i] + low, rim[i + 1] + low]:
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.position = Town.PLAZA
	_skin(mi, "cobble", COBBLE, "a99cbc")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var i := 0
	while i < n:
		var a := TAU * i / n
		var r := Town.plaza_radius(a) + rng.randf_range(0.25, 1.1)
		var s := rng.randf_range(0.5, 1.0)
		var stone := _rock(rng.randi(), Vector3(s, 0.2, s * rng.randf_range(0.6, 0.95)), Town.PLAZA + Vector3(cos(a) * r, -0.02, sin(a) * r), rng.randf() * TAU)
		stone.material_override = Motifs.material("plaster", COBBLE, Color(STONE_PAINT[1]))
		i += rng.randi_range(2, 5)
	return mi


## A lumpy boulder: a noisy sphere, shared between a few variants.
func _rock(variant: int, size: Vector3, p: Vector3, yaw := 0.0, mossy := false) -> MeshInstance3D:
	if _rocks.is_empty():
		var noise := FastNoiseLite.new()
		noise.frequency = 1.4
		for v in 4:
			var sphere := SphereMesh.new()
			sphere.radius = 0.5
			sphere.height = 1.0
			sphere.radial_segments = 14
			sphere.rings = 8
			var arrays := sphere.get_mesh_arrays()
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for k in verts.size():
				var q := verts[k]
				verts[k] = q * (1.0 + noise.get_noise_3dv(q * 2.0 + Vector3(v * 9.0, 0, 0)) * 0.45)
			arrays[Mesh.ARRAY_VERTEX] = verts
			arrays[Mesh.ARRAY_NORMAL] = null
			arrays[Mesh.ARRAY_TANGENT] = null
			var st := SurfaceTool.new()
			st.create_from_arrays(arrays)
			st.generate_normals()
			_rocks.append(st.commit())
	var mi := MeshInstance3D.new()
	mi.mesh = _rocks[posmod(variant, _rocks.size())]
	mi.material_override = Palette.toon(MOSS) if mossy else Motifs.material("plaster", Color(STONE_PAINT[0]), Color(STONE_PAINT[1]))
	mi.position = p
	mi.rotation.y = yaw
	mi.scale = size
	add_child(mi)
	return mi


## A surface of revolution with a rough, hand-cut edge: profile points are (radius, height).
func _lathe(profile: PackedVector2Array, segments: int, rough: float, p: Vector3) -> MeshInstance3D:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.9
	noise.seed = int(p.y * 10.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := func(j: int, k: int) -> Vector3:
		var a := TAU * (j % segments) / segments
		var dir := Vector3(cos(a), 0, sin(a))
		var r := profile[k].x
		if r > 0.01:
			r += noise.get_noise_3dv(dir * 3.0 + Vector3(0, profile[k].y * 4.0, 0)) * rough
		return dir * r + Vector3(0, profile[k].y, 0)
	for j in segments:
		for k in profile.size() - 1:
			var a: Vector3 = ring.call(j, k)
			var b: Vector3 = ring.call(j + 1, k)
			var c: Vector3 = ring.call(j, k + 1)
			var d: Vector3 = ring.call(j + 1, k + 1)
			for v in [a, b, d, a, d, c]:
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.position = p
	mi.material_override = Motifs.material("plaster", Color(STONE_PAINT[0]), Color(STONE_PAINT[1]))
	add_child(mi)
	return mi


func _water(radius: float, p: Vector3, fall := false, height := 0.0, bottom := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = bottom if fall else radius
	cm.height = height if fall else 0.02
	cm.radial_segments = 32
	cm.rings = 1
	cm.cap_top = not fall
	cm.cap_bottom = false
	mi.mesh = cm
	var mat := ShaderMaterial.new()
	mat.shader = WATER
	mat.set_shader_parameter("fall", 1.0 if fall else 0.0)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = p
	add_child(mi)


func _spray(p: Vector3, amount: int, ring: float, speed: float, spread: float) -> void:
	var parts := GPUParticles3D.new()
	parts.amount = amount
	parts.lifetime = 0.8
	var pm := ParticleProcessMaterial.new()
	if ring > 0.0:
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		pm.emission_ring_axis = Vector3.UP
		pm.emission_ring_radius = ring
		pm.emission_ring_inner_radius = ring - 0.15
		pm.emission_ring_height = 0.05
	pm.direction = Vector3.UP
	pm.spread = spread
	pm.initial_velocity_min = speed * 0.6
	pm.initial_velocity_max = speed
	pm.gravity = Vector3(0, -9.8, 0)
	pm.scale_min = 0.035
	pm.scale_max = 0.075
	parts.process_material = pm
	var drop := SphereMesh.new()
	drop.radial_segments = 6
	drop.rings = 3
	drop.material = Palette.toon(Color("eaf9ff"), 0.85)
	parts.draw_pass_1 = drop
	parts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parts.position = p
	add_child(parts)


## A natural stone fountain: a rough-hewn basin ringed with boulders and lily pads, a stack of
## rocks carrying a small bowl that spills a curtain of water, and the moon orb on top.
func _build_fountain(f: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	_lathe(PackedVector2Array([Vector2(2.7, 0.0), Vector2(3.1, 0.06), Vector2(3.22, 0.4), Vector2(3.08, 0.62), Vector2(2.75, 0.66), Vector2(2.5, 0.5), Vector2(2.35, 0.24), Vector2(1.2, 0.18), Vector2(0.0, 0.18)]), 30, 0.14, f)
	_water(2.55, f + Vector3(0, 0.5, 0))
	var count := 12
	for i in count:
		var a := TAU * i / count + rng.randf_range(-0.12, 0.12)
		var s := rng.randf_range(0.38, 0.66)
		_rock(i, Vector3(s * 1.2, s * 0.8, s), f + Vector3(cos(a), 0, sin(a)) * rng.randf_range(2.85, 3.1) + Vector3(0, 0.6, 0), rng.randf() * TAU, i % 4 == 1)
	for i in 4:
		var a := rng.randf() * TAU
		var p := f + Vector3(cos(a), 0, sin(a)) * rng.randf_range(1.65, 2.25) + Vector3(0, 0.52, 0)
		add_child(Palette.cyl(0.24, 0.24, 0.015, Color("7fcf6a"), p))
		if i % 2 == 0:
			add_child(_sphere(0.08, SAKURA[i % SAKURA.size()], p + Vector3(0.06, 0.05, 0)))
	_rock(0, Vector3(1.5, 1.0, 1.35), f + Vector3(0, 0.55, 0), 0.4)
	_rock(1, Vector3(1.05, 0.8, 1.0), f + Vector3(0.08, 1.15, -0.05), 1.3, true)
	_rock(2, Vector3(0.75, 0.6, 0.75), f + Vector3(-0.05, 1.55, 0.04), 2.2)
	_lathe(PackedVector2Array([Vector2(0.3, 0.0), Vector2(0.85, 0.12), Vector2(1.08, 0.32), Vector2(1.02, 0.42), Vector2(0.86, 0.38), Vector2(0.7, 0.24), Vector2(0.0, 0.24)]), 22, 0.07, f + Vector3(0, 1.78, 0))
	_water(0.9, f + Vector3(0, 2.13, 0))
	_water(1.02, f + Vector3(0, 1.33, 0), true, 1.62, 1.38)
	_rock(3, Vector3(0.45, 0.4, 0.45), f + Vector3(0, 2.22, 0), 0.7)
	_fountain_moon = Node3D.new()
	_fountain_moon.position = f + Vector3(0, 2.62, 0)
	_fountain_moon.set_meta("y", _fountain_moon.position.y)
	add_child(_fountain_moon)
	var orb := _sphere(0.22, Color("c9b6ff"), Vector3.ZERO)
	orb.name = "Orb"
	_fountain_moon.add_child(orb)
	var glow := OmniLight3D.new()
	glow.name = "Light"
	glow.light_color = Color("c9b6ff")
	glow.light_energy = 0.7
	glow.omni_range = 9.0
	_fountain_moon.add_child(glow)
	_spray(f + Vector3(0, 0.53, 0), 56, 1.4, 1.4, 30.0)
	_spray(f + Vector3(0, 2.4, 0), 24, 0.0, 2.2, 10.0)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = Town.FOUNTAIN_RADIUS + 0.4
	cyl.height = 1.0
	shape.shape = cyl
	body.position = f + Vector3(0, 0.5, 0)
	body.add_child(shape)
	add_child(body)


## The fountain stands dry and its moon dark until the town project wakes it; over some seconds the
## basins fill, the curtain falls and the moon lights up.
func set_fountain(on: bool, seconds: float) -> void:
	for i in _fountain_water.size():
		var part := _fountain_water[i]
		part.visible = on
		if part is GPUParticles3D:
			part.emitting = on
		elif on and seconds > 0.0:
			var to := part.position.y
			part.position.y = to - 0.35
			part.transparency = 1.0
			var tween := create_tween().set_parallel()
			tween.tween_property(part, "position:y", to, seconds)
			tween.tween_property(part, "transparency", 0.0, seconds * 0.6)
	var glow: OmniLight3D = _fountain_moon.get_node("Light")
	glow.visible = on
	var orb: MeshInstance3D = _fountain_moon.get_node("Orb")
	orb.material_override = Palette.toon(Color("c9b6ff") if on else Color("8a84a0"), 1.0, on)
	if on and seconds > 0.0:
		glow.light_energy = 0.0
		var flare := create_tween()
		flare.tween_property(glow, "light_energy", 1.8, seconds)
		flare.tween_property(glow, "light_energy", 0.7, seconds)


## A low grassy flower mound inside the plaza, edged with stones, curving round the fountain.
func _mound(p: Vector3, a: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(p.x) + 77
	var yaw := atan2(cos(a), -sin(a))
	var grass := _rock(1, Vector3(1.7, 0.5, 4.2), p + Vector3(0, 0.02, 0), yaw + PI / 2.0)
	grass.material_override = Palette.toon(Color("9fd07c"))
	var basis := Basis(Vector3.UP, yaw + PI / 2.0)
	for i in 9:
		var t := (i / 8.0 - 0.5) * 3.8
		for side in [-0.88, 0.88]:
			if rng.randf() < 0.35:
				continue
			var s := rng.randf_range(0.3, 0.48)
			_rock(rng.randi(), Vector3(s, s * 0.55, s), p + basis * Vector3(side * sqrt(maxf(0.0, 1.0 - (t / 2.2) * (t / 2.2))) + rng.randf_range(-0.05, 0.05), 0.04, t), rng.randf() * TAU)
	var colors := [Color("ff9cc6"), Color("fff4c2"), Color("c9b6ff"), Color("ffffff")]
	for i in 22:
		var t := rng.randf_range(-1.6, 1.6)
		var w := rng.randf_range(-0.55, 0.55) * sqrt(maxf(0.0, 1.0 - (t / 2.0) * (t / 2.0)))
		var q := p + basis * Vector3(w, 0.22 - absf(w) * 0.2, t)
		add_child(Palette.cyl(0.012, 0.012, 0.26, Color("6fb85a"), q + Vector3(0, 0.08, 0)))
		add_child(_sphere(rng.randf_range(0.07, 0.11), colors[i % colors.size()], q + Vector3(0, 0.22, 0)))
	_prop("plant", p + basis * Vector3(0, 0.12, 0.2), rng.randf() * TAU, false)
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.5, 0.5, 3.6)
	shape.shape = box
	body.position = p + Vector3(0, 0.15, 0)
	body.rotation.y = yaw + PI / 2.0
	body.add_child(shape)
	add_child(body)


## A cherry tree: leaning trunk, a few limbs and a cloud of blossom, with fallen petals below.
func _sakura(p: Vector3, index: int, size := 1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 300 + index
	var tree := Node3D.new()
	tree.position = p
	tree.rotation.y = rng.randf() * TAU
	tree.scale = Vector3.ONE * size
	add_child(tree)
	var bark := Color("6b4a3a")
	var trunk := Palette.cyl(0.13, 0.26, 2.6, bark, Vector3(0, 1.25, 0))
	trunk.rotation.z = 0.12
	tree.add_child(trunk)
	for i in 3:
		var limb := Palette.cyl(0.05, 0.11, 1.5, bark)
		var a := TAU * i / 3.0 + rng.randf_range(-0.3, 0.3)
		limb.position = Vector3(cos(a) * 0.45 - 0.1, 2.75, sin(a) * 0.45)
		limb.rotation = Vector3(sin(a) * 0.8, 0, -cos(a) * 0.8)
		tree.add_child(limb)
	for i in 9:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.2, 1.4)
		var r := rng.randf_range(0.75, 1.25)
		tree.add_child(_sphere(r, SAKURA[i % SAKURA.size()], Vector3(cos(a) * d - 0.2, 3.4 + rng.randf_range(-0.4, 0.5), sin(a) * d)))
	for i in 10:
		var a := rng.randf() * TAU
		var petal := Palette.cyl(0.09, 0.09, 0.01, SAKURA[i % SAKURA.size()], Vector3(cos(a), 0.02, sin(a)) * rng.randf_range(0.6, 2.4))
		tree.add_child(petal)
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.28
	cyl.height = 2.6
	shape.shape = cyl
	shape.position.y = 1.3
	body.add_child(shape)
	tree.add_child(body)


## The tiers are real ground now (Island.TOWN_TIERS); each upper tier's rim is a curved sandstone
## retaining wall with a capstone and pilasters, broken where stairs climb through.
func _build_terraces() -> void:
	for tier in [1, 2]:
		_retaining(tier)


## Points round a tier's rim about `step` metres apart: [point, outward normal], skipping stair gaps.
static func rim(tier: int, step: float, margin: float) -> Array:
	var r: Vector2 = Island.TOWN_TIERS[tier][1]
	var count := int(TAU * sqrt((r.x * r.x + r.y * r.y) / 2.0) / step)
	var out: Array = []
	for i in count:
		var a := TAU * (i + 0.5) / count
		var p := Island.tier_point(tier, a)
		var open := false
		for k in Island.STAIRS.size():
			var s: Array = Island.STAIRS[k]
			if s[0] == tier and p.distance_to(Island.tier_point(tier, deg_to_rad(s[1]))) < s[2] / 2.0 + margin:
				open = true
		out.append([p, Island.tier_normal(tier, a), open, a])
	return out


func _retaining(tier: int) -> void:
	var top: float = Island.TOWN_TIERS[tier][2]
	var bottom := top - 4.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trim := SurfaceTool.new()
	trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := rim(tier, 0.8, 0.0)
	for i in points.size():
		var here: Array = points[i]
		var next: Array = points[(i + 1) % points.size()]
		if here[2] or next[2]:
			continue
		var a: Vector2 = here[0] - here[1] * 0.3
		var b: Vector2 = next[0] - next[1] * 0.3
		var along := Vector3(b.x - a.x, 0, b.y - a.y)
		var length := along.length()
		var basis := Basis(along / length, Vector3.UP, (along / length).cross(Vector3.UP))
		var mid := Vector3((a.x + b.x) / 2.0, (top + bottom) / 2.0, (a.y + b.y) / 2.0)
		TownWalls._box(st, mid, Vector3(length + 0.08, top - bottom, 0.9), basis)
		TownWalls._box(trim, Vector3(mid.x, top + 0.06, mid.z), Vector3(length + 0.14, 0.18, 1.1), basis)
		if i % 5 == 0:
			var out := Vector3(here[1].x, 0, here[1].y)
			TownWalls._box(trim, mid + out * 0.5 - Vector3(0, 0.1, 0), Vector3(0.5, top - bottom - 0.2, 0.25), basis)
	var wall := MeshInstance3D.new()
	wall.mesh = st.commit()
	wall.material_override = Motifs.material("brick", Color("d9b48f"), Color("f4e6dc"))
	add_child(wall)
	var caps := MeshInstance3D.new()
	caps.mesh = trim.commit()
	caps.material_override = Palette.toon(Color("c9a27a"))
	add_child(caps)
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	var shape := CollisionShape3D.new()
	shape.shape = wall.mesh.create_trimesh_shape()
	body.add_child(shape)
	add_child(body)


func _skin(mi: MeshInstance3D, motif: String, base: Color, accent: String) -> MeshInstance3D:
	mi.material_override = Motifs.material(motif, base, Color(accent))
	return mi


func _build_ramps() -> void:
	# The main route climbs by TownCitadel's grand stairs.
	add_child(TownCitadel.new())


func _build_stall(pos: Vector3, awning: Color) -> void:
	var to_plaza := (Town.PLAZA - pos).normalized()
	to_plaza.y = 0
	var stall := Node3D.new()
	stall.position = pos
	stall.rotation.y = atan2(-to_plaza.x, -to_plaza.z)  # local -Z faces the customers
	add_child(stall)
	var wood := Color("c98b5a")
	var dark := Color("8a5a3c")
	for k in 6:
		var plank := Palette.box(Vector3(0.32, 0.86, 0.06), wood.darkened(0.06 * (k % 2)), Vector3(-0.83 + k * 0.332, 0.43, -0.4))
		plank.rotation.z = (k % 3 - 1) * 0.015
		stall.add_child(plank)
	stall.add_child(Palette.box(Vector3(1.96, 0.8, 0.7), wood.darkened(0.25), Vector3(0, 0.4, 0.02)))
	stall.add_child(Palette.box(Vector3(2.2, 0.07, 0.95), Color("e0b07a"), Vector3(0, 0.9, -0.05)))
	stall.add_child(Palette.box(Vector3(2.0, 0.07, 0.3), dark, Vector3(0, 0.12, -0.45)))
	for x in [-1.0, 1.0]:
		stall.add_child(Palette.box(Vector3(0.1, 2.5, 0.1), dark, Vector3(x, 1.25, -0.42)))
		stall.add_child(Palette.box(Vector3(0.1, 2.85, 0.1), dark, Vector3(x, 1.42, 0.42)))
	stall.add_child(Palette.box(Vector3(1.9, 0.05, 0.3), dark, Vector3(0, 1.55, 0.35)))
	var crates := [Color("ffd56b"), Color("9fe7a0"), Color("ff9cc6")]
	for k in 3:
		stall.add_child(Palette.box(Vector3(0.5, 0.32, 0.38), wood.darkened(0.12), Vector3(-0.6 + k * 0.6, 1.1, 0.15)))
		for b in 3:
			stall.add_child(_sphere(0.08, crates[k], Vector3(-0.72 + k * 0.6 + b * 0.12, 1.29, 0.12 + (b % 2) * 0.08)))
	for k in 4:
		stall.add_child(Palette.cyl(0.06, 0.07, 0.2, [Color("7b5cff"), Color("ff4f97"), Color("c9b6ff"), Color("ffd1e6")][k], Vector3(-0.6 + k * 0.4, 1.68, 0.35), true))
	var cloth := awning
	for i in 6:
		var stripe := Palette.box(Vector3(0.36, 0.04, 1.25), cloth if i % 2 == 0 else Color("fffaf0"), Vector3(-0.9 + i * 0.36, 2.66, 0.0))
		stripe.rotation.x = -0.32
		stall.add_child(stripe)
		var flap := Palette.cyl(0.18, 0.18, 0.36, cloth if i % 2 == 0 else Color("fffaf0"), Vector3(-0.9 + i * 0.36, 2.44, -0.6))
		flap.rotation.z = PI / 2.0
		flap.scale = Vector3(1.0, 1.0, 0.25)
		stall.add_child(flap)
	var lamp := _sphere(0.11, Color("ffe08a"), Vector3(0.75, 2.1, -0.55), true)
	stall.add_child(lamp)
	stall.add_child(Palette.cyl(0.01, 0.01, 0.3, dark, Vector3(0.75, 2.3, -0.55)))
	var sign := Palette.box(Vector3(0.8, 0.26, 0.04), Color("fff2d6"), Vector3(0, 0.62, -0.45))
	stall.add_child(sign)
	stall.add_child(Palette.box(Vector3(0.6, 0.05, 0.02), cloth, Vector3(0, 0.62, -0.475)))
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 0.9, 0.8)
	shape.shape = box
	shape.position.y = 0.45
	body.add_child(shape)
	stall.add_child(body)


func _build_cafe_table(pos: Vector3) -> void:
	var p := pos
	p.y = Town.TIER_Y[1]
	add_child(Palette.cyl(0.58, 0.58, 0.06, Color("e0b07a"), p + Vector3(0, 0.76, 0)))
	add_child(Palette.cyl(0.6, 0.6, 0.03, Color("c98b5a"), p + Vector3(0, 0.72, 0)))
	add_child(Palette.cyl(0.06, 0.08, 0.7, Color("5a4a5c"), p + Vector3(0, 0.37, 0)))
	add_child(Palette.cyl(0.3, 0.32, 0.04, Color("5a4a5c"), p + Vector3(0, 0.02, 0)))
	add_child(Palette.cyl(0.03, 0.03, 2.0, Color("8a5a3c"), p + Vector3(0, 1.75, 0)))
	var tone: Color = [Color("ff9cc6"), Color("8dd8ff"), Color("ffd56b"), Color("b9e88a")][int(absf(p.x * 7.0 + p.z * 3.0)) % 4]
	var mesh := ArrayMesh.new()
	var panels := 8
	for half in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(half, panels, 2):
			var a0 := TAU * i / panels
			var a1 := TAU * (i + 1) / panels
			var e0 := Vector3(cos(a0) * 1.35, 2.3, sin(a0) * 1.35)
			var e1 := Vector3(cos(a1) * 1.35, 2.3, sin(a1) * 1.35)
			var mid := Vector3(cos((a0 + a1) * 0.5) * 1.22, 2.24, sin((a0 + a1) * 0.5) * 1.22)
			for v in [Vector3(0, 2.75, 0), e1, e0, e0, e1, mid]:
				st.add_vertex(v)
		st.generate_normals()
		st.commit(mesh)
		var mat := Palette.toon(tone if half == 0 else Color("fffaf0")).duplicate()
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.surface_set_material(half, mat)
	var shade := MeshInstance3D.new()
	shade.mesh = mesh
	shade.position = p
	add_child(shade)
	add_child(_sphere(0.06, Color("8a5a3c"), p + Vector3(0, 2.8, 0)))
	add_child(Palette.cyl(0.07, 0.09, 0.14, Color("fffaf0"), p + Vector3(0.18, 0.86, 0.1)))
	add_child(Palette.cyl(0.05, 0.05, 0.12, tone.darkened(0.2), p + Vector3(-0.15, 0.85, -0.12)))
	for side in [-1.0, 1.0]:
		var seat := p + Vector3(side * 0.95, 0, 0)
		add_child(Palette.box(Vector3(0.45, 0.06, 0.45), Color("c98b5a"), seat + Vector3(0, 0.44, 0)))
		add_child(Palette.box(Vector3(0.06, 0.5, 0.45), Color("c98b5a"), seat + Vector3(side * 0.22, 0.7, 0)))
		for leg in [Vector3(-0.18, 0, -0.18), Vector3(0.18, 0, -0.18), Vector3(-0.18, 0, 0.18), Vector3(0.18, 0, 0.18)]:
			add_child(Palette.box(Vector3(0.05, 0.44, 0.05), Color("8a5a3c"), seat + leg + Vector3(0, 0.22, 0)))


func _build_flower_bed(pos: Vector3) -> void:
	var p := pos
	p.y = Town.TIER_Y[0]
	add_child(Palette.box(Vector3(3.0, 0.3, 1.2), Color("8a5a3c"), p + Vector3(0, 0.15, 0)))
	add_child(Palette.box(Vector3(2.8, 0.05, 1.0), Color("6b4f3f"), p + Vector3(0, 0.31, 0)))
	var colors := [Color("ff9cc6"), Color("fff4c2"), Color("c9b6ff"), Color("ff8a65")]
	for i in 10:
		var fpos := p + Vector3(-1.2 + (i % 5) * 0.6, 0.45, -0.25 + int(i / 5.0) * 0.5)
		add_child(Palette.cyl(0.015, 0.015, 0.3, Color("7fcf6a"), fpos - Vector3(0, 0.1, 0)))
		add_child(_sphere(0.1, colors[i % colors.size()], fpos + Vector3(0, 0.06, 0)))


func _build_pond_and_bridge() -> void:
	# Two little pools with a boardwalk between them, linking the plaza to the garden terrace.
	for p in [Vector3(36, 0, -116), Vector3(36, 0, -108)]:
		add_child(Palette.cyl(2.6, 2.8, 0.25, Color("b8a9d6"), p + Vector3(0, 0.12, 0)))
		add_child(Palette.cyl(2.4, 2.4, 0.05, Color("8fd3ff"), p + Vector3(0, 0.28, 0), true))
		for i in 6:
			var a := TAU * i / 6.0
			add_child(_sphere(0.3, Color("cfcade"), p + Vector3(cos(a) * 2.7, 0.16, sin(a) * 2.7)))
	for i in 11:
		var x := 41.0 - i * 1.0
		add_child(Palette.box(Vector3(0.9, 0.12, 2.2), Color("c98b5a") if i % 2 == 0 else Color("b97b4c"), Vector3(x, 0.06, -112.0)))
	for side in [-1.0, 1.0]:
		add_child(Palette.box(Vector3(11.0, 0.08, 0.08), Color("8a5a3c"), Vector3(36.0, 1.0, -112.0 + side * 1.05)))
		for i in 6:
			add_child(Palette.cyl(0.05, 0.06, 1.0, Color("8a5a3c"), Vector3(41.0 - i * 2.0, 0.5, -112.0 + side * 1.05)))


## Low fences along the tier rims, with gaps where the stairs come up.
func _build_railings() -> void:
	for tier in [1, 2]:
		var y: float = Island.TOWN_TIERS[tier][2]
		var points := rim(tier, 2.0, 0.9)
		for i in points.size():
			var here: Array = points[i]
			var next: Array = points[(i + 1) % points.size()]
			if here[2] or next[2]:
				continue
			var a: Vector2 = here[0] - here[1] * 0.6
			var b: Vector2 = next[0] - next[1] * 0.6
			_railing(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y))


func _railing(from: Vector3, to: Vector3, height := 1.05) -> void:
	var span := from.distance_to(to)
	if span < 0.5:
		return
	var rail := Node3D.new()
	rail.position = (from + to) * 0.5
	rail.rotation.y = atan2((to - from).x, (to - from).z)
	add_child(rail)
	var posts := maxi(2, int(span / 2.2) + 1)
	for i in posts:
		var z := -span / 2.0 + span * float(i) / float(posts - 1)
		rail.add_child(Palette.cyl(0.06, 0.08, height, Color("8b86a8"), Vector3(0, height / 2.0, z)))
	for h in [0.45, 0.95]:
		rail.add_child(Palette.box(Vector3(0.08, 0.08, span), Color("b8a9d6"), Vector3(0, h, 0)))


func _build_street_furniture() -> void:
	# Lamps: lane, plaza corners, main street, uptown.
	var lamps := [
		Vector3(-3.6, 0, -42), Vector3(3.6, 0, -42), Vector3(-3.6, 0, -56), Vector3(3.6, 0, -56),
		Vector3(-3.6, 0, -68), Vector3(3.6, 0, -68),
		Vector3(-6, 3, -118), Vector3(6, 3, -118), Vector3(-22, 3, -125), Vector3(22, 3, -126),
		Vector3(-25, 3, -143), Vector3(26, 3, -138), Vector3(-8, 3, -134), Vector3(19, 3, -128),
		Vector3(-7, 6, -147), Vector3(7, 6, -142), Vector3(-19, 6, -151), Vector3(19, 6, -152),
		Vector3(-30, 0, -108), Vector3(30, 0, -106), Vector3(-44, 0, -134), Vector3(44, 0, -130),
	]
	for p in lamps:
		_lamp(p)
	# Benches along Main Street, looking out over the plaza.
	for p in [Vector3(-7, 3, -110.5), Vector3(7, 3, -110.5)]:
		_bench(p, Vector3(0, 0, 1))
	# Planters at the plaza entrance and the stair heads.
	for p in [Vector3(-5, 0, -75), Vector3(5, 0, -75), Vector3(-5.5, 3, -114), Vector3(5.5, 3, -114)]:
		_planter(p)
	# Banners on the main street buildings.
	for id in ["cafe", "tailor", "hats"]:
		_banners(id)


## A wrought-iron street lamp: stepped base, collared post, a scrolled arm and a hanging lantern.
func _lamp(p: Vector3, toward := Vector3.ZERO) -> void:
	if toward == Vector3.ZERO:
		toward = Vector3(-signf(p.x) if p.x != 0.0 else 1.0, 0, 0)
	toward.y = 0.0
	var lamp := Node3D.new()
	lamp.position = p
	lamp.rotation.y = atan2(toward.x, toward.z)
	add_child(lamp)
	var iron := Color("3a3058")
	var brass := Color("c9a24e")
	lamp.add_child(Palette.cyl(0.17, 0.24, 0.22, iron, Vector3(0, 0.11, 0)))
	lamp.add_child(Palette.cyl(0.1, 0.15, 0.2, iron, Vector3(0, 0.32, 0)))
	lamp.add_child(Palette.cyl(0.045, 0.065, 3.1, iron, Vector3(0, 1.95, 0)))
	for y in [0.95, 2.6, 3.45]:
		lamp.add_child(Palette.cyl(0.085, 0.085, 0.07, brass, Vector3(0, y, 0)))
	lamp.add_child(_sphere(0.07, brass, Vector3(0, 3.58, 0)))
	lamp.add_child(Palette.box(Vector3(0.05, 0.05, 0.72), iron, Vector3(0, 3.3, 0.36)))
	var brace := Palette.box(Vector3(0.035, 0.035, 0.62), iron, Vector3(0, 3.02, 0.24))
	brace.rotation.x = 0.75
	lamp.add_child(brace)
	for i in 5:
		var a := PI * i / 4.0
		lamp.add_child(Palette.box(Vector3(0.03, 0.03, 0.06), iron, Vector3(0, 3.18 + sin(a) * 0.08, 0.48 + cos(a) * 0.08)))
	var hang := Vector3(0, 3.27, 0.66)
	lamp.add_child(Palette.cyl(0.012, 0.012, 0.1, iron, hang + Vector3(0, -0.03, 0)))
	var cap := MeshInstance3D.new()
	var roof := CylinderMesh.new()
	roof.top_radius = 0.03
	roof.bottom_radius = 0.24
	roof.height = 0.16
	roof.radial_segments = 4
	roof.rings = 1
	roof.material = Palette.toon(iron)
	cap.mesh = roof
	cap.position = hang + Vector3(0, -0.15, 0)
	cap.rotation.y = PI / 4.0
	lamp.add_child(cap)
	lamp.add_child(_sphere(0.04, brass, hang + Vector3(0, -0.05, 0)))
	var glass := hang + Vector3(0, -0.42, 0)
	lamp.add_child(Palette.box(Vector3(0.24, 0.34, 0.24), Color("fff0b3"), glass, true))
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		lamp.add_child(Palette.box(Vector3(0.03, 0.38, 0.03), iron, glass + Vector3(c.x * 0.13, 0, c.y * 0.13)))
	lamp.add_child(Palette.box(Vector3(0.3, 0.04, 0.3), iron, glass + Vector3(0, -0.19, 0)))
	lamp.add_child(Palette.cyl(0.02, 0.06, 0.08, iron, glass + Vector3(0, -0.25, 0)))
	var light := OmniLight3D.new()
	light.position = glass
	light.light_color = Color("ffd59a")
	light.omni_range = 7.0
	light.light_energy = 0.9
	light.set_meta("energy", 0.9)
	light.set_meta("flicker", false)
	light.set_meta("street", true)
	light.add_to_group("decor_light")
	lamp.add_child(light)


func _bench(p: Vector3, facing: Vector3) -> void:
	_prop("bench", p, atan2(facing.x, facing.z))


## A Decor model as fixed town scenery: solid, lit if it has a light, but not pick-up-able.
func _prop(type: String, p: Vector3, yaw: float, solid := true) -> Node3D:
	var node := DecorView.build_item(type)
	node.position = p
	node.rotation.y = yaw
	add_child(node)
	var item: Dictionary = Decor.ITEMS[type]
	if solid and item.mount == "floor":
		var body := StaticBody3D.new()
		body.set_meta("piece_key", "town")
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = item.size
		shape.shape = box
		shape.position.y = item.size.y / 2.0
		body.add_child(shape)
		node.add_child(body)
	return node


## Bunting and fairy lights strung between posts, sagging in the middle.
func _string(a: Vector3, b: Vector3, sag: float, lights: bool) -> void:
	var n := int(a.distance_to(b) / (0.9 if lights else 0.55))
	var colors := [Color("ff9cc6"), Color("fff4c2"), Color("8dd8ff"), Color("c9b6ff"), Color("9fd88a")]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := (b - a).normalized()
	var points: Array[Vector3] = []
	for i in n + 1:
		var t := float(i) / n
		points.append(a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0))
	for i in n:
		var p0 := points[i]
		var p1 := points[i + 1]
		var cord := Palette.cyl(0.012, 0.012, p0.distance_to(p1), Color("5a3d5c"), (p0 + p1) / 2.0)
		cord.look_at_from_position((p0 + p1) / 2.0, p1, Vector3.UP if absf((p1 - p0).normalized().y) < 0.99 else Vector3.RIGHT)
		cord.rotate_object_local(Vector3.RIGHT, PI / 2)
		add_child(cord)
		if lights:
			add_child(_sphere(0.07, colors[i % colors.size()].lightened(0.3), p0 - Vector3(0, 0.08, 0), true))
		else:
			st.set_color(colors[i % colors.size()])
			var mid := (p0 + p1) / 2.0 - Vector3(0, 0.38, 0)
			for v in [p0 + along * 0.03, mid, p1 - along * 0.03, p0 + along * 0.03, p1 - along * 0.03, mid]:
				st.set_normal(along.cross(Vector3.UP).normalized())
				st.add_vertex(v)
	if not lights:
		var flags := MeshInstance3D.new()
		flags.mesh = st.commit()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		flags.material_override = mat
		add_child(flags)


func _merge_static() -> void:
	var to_local := global_transform.affine_inverse()
	var groups := {}  # Vector3i cell + material + shadow -> [material, shadow, [[mesh, surface, xform]]]
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree() or _moving(mi):
			continue
		var xform := to_local * mi.global_transform
		var cell := Vector3i((xform.origin / MERGE_CELL).floor())
		var shadow := mi.cast_shadow
		var keep := false
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s)
			if mat is ShaderMaterial and mat.get_shader_parameter("mode") == 1:
				keep = true
		if keep:
			continue
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s)
			var key := [cell, mat, shadow]
			if not groups.has(key):
				groups[key] = [mat, shadow, []]
			groups[key][2].append([mi.mesh, s, xform])
		mi.mesh = null
		if mi.get_child_count() == 0 and mi.get_script() == null:
			mi.queue_free()
	var meshes := {}  # [cell, shadow] -> ArrayMesh
	var plain := {}   # [cell, shadow] -> [[arrays, color]]: flat paints share one vertex-coloured surface
	for key in groups:
		var g: Array = groups[key]
		var st := SurfaceTool.new()
		for part in g[2]:
			st.append_from(part[0], part[1], part[2])
		var slot := [key[0], g[1]]
		if Palette.is_plain(g[0]):
			if not plain.has(slot):
				plain[slot] = []
			plain[slot].append([st.commit_to_arrays(), g[0].albedo_color])
			continue
		if not meshes.has(slot):
			meshes[slot] = ArrayMesh.new()
		st.commit(meshes[slot])
		meshes[slot].surface_set_material(meshes[slot].get_surface_count() - 1, g[0])
	for slot in plain:
		if not meshes.has(slot):
			meshes[slot] = ArrayMesh.new()
		Palette.add_plain_surface(meshes[slot], plain[slot])
	for slot in meshes:
		var merged := MeshInstance3D.new()
		merged.mesh = Palette.with_lods(meshes[slot])
		merged.cast_shadow = slot[1]
		add_child(merged)


## Anything that walks or swings keeps its own meshes.
func _moving(node: Node) -> bool:
	var n := node.get_parent()
	while n != null and n != self:
		if n is CharacterBody3D or n.name.begins_with("Hinge") or n.has_meta("y"):
			return true
		n = n.get_parent()
	return false


func _build_crowd() -> void:
	var tiers: Array = [[], [], []]
	var f := Town.PLAZA
	var blocked: Array[Vector3] = [f + Vector3(-10.5, 0, 10.5), f + Vector3(10.5, 0, -10.5)]
	blocked.append_array(Town.STALLS)
	for ring in [[4.2, 8], [10.5, 12]]:
		for i in ring[1]:
			var a: float = TAU * i / ring[1] + ring[0]
			var p: Vector3 = f + Vector3(cos(a), 0, sin(a)) * ring[0]
			if blocked.all(func(q: Vector3) -> bool: return q.distance_to(p) > 2.6):
				tiers[0].append([p, Vector3(-cos(a + 1.2), 0, -sin(a + 1.2)), "talk" if i % 3 == 0 else "idle"])
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4
		var p := f + Vector3(cos(a), 0, sin(a)) * 6.6
		var facing := (f - p).normalized()
		_bench(p, facing)
		tiers[0].append([p + facing * 0.12, facing, "sit"])
	for p: Vector3 in Town.STALLS:
		var to_plaza := (Town.PLAZA - p)
		to_plaza.y = 0
		var front := p + to_plaza.normalized() * 1.3
		tiers[0].append([front, -to_plaza.normalized(), "idle"])
	for z in [-68.0, -54.0]:
		tiers[0].append([Vector3(1.2, 0, z), Vector3(0, 0, -1), "idle"])
	for p: Vector3 in [Vector3(-40, 0, -122), Vector3(34, 0, -104), Vector3(-34, 0, -88), Vector3(32, 0, -94)]:
		tiers[0].append([p, Vector3(0, 0, 1), "idle"])
	for x in range(-16, 17, 8):
		for z in [-121.5, -125.5]:
			tiers[1].append([Vector3(x + 1.5 * (int(z) % 2), 3, z), Vector3(1 if x < 0 else -1, 0, 0.3), "talk" if (x + int(z)) % 3 == 0 else "idle"])
	for p: Vector3 in [Vector3(-26, 3, -130), Vector3(26, 3, -132), Vector3(-30, 3, -150), Vector3(30, 3, -142)]:
		tiers[1].append([p, Vector3(0, 0, 1), "idle"])
	for p: Vector3 in [Vector3(-4, 6, -148), Vector3(4, 6, -148.5), Vector3(-10, 6, -150), Vector3(-18, 6, -155), Vector3(18, 6, -156), Vector3(9, 6, -156)]:
		tiers[2].append([p, Vector3(0, 0, 1), "idle"])
	tiers[1].append([Vector3(-7, 3, -110.38), Vector3(0, 0, 1), "sit"])
	tiers[1].append([Vector3(7, 3, -110.38), Vector3(0, 0, 1), "sit"])
	for id in Town.BUILDINGS:
		var b: Dictionary = Town.BUILDINGS[id]
		if b.name == "" and b.size != Vector2i(2, 2):
			continue
		var d: Array = Town.door(id)
		tiers[Town.building_tier(id)].append([d[0] + d[1] * 1.6, -d[1], "idle"])
	var seed_value := 1
	for tier in 3:
		for i in CROWD[tier]:
			var folk := TOWNSFOLK.new()
			folk.spots = tiers[tier]
			folk.seed_value = seed_value * 7919
			folk.night_owl = seed_value % 4 == 0
			seed_value += 1
			var start: Array = tiers[tier][(i * 5) % tiers[tier].size()]
			folk.position = start[0] + Vector3(0.6, 0, 0.4)
			add_child(folk)


func _build_plaza_strings() -> void:
	var f := Town.PLAZA
	var c: Array[Vector3] = []
	for p in _poles:
		c.append(p + Vector3(0, 2.9, 0))
	for i in 4:
		_string(c[i], c[(i + 1) % 4], 0.9, i % 2 == 1)
	# Lights over Main Street, from eave to eave.
	_string(Vector3(-12, 8.6, -121), Vector3(-8, 8.6, -128), 0.6, true)
	_string(Vector3(12, 7.4, -121), Vector3(8, 8.6, -128), 0.6, false)
	_string(Vector3(-12, 8.6, -119), Vector3(12, 7.4, -119), 1.0, true)


func _build_market_clutter() -> void:
	var kinds := ["barrel", "crate", "sack", "crate", "barrel", "sack", "crate"]
	for i in Town.STALLS.size():
		var p: Vector3 = Town.STALLS[i]
		var to_plaza := (Town.PLAZA - p)
		to_plaza.y = 0
		var yaw := atan2(-to_plaza.x, -to_plaza.z)
		var basis := Basis(Vector3.UP, yaw)
		_prop(kinds[i], p + basis * Vector3(1.45, 0, 0.3), yaw + 0.3)
		_prop(kinds[i + 1], p + basis * Vector3(-1.45, 0, 0.5), yaw - 0.4)
		_prop("crate", p + basis * Vector3(1.35, 0.66, 0.35), yaw + 0.1, false)
	_prop("market_cart", Town.PLAZA + Vector3(13, 0, -1), PI * 0.55)
	_prop("market_cart", Town.PLAZA + Vector3(-12, 0, -6), PI * 1.3)
	for p in [Vector3(-3.2, 0, -74.2), Vector3(3.2, 0, -74.2)]:
		_prop("barrel", p, 0.5)
		_prop("plant", p + Vector3(0, 0.77, 0), 0.0, false)


func _dress_building(id: String) -> void:
	var b: Dictionary = Town.BUILDINGS[id]
	var d: Array = Town.door(id)
	var door: Vector3 = d[0]
	var out: Vector3 = d[1]
	var side := Vector3(out.z, 0, -out.x)
	var yaw := atan2(out.x, out.z)
	var centre := Town.center(id)
	var along := (door - centre).dot(side)
	var half_w: float = (b.size.x if out.z != 0 else b.size.y) * Town.TILE / 2.0
	_prop("wall_lamp", door + side * 1.35 + out * 0.105 + Vector3(0, 2.05, 0), yaw)
	_prop("vase" if b.name == "" else "plant", door + out * 0.45 - side * 1.3, yaw)
	_prop("plant", door + out * 0.45 + side * 1.3, yaw)
	if b.name != "":
		_prop("barrel" if id == "cafe" else "crate", door + out * 0.6 - side * (half_w - 0.9 - along), yaw + 0.4)
		if id == "guild":
			_prop("moon_ornament", door + out * 0.105 + Vector3(0, 6.6, 0), yaw)
		return
	if b.size == Vector2i.ONE:
		return
	# Houses: a picket-fenced front yard with a gate at the door, a mailbox and a garden lamp.
	var depth := 3.6
	var base := door - side * along
	for k in [-3.0, -1.0, 1.0, 3.0]:
		if absf(k - along) < 1.2:
			continue
		_prop("fence", base + out * depth + side * k, yaw)
	for e in [-half_w, half_w]:
		for k in [0.95, 2.6]:
			_prop("fence", base + side * e + out * k, yaw + PI / 2)
	_prop("mailbox", door + out * (depth + 0.4) + side * 1.25, yaw)
	_prop("garden_lamp", base + out * (depth - 0.4) + side * (-half_w + 0.4 if along > 0 else half_w - 0.4), yaw)
	_prop("bench", base + out * 1.6 + side * (-half_w + 1.4 if along > 0 else half_w - 1.4), yaw + PI / 2 * (1 if along > 0 else -1))


func _planter(p: Vector3) -> void:
	add_child(Palette.cyl(0.55, 0.45, 0.6, Color("b5654f"), p + Vector3(0, 0.3, 0)))
	add_child(Palette.cyl(0.48, 0.48, 0.05, Color("6b4f3f"), p + Vector3(0, 0.6, 0)))
	var colors := [Color("ff9cc6"), Color("fff4c2"), Color("c9b6ff")]
	for i in 5:
		var a := TAU * i / 5.0
		var fpos := p + Vector3(cos(a) * 0.3, 0.75, sin(a) * 0.3)
		add_child(Palette.cyl(0.015, 0.015, 0.3, Color("7fcf6a"), fpos - Vector3(0, 0.15, 0)))
		add_child(_sphere(0.1, colors[i % colors.size()], fpos))


func _banners(id: String) -> void:
	var d: Array = Town.door(id)
	var out: Vector3 = d[1]
	var side := Vector3(out.z, 0, -out.x)
	var colors := [Color("ff9cc6"), Color("8dd8ff")]
	for i in 2:
		var p: Vector3 = d[0] + side * (2.6 if i == 0 else -2.6) + out * 0.12 + Vector3(0, 1.9, 0)
		var banner := Palette.box(Vector3(0.5, 1.5, 0.06), colors[i], p)
		add_child(banner)


func _build_request_board() -> void:
	var d: Array = Town.door("guild")
	var pos: Vector3 = d[0] + d[1] * 2.6
	pos.y = Town.building_y("guild")
	var board := Node3D.new()
	board.position = pos
	board.rotation.y = atan2(d[1].x, d[1].z)  # panel faces away from the guild door
	add_child(board)
	for x in [-0.9, 0.9]:
		board.add_child(Palette.cyl(0.07, 0.09, 1.9, Color("8a5a3c"), Vector3(x, 0.95, 0)))
	board.add_child(Palette.box(Vector3(2.3, 1.25, 0.12), Color("c98b5a"), Vector3(0, 1.65, 0)))
	board.add_child(Palette.box(Vector3(2.1, 1.05, 0.02), Color("fff4e0"), Vector3(0, 1.65, 0.08)))
	var notes := [Color("ffd1e6"), Color("c9b6ff"), Color("8dd8ff")]
	for i in 3:
		var note := Palette.box(Vector3(0.34, 0.42, 0.01), notes[i], Vector3(-0.62 + i * 0.56, 1.78, 0.1))
		note.rotation.z = (i - 1) * 0.07
		board.add_child(note)
	var roof := Palette.box(Vector3(2.6, 0.1, 0.55), Color("b5654f"), Vector3(0, 2.38, 0))
	roof.rotation.x = -0.22
	board.add_child(roof)
	var label := Label3D.new()
	label.text = "Requests"
	label.position = Vector3(0, 2.15, 0.12)
	label.pixel_size = 0.003
	label.font_size = 40
	label.outline_size = 8
	label.modulate = Color("5a3d5c")
	label.outline_modulate = Color.WHITE
	board.add_child(label)
	var body := StaticBody3D.new()
	body.set_meta("board", true)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 2.3, 0.45)
	shape.shape = box
	shape.position.y = 1.2
	body.add_child(shape)
	board.add_child(body)


func _build_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = TREE_SEED
	var trees: Array[Transform3D] = []
	var planted := 0
	while planted < 32:
		var a := rng.randf() * TAU
		var r := rng.randf_range(34.0, 72.0)
		var p := Town.PLAZA + Vector3(cos(a) * r, 0, sin(a) * r)
		if absf(p.x) < 5.0 and p.z > Town.PLAZA.z - 8.0:
			continue  # keep the main lane clear
		if Island.tier_distance(0, p.x, p.z) < 4.0 or Vector2(p.x, p.z).distance_to(Island.PEAK_SITES.camp[0]) < 15.0:
			continue
		p.y = Island.height(p.x, p.z)
		if p.y < Island.SEA_LEVEL + 0.5:
			continue
		var s := rng.randf_range(0.64, 0.92)
		planted += 1
		if rng.randf() < 0.4:
			_sakura(p, 50 + planted, s * 1.5)
			continue
		trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3.ONE * s), p))
	FOREST.plant(self, trees)


func _sphere(r: float, color: Color, pos: Vector3, glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 16 if r > 0.2 else 10
	sm.rings = 8 if r > 0.2 else 5
	sm.material = Palette.toon(color, 1.0, glow)
	mi.mesh = sm
	mi.position = pos
	return mi
