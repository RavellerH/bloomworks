extends Node3D
## Decorative resource models. The factory still owns which grid cells can be gathered or built on.

const BASE_COLORS := [Color("737e61"), Color("828c68"), Color("63715f")]
const GRASS := Color("789e68")
const LEAF := Color("82ae75")
const CREAM := Color("fff1d0")
const SLATE := Color("77718a")

static var _meshes: Dictionary = {}


static func make(source: String, offsets: Array[Vector2], yaw: float) -> Node3D:
	var patch := Node3D.new()
	patch.name = source.to_pascal_case() + "Patch"
	patch.rotation.y = yaw
	var mass_color: Color = {
		"sugar_crystal": Color("746079"), "quartz": SLATE, "stone": SLATE,
		"clay": Color("a66253"), "spring_water": Color("617b73"),
	}.get(source, BASE_COLORS[1])
	var mineral := source in ["sugar_crystal", "quartz"]
	if source == "spring_water":
		_round(patch, "pool bank", Vector3(0, 0.035, 0), Vector3(0.82, 0.10, 0.66), mass_color)
		_round(patch, "pool shallows", Vector3(0, 0.117, 0), Vector3(0.73, 0.022, 0.57), Color("75c9c8"))
		_round(patch, "pool center", Vector3(0.025, 0.14, 0), Vector3(0.56, 0.018, 0.40), Color("579bb7"))
	else:
		_round(patch, "uneven ground", Vector3(0, -0.015, 0), Vector3(0.74, 0.20 if mineral else 0.12, 0.66), mass_color, "outcrop")
		var edge := _round(patch, "broken ledge", Vector3(0.27, -0.023, 0.27), Vector3(0.43, 0.13, 0.35), mass_color.lightened(0.11), "outcrop")
		edge.rotation.y = -0.7
	if mineral:
		var color := Color("ed89b6") if source == "sugar_crystal" else Color("96c7dc")
		var center := Vector3(offsets[0].x * 0.48, 0.125, offsets[0].y * 0.48)
		_crystal(patch, center, 0.18, 0.71 + offsets[1].x * 0.22, color, yaw)
		for i in 4:
			var a := yaw + i * TAU / 4.0
			var offset := Vector3(cos(a), 0, sin(a)) * (0.24 + 0.04 * (i % 2))
			_crystal(patch, center + offset, 0.095 + 0.015 * (i % 2), 0.31 + i * 0.065, color.lightened(0.045 * i), a)
		for i in 3:
			var pebble := _round(patch, "slate fragment", Vector3(offsets[i].x, 0.015, offsets[i].y), Vector3(0.29, 0.15, 0.21), mass_color.lightened(0.08), "outcrop")
			pebble.rotation.y = i * 1.3 + yaw
		return patch
	for i in offsets.size():
		var p := Vector3(offsets[i].x * 1.18, 0.105, offsets[i].y * 1.03)
		# Spread the primary silhouette a little so random seats cannot all coincide.
		var angle := yaw + i * TAU / 3.0
		p += Vector3(cos(angle), 0, sin(angle)) * 0.20
		match source:
			"moonpetal":
				_flower(patch, p, 0.30 + i * 0.09, Color("c8a8ec"))
			"aether_mote":
				_crystal(patch, p + Vector3.UP * 0.13, 0.10, 0.29 + i * 0.08, Color("be8fea"), angle)
				_solid(patch, "mote", p + Vector3(0.12, 0.24 + i * 0.09, 0.08), Vector3.ONE * 0.035, CREAM, true)
			"glowcap":
				var height := 0.21 + 0.075 * i
				_stalk(patch, p, height, CREAM, 0.045)
				_solid(patch, "mushroom cap", p + Vector3.UP * height, Vector3(0.18, 0.095, 0.16), Color("6ebc9c"), true)
				for d in [Vector3(0.055, 0.077, 0.04), Vector3(-0.057, 0.083, -0.026), Vector3(-0.028, 0.063, 0.098)]:
					_solid(patch, "cap spot", p + Vector3.UP * height + d, Vector3(0.026, 0.013, 0.026), CREAM)
			"wood":
				_log(patch, p, angle, 0.48 + 0.11 * i)
			"stone", "clay":
				var rock: Color = SLATE.lightened(i * 0.11) if source == "stone" else Color("b87560").lightened(i * 0.11)
				var lobe := _solid(patch, "faceted rock", p, Vector3(0.28 - i * 0.025, 0.24 - i * 0.055, 0.22), rock)
				lobe.rotation.y = angle
			"spring_water":
				var edge := Vector3(cos(angle) * 0.68, 0.08, sin(angle) * 0.53)
				_stalk(patch, edge, 0.26 + i * 0.06, GRASS, 0.020)
				_stalk(patch, edge + Vector3(0.08, 0, 0.034), 0.23, LEAF, 0.014)
			"honey":
				if i == 0:
					for layer in 5:
						var radius: float = [0.15, 0.22, 0.24, 0.21, 0.14][layer]
						_round(patch, "hive coil", p + Vector3.UP * (0.085 + layer * 0.082), Vector3(radius, 0.066, radius), Color("d9a24d").lightened(layer * 0.045))
					_solid(patch, "hive entrance", p + Vector3(0, 0.205, 0.225), Vector3(0.065, 0.06, 0.03), Color("664b3a"))
				else:
					_flower(patch, p, 0.22 + i * 0.05, Color("e8a552"))
			"moonbloom", "blossom":
				_flower(patch, p, 0.32 + i * 0.1, Factory.ITEMS[source].color)
			"bamboo":
				_stalk(patch, p, 0.9 + i * 0.25, Factory.ITEMS[source].color, 0.05)
				_leaves(patch, p, 0.9 + i * 0.25)
			"bog_peat":
				_solid(patch, "peat clod", p, Vector3(0.3 - i * 0.03, 0.12, 0.24), Factory.ITEMS[source].color)
				_stalk(patch, p + Vector3(0.12, 0, 0.05), 0.4 + i * 0.1, Color("8a8a50"), 0.018)
			"frost_crystal", "ember_coal", "sunstone", "sea_salt", "elder_sap", "star_ore", "tideglass", "copperbloom", "moonsilver":
				var glow: bool = source in ["frost_crystal", "ember_coal", "sunstone", "star_ore"]
				_crystal(patch, p + Vector3.UP * 0.1, 0.11, 0.3 + i * 0.1, Factory.ITEMS[source].color, angle)
				if glow:
					_solid(patch, "spark", p + Vector3(0.1, 0.3 + i * 0.1, 0.05), Vector3.ONE * 0.04, Factory.ITEMS[source].color, true)
			"cloudcotton":
				var height := 0.28 + i * 0.10
				_stalk(patch, p, height, GRASS)
				_leaves(patch, p, height)
				for d in [Vector3(0, 0.07, 0), Vector3(0.10, 0.02, 0.035), Vector3(-0.086, 0.012, -0.015)]:
					_solid(patch, "cotton puff", p + Vector3.UP * height + d, Vector3(0.11, 0.10, 0.095), Color("f3e7f4"))
	for i in 5:
		var a := yaw + i * TAU / 5.0
		var edge := Vector3(cos(a) * 0.67, 0.033, sin(a) * 0.54)
		var accent := _solid(patch, "edge tuft", edge, Vector3(0.12, 0.047, 0.09), BASE_COLORS[i % BASE_COLORS.size()])
		accent.rotation.y = a
	return patch


