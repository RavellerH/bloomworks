class_name FactoryView
extends Node3D
## Draws machines (one node each) and belt items (one MultiMesh per item type).

var _machine_nodes: Dictionary = {}  # Vector2i -> Node3D
var _item_mm: Dictionary = {}        # item id -> MultiMeshInstance3D


func _ready() -> void:
	Factory.machine_added.connect(_on_added)
	Factory.machine_removed.connect(_on_removed)
	for id in Factory.ITEMS:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var sphere := SphereMesh.new()
		sphere.radius = 0.22
		sphere.height = 0.44
		sphere.material = Palette.toon(Factory.ITEMS[id].color)
		mm.mesh = sphere
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		add_child(mmi)
		_item_mm[id] = mmi


static func build_machine_mesh(type: String) -> Node3D:
	var root := Node3D.new()
	var col: Color = Factory.MACHINES[type].color
	match type:
		"belt":
			root.add_child(Palette.box(Vector3(1.7, 0.2, 1.9), col, Vector3(0, 0.1, 0)))
			# Arrow stripe shows direction (points to -Z = forward).
			root.add_child(Palette.box(Vector3(0.3, 0.05, 0.9), Color("ff9cc6"), Vector3(0, 0.22, -0.3)))
		"miner":
			root.add_child(Palette.box(Vector3(1.6, 1.4, 1.6), col, Vector3(0, 0.7, 0)))
			root.add_child(Palette.box(Vector3(0.6, 0.6, 0.6), Color("ffffff"), Vector3(0, 1.7, 0)))
			root.add_child(Palette.box(Vector3(0.5, 0.4, 0.5), Color("ff9cc6"), Vector3(0, 0.5, -0.9)))
		"smelter":
			root.add_child(Palette.box(Vector3(1.8, 1.6, 1.8), col, Vector3(0, 0.8, 0)))
			root.add_child(Palette.box(Vector3(0.4, 1.0, 0.4), Color("ffe3f0"), Vector3(0.5, 2.0, 0.5)))
			root.add_child(Palette.box(Vector3(0.5, 0.4, 0.5), Color("ff9cc6"), Vector3(0, 0.5, -1.0)))
		"storage":
			root.add_child(Palette.box(Vector3(1.6, 1.2, 1.6), col, Vector3(0, 0.6, 0)))
			root.add_child(Palette.box(Vector3(1.7, 0.2, 0.3), Color("ff7fb0"), Vector3(0, 1.25, 0)))
			root.add_child(Palette.box(Vector3(0.3, 0.2, 1.7), Color("ff7fb0"), Vector3(0, 1.25, 0)))
	return root


static func dir_to_yaw(dir: int) -> float:
	return -dir * PI / 2.0


func _on_added(cell: Vector2i) -> void:
	var m: Dictionary = Factory.machines[cell]
	var node := build_machine_mesh(m.type)
	node.position = Factory.cell_to_world(cell)
	node.rotation.y = dir_to_yaw(m.dir)
	add_child(node)
	_machine_nodes[cell] = node


func _on_removed(cell: Vector2i) -> void:
	if _machine_nodes.has(cell):
		_machine_nodes[cell].queue_free()
		_machine_nodes.erase(cell)


func _process(_delta: float) -> void:
	# Collect belt item transforms per type, then write each MultiMesh once.
	var per_type: Dictionary = {}
	for cell in Factory.machines:
		var m: Dictionary = Factory.machines[cell]
		if m.type != "belt" or m.item == "":
			continue
		var d := Factory.DIRS[m.dir]
		var fwd := Vector3(d.x, 0, d.y) * Factory.CELL
		var p: Vector3 = Factory.cell_to_world(cell) + fwd * (m.progress - 0.5) + Vector3(0, 0.45, 0)
		if not per_type.has(m.item):
			per_type[m.item] = []
		per_type[m.item].append(Transform3D(Basis(), p))
	for id in _item_mm:
		var mm: MultiMesh = _item_mm[id].multimesh
		var list: Array = per_type.get(id, [])
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
