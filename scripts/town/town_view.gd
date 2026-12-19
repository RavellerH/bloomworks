class_name TownView
extends Node3D
## Draws the town from Town's layout data: buildings made of the same house pieces the player
## builds with, plus the plaza, fountain, market stalls, café terrace, flower beds, lamps and trees.
## Spawns one NPC per entry in Town.NPCS.

const NPC := preload("res://scripts/town/npc.gd")
const COBBLE := Color("ddd5e8")
const AWNINGS := [Color("ff9cc6"), Color("8dd8ff"), Color("ffd56b"), Color("9fd88a")]
const TREE_SEED := 11


func _ready() -> void:
	for id in Town.BUILDINGS:
		_build_building(id)
	_build_plaza()
	for i in Town.STALLS.size():
		_build_stall(Town.STALLS[i], AWNINGS[i % AWNINGS.size()])
	for t in Town.CAFE_TABLES:
		_build_cafe_table(t)
	for bed in Town.FLOWER_BEDS:
		_build_flower_bed(bed)
	_build_trees()
	for id in Town.NPCS:
		var npc := NPC.new()
		npc.id = id
		npc.position = Town.place(Town.scheduled(id)[0])[0]
		add_child(npc)


func _piece(type: String, material: String, key: String, dir := 0) -> Node3D:
	# "town" as the collider key: the build ray sees it, but nothing can dismantle it.
	var node := StructureView.build_piece(type, material, "town")
	node.transform = Structures.piece_transform(key, dir)
	add_child(node)
	return node


func _build_building(id: String) -> void:
	var b: Dictionary = Town.BUILDINGS[id]
	var t: Vector2i = b.tile
	var s: Vector2i = b.size
	var door_key: String = {
		"S": "edge|%d|0|%d|0" % [t.x, t.y + s.y],
		"N": "edge|%d|0|%d|0" % [t.x, t.y],
		"E": "edge|%d|0|%d|1" % [t.x + s.x, t.y],
		"W": "edge|%d|0|%d|1" % [t.x, t.y],
	}[b.door]
	for x in s.x:
		for z in s.y:
			_piece("foundation", "stone", "tile|%d|0|%d" % [t.x + x, t.y + z])
	for level in b.storeys:
		if level > 0:
			for x in s.x:
				for z in s.y:
					_piece("floor", b.material, "tile|%d|%d|%d" % [t.x + x, level, t.y + z])
		var edges: Array[String] = []
		for x in s.x:
			edges.append("edge|%d|%d|%d|0" % [t.x + x, level, t.y])
			edges.append("edge|%d|%d|%d|0" % [t.x + x, level, t.y + s.y])
		for z in s.y:
			edges.append("edge|%d|%d|%d|1" % [t.x, level, t.y + z])
			edges.append("edge|%d|%d|%d|1" % [t.x + s.x, level, t.y + z])
		for i in edges.size():
			if edges[i] == door_key:
				var door := _piece("wall_door", b.material, edges[i])
				door.get_node("Hinge").rotation_degrees.y = StructureView.DOOR_OPEN_DEG
			else:
				_piece("wall_window" if i % 3 != 2 else "wall", b.material, edges[i])
	for x in s.x:
		for z in s.y:
			_piece("roof", b.material, "tile|%d|%d|%d" % [t.x + x, b.storeys, t.y + z], 1 if x < s.x / 2.0 else 3)
	if b.name != "":
		_build_sign(id, b.name)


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
	var plaza := Palette.box(Vector3(Town.PLAZA_SIZE, 0.04, Town.PLAZA_SIZE), COBBLE, Town.PLAZA + Vector3(0, 0.02, 0))
	add_child(plaza)
	# Lane from the witch's meadow up to the plaza.
	var lane_end: float = Town.PLAZA.z + Town.PLAZA_SIZE / 2.0
	add_child(Palette.box(Vector3(3.0, 0.04, -lane_end + 2.0), COBBLE, Vector3(0, 0.02, lane_end / 2.0 + 1.0)))

	var f := Town.PLAZA
	add_child(Palette.cyl(Town.FOUNTAIN_RADIUS, Town.FOUNTAIN_RADIUS + 0.1, 0.55, Color("cfcade"), f + Vector3(0, 0.27, 0)))
	add_child(Palette.cyl(Town.FOUNTAIN_RADIUS - 0.25, Town.FOUNTAIN_RADIUS - 0.25, 0.05, Color("9fe3ff"), f + Vector3(0, 0.5, 0), true))
	add_child(Palette.cyl(0.25, 0.35, 1.6, Color("cfcade"), f + Vector3(0, 0.8, 0)))
	add_child(Palette.cyl(0.9, 0.3, 0.35, Color("cfcade"), f + Vector3(0, 1.75, 0)))
	add_child(Palette.cyl(0.75, 0.75, 0.04, Color("9fe3ff"), f + Vector3(0, 1.92, 0), true))
	add_child(_sphere(0.22, Color("c9b6ff"), f + Vector3(0, 2.15, 0), true))
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = Town.FOUNTAIN_RADIUS + 0.1
	cyl.height = 1.0
	shape.shape = cyl
	body.position = f + Vector3(0, 0.5, 0)
	body.add_child(shape)
	add_child(body)

	var half := Town.PLAZA_SIZE / 2.0 - 0.6
	for corner in [Vector3(-half, 0, -half), Vector3(half, 0, -half), Vector3(-half, 0, half), Vector3(half, 0, half)]:
		add_child(Palette.cyl(0.07, 0.1, 3.0, Color("3a3058"), f + corner + Vector3(0, 1.5, 0)))
		add_child(_sphere(0.28, Color("fff0b3"), f + corner + Vector3(0, 3.1, 0), true))