static func _flower(parent: Node3D, p: Vector3, h: float, color: Color) -> void:
	_stalk(parent, p, h, GRASS)
	_leaves(parent, p, h)
	for i in 5:
		var a := i * TAU / 5.0
		var petal := _solid(parent, "petal", p + Vector3(cos(a) * 0.09, h, sin(a) * 0.09), Vector3(0.093, 0.034, 0.061), color.lightened(0.08 * (i % 2)))
		petal.rotation.y = -a
	_solid(parent, "flower heart", p + Vector3.UP * (h + 0.026), Vector3(0.055, 0.038, 0.055), CREAM, true)


static func _leaves(parent: Node3D, p: Vector3, h: float) -> void:
	for side in [-1.0, 1.0]:
		var leaf := _solid(parent, "leaf", p + Vector3(side * 0.084, h * 0.52, 0.027), Vector3(0.12, 0.043, 0.047), LEAF)
		leaf.rotation.z = side * 0.4


static func _stalk(parent: Node3D, p: Vector3, h: float, color: Color, width := 0.021) -> void:
	_round(parent, "stem", p + Vector3.UP * (h / 2), Vector3(width, h / 2, width), color)


static func _log(parent: Node3D, p: Vector3, angle: float, length: float) -> void:
	var log_piece := Node3D.new()
	log_piece.position = p
	log_piece.rotation.y = angle
	parent.add_child(log_piece)
	var bark := _round(log_piece, "bark", Vector3.ZERO, Vector3(0.11, length / 2, 0.11), Color("805743"))
	bark.rotation.z = PI / 2
	for side in [-1.0, 1.0]:
		var cut := _round(log_piece, "end grain", Vector3(side * (length / 2 + 0.003), 0, 0), Vector3(0.093, 0.015, 0.093), Color("d6a475"))
		cut.rotation.z = PI / 2
		var heart := _round(log_piece, "heartwood", Vector3(side * (length / 2 + 0.020), 0, 0), Vector3(0.041, 0.006, 0.041), Color("ad784f"))
		heart.rotation.z = PI / 2