func _build_stall(pos: Vector3, awning: Color) -> void:
	var to_plaza := (Town.PLAZA - pos).normalized()
	var stall := Node3D.new()
	stall.position = pos
	stall.rotation.y = atan2(-to_plaza.x, -to_plaza.z)  # local -Z faces the customers
	add_child(stall)
	stall.add_child(Palette.box(Vector3(2.0, 0.9, 0.8), Color("c98b5a"), Vector3(0, 0.45, 0)))
	for x in [-0.95, 0.95]:
		for z in [-0.4, 0.4]:
			stall.add_child(Palette.cyl(0.05, 0.05, 2.4, Color("8a5a3c"), Vector3(x, 1.2, z)))
	for i in 5:
		var stripe := Palette.box(Vector3(0.42, 0.06, 1.3), awning if i % 2 == 0 else Color("fffaf0"), Vector3(-0.84 + i * 0.42, 2.42, -0.05))
		stripe.rotation.x = -0.18
		stall.add_child(stripe)
	var goods := [Color("7b5cff"), Color("ff4f97"), Color("c9b6ff"), Color("ffd1e6")]
	for i in 6:
		stall.add_child(Palette.cyl(0.07, 0.09, 0.22, goods[i % goods.size()], Vector3(-0.7 + i * 0.28, 1.01, -0.1), true))
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 0.9, 0.8)
	shape.shape = box
	shape.position.y = 0.45
	body.add_child(shape)
	stall.add_child(body)


func _build_cafe_table(pos: Vector3) -> void:
	add_child(Palette.cyl(0.55, 0.55, 0.06, Color("fffaf0"), pos + Vector3(0, 0.75, 0)))
	add_child(Palette.cyl(0.05, 0.05, 2.3, Color("8a5a3c"), pos + Vector3(0, 1.15, 0)))
	add_child(Palette.cyl(0.0, 1.3, 0.5, Color("ff9cc6"), pos + Vector3(0, 2.4, 0)))
	for side in [-1.0, 1.0]:
		var seat := pos + Vector3(side * 0.95, 0, 0)
		add_child(Palette.box(Vector3(0.45, 0.06, 0.45), Color("c98b5a"), seat + Vector3(0, 0.44, 0)))
		add_child(Palette.box(Vector3(0.06, 0.5, 0.45), Color("c98b5a"), seat + Vector3(side * 0.22, 0.7, 0)))
		for leg in [Vector3(-0.18, 0, -0.18), Vector3(0.18, 0, -0.18), Vector3(-0.18, 0, 0.18), Vector3(0.18, 0, 0.18)]:
			add_child(Palette.box(Vector3(0.05, 0.44, 0.05), Color("8a5a3c"), seat + leg + Vector3(0, 0.22, 0)))


func _build_flower_bed(pos: Vector3) -> void:
	add_child(Palette.box(Vector3(3.0, 0.3, 1.2), Color("8a5a3c"), pos + Vector3(0, 0.15, 0)))
	add_child(Palette.box(Vector3(2.8, 0.05, 1.0), Color("6b4f3f"), pos + Vector3(0, 0.31, 0)))
	var colors := [Color("ff9cc6"), Color("fff4c2"), Color("c9b6ff"), Color("ff8a65")]
	for i in 10:
		var p := pos + Vector3(-1.2 + (i % 5) * 0.6, 0.45, -0.25 + int(i / 5.0) * 0.5)
		add_child(Palette.cyl(0.015, 0.015, 0.3, Color("7fcf6a"), p - Vector3(0, 0.1, 0)))
		add_child(_sphere(0.1, colors[i % colors.size()], p + Vector3(0, 0.06, 0)))


func _build_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = TREE_SEED
	var placed := 0
	while placed < 26:
		var a := rng.randf() * TAU
		var r := rng.randf_range(42.0, 60.0)
		var p := Town.PLAZA + Vector3(cos(a) * r, 0, sin(a) * r)
		if absf(p.x) < 4.0 and p.z > Town.PLAZA.z:
			continue  # keep the lane clear
		p.y = Island.height(p.x, p.z)
		if p.y < Island.SEA_LEVEL + 0.5:
			continue
		placed += 1
		var h := rng.randf_range(2.2, 3.4)
		add_child(Palette.cyl(0.18, 0.26, h, Color("8a5a3c"), p + Vector3(0, h / 2.0, 0)))
		var leaf := Color("9fd88a") if rng.randf() < 0.7 else Color("ffc2dc")
		add_child(_sphere(1.4, leaf, p + Vector3(0, h + 0.6, 0)))
		add_child(_sphere(1.0, leaf.lightened(0.1), p + Vector3(0.5, h + 1.4, 0.2)))


func _sphere(r: float, color: Color, pos: Vector3, glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 16
	sm.rings = 8
	sm.material = Palette.toon(color, 1.0, glow)
	mi.mesh = sm
	mi.position = pos
	return mi