static func _crystal(parent: Node3D, p: Vector3, r: float, h: float, color: Color, a: float) -> void:
	var shard := _round(parent, "crystal shard", p, Vector3(r, h, r), color, "crystal")
	shard.rotation = Vector3(sin(a) * 0.32, a, -cos(a) * 0.38)


static func collect_meshes(node: Node3D, batches: Dictionary, parent_transform := Transform3D.IDENTITY) -> void:
	var transform := parent_transform * node.transform
	if node is MeshInstance3D:
		if not batches.has(node.mesh):
			batches[node.mesh] = []
		batches[node.mesh].append(transform)
	for child: Node3D in node.get_children():
		collect_meshes(child, batches, transform)


const CHUNK := 96.0
const SHOWN_TO := 300.0


## One batch per model and square of the island, so patches off screen or far away aren't drawn.
static func add_batches(parent: Node3D, batches: Dictionary) -> void:
	for mesh: Mesh in batches:
		var squares := {}
		for t: Transform3D in batches[mesh]:
			squares.get_or_add(Vector2i(floori(t.origin.x / CHUNK), floori(t.origin.z / CHUNK)), []).append(t)
		for square in squares:
			_add_batch(parent, mesh, squares[square])


static func _add_batch(parent: Node3D, mesh: Mesh, transforms: Array) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in transforms.size():
		multimesh.set_instance_transform(i, transforms[i])
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = multimesh
	batch.visibility_range_end = SHOWN_TO
	parent.add_child(batch)


static func _faceted_mesh(shape: String, color: Color) -> ArrayMesh:
	var crystal := shape == "crystal"
	var sides := 6 if crystal else 9
	var rings := [[], [], [], []]
	for i in sides:
		var a := i * TAU / sides
		var radius := 1.0 if crystal else 0.89 + 0.21 * sin(4.0 * a + 0.7)
		var edge := Vector3(cos(a), 0, sin(a)) * radius
		rings[0].append(edge * (0.68 if crystal else 0.93))
		rings[1].append(edge + Vector3.UP * (0.19 if crystal else 0.19 + 0.19 * cos(3.0 * a)))
		rings[2].append(edge * (0.86 if crystal else 0.63) + Vector3.UP * (0.68 if crystal else 0.63 + 0.22 * sin(2.0 * a)))
		rings[3].append(Vector3(0.17, 1.0, -0.07) if crystal else Vector3(-0.15, 0.83, 0.08))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for ring in 3:
		for i in sides:
			var next := (i + 1) % sides
			var tone := color.lightened((0.14 if crystal else 0.035) * (i % 3 - 1) + (0.16 if crystal and ring == 2 else 0.0))
			for point: Vector3 in [rings[ring][i], rings[ring][next], rings[ring + 1][i]]:
				tool.set_color(tone)
				tool.add_vertex(point)
			if ring < 2:
				for point: Vector3 in [rings[ring][next], rings[ring + 1][next], rings[ring + 1][i]]:
					tool.set_color(tone)
					tool.add_vertex(point)
	tool.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	mat.roughness = 0.63 if crystal else 0.95
	tool.set_material(mat)
	return tool.commit()


static func _solid(parent: Node3D, label: String, p: Vector3, dimensions: Vector3, color: Color, glow := false) -> MeshInstance3D:
	return _instance(parent, label, p, dimensions, color, "facets", glow)


static func _round(parent: Node3D, label: String, p: Vector3, dimensions: Vector3, color: Color, shape := "round", glow := false) -> MeshInstance3D:
	return _instance(parent, label, p, dimensions, color, shape, glow)


static func _instance(parent: Node3D, label: String, p: Vector3, dimensions: Vector3, color: Color, shape: String, glow: bool) -> MeshInstance3D:
	var key := "%s_%s_%s" % [shape, color.to_html(), glow]
	if not _meshes.has(key):
		var visual: Mesh
		if shape in ["crystal", "outcrop"]:
			visual = _faceted_mesh(shape, color)
		elif shape == "facets":
			var sphere := SphereMesh.new()
			sphere.radius = 1.0
			sphere.height = 2.0
			sphere.radial_segments = 6
			sphere.rings = 2
			visual = sphere
		else:
			var cylinder := CylinderMesh.new()
			cylinder.height = 2.0
			cylinder.top_radius = 1.0
			cylinder.bottom_radius = 1.0
			cylinder.radial_segments = 10
			cylinder.rings = 0
			visual = cylinder
		if visual is PrimitiveMesh:
			visual.material = Palette.toon(color, 1.0, glow)
		_meshes[key] = visual
	var mesh := MeshInstance3D.new()
	mesh.name = label.to_pascal_case()
	mesh.mesh = _meshes[key]
	mesh.position = p
	mesh.scale = dimensions
	parent.add_child(mesh)
	return mesh
