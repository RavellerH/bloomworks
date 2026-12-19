class_name FactoryView
extends Node3D
## Draws machines (one node each) and belt items (one MultiMesh per item type).

## Solid machines get a collider so the player bumps into them and the build ray can aim at them.
## Ribbons stay walk-through.
const COLLIDER_HEIGHT := {"gatherer": 1.85, "cauldron": 1.1, "chest": 1.25}

var _machine_nodes: Dictionary = {}  # Vector2i -> Node3D
var _item_mm: Dictionary = {}        # item id -> MultiMeshInstance3D


func _ready() -> void:
	Factory.machine_added.connect(_on_added)
	Factory.machine_removed.connect(_on_removed)
	for id in Factory.ITEMS:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var sphere := SphereMesh.new()
		sphere.radius = 0.2
		sphere.height = 0.4
		sphere.material = Palette.toon(Factory.ITEMS[id].color)
		mm.mesh = sphere
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		add_child(mmi)
		_item_mm[id] = mmi


static func build_machine_mesh(type: String) -> Node3D:
	var root := Node3D.new()
	var col: Color = Factory.MACHINES[type].color
	var accent := Color("ff9cc6")
	match type:
		"ribbon":
			# A glowing ribbon floating above the grass; items drift along it.
			root.add_child(Palette.box(Vector3(1.0, 0.06, 1.95), col, Vector3(0, 0.3, 0), true))
			root.add_child(Palette.box(Vector3(0.2, 0.07, 0.7), accent, Vector3(0, 0.32, -0.35), true))
		"gatherer":
			# Mushroom-hut that pulls herbs/crystals out of the ground.
			root.add_child(Palette.cyl(0.5, 0.6, 1.2, Color("fff4e0"), Vector3(0, 0.6, 0)))
			root.add_child(Palette.cyl(0.05, 0.95, 0.7, col, Vector3(0, 1.5, 0)))
			root.add_child(Palette.box(Vector3(0.4, 0.4, 0.4), accent, Vector3(0, 0.5, -0.65)))
		"cauldron":
			root.add_child(Palette.cyl(0.85, 0.6, 1.1, col, Vector3(0, 0.55, 0)))
			root.add_child(Palette.cyl(0.75, 0.75, 0.05, Color("8dffcf"), Vector3(0, 1.08, 0), true))  # brew
			root.add_child(Palette.box(Vector3(0.4, 0.4, 0.4), accent, Vector3(0, 0.5, -0.95)))
		"chest":
			root.add_child(Palette.box(Vector3(1.6, 1.0, 1.2), col, Vector3(0, 0.5, 0)))
			root.add_child(Palette.box(Vector3(1.7, 0.3, 1.3), Color("8a5a3c"), Vector3(0, 1.1, 0)))
			root.add_child(Palette.box(Vector3(0.25, 0.3, 0.1), Color("ffd56b"), Vector3(0, 0.85, -0.62), true))
	return root


static func dir_to_yaw(dir: int) -> float:
	return -dir * PI / 2.0


func _on_added(cell: Vector2i) -> void:
	var m: Dictionary = Factory.machines[cell]
	var node := build_machine_mesh(m.type)
	node.position = Factory.cell_to_world(cell)
	node.rotation.y = dir_to_yaw(m.dir)
	if COLLIDER_HEIGHT.has(m.type):
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(Factory.CELL * 0.85, COLLIDER_HEIGHT[m.type], Factory.CELL * 0.85)
		shape.shape = box
		shape.position.y = COLLIDER_HEIGHT[m.type] * 0.5
		body.add_child(shape)
		node.add_child(body)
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
		if m.type != "ribbon" or m.item == "":
			continue
		var d := Factory.DIRS[m.dir]
		var fwd := Vector3(d.x, 0, d.y) * Factory.CELL
		var p: Vector3 = Factory.cell_to_world(cell) + fwd * (m.progress - 0.5) + Vector3(0, 0.75 + 0.06 * sin(Time.get_ticks_msec() * 0.004 + cell.x + cell.y), 0)
		if not per_type.has(m.item):
			per_type[m.item] = []
		per_type[m.item].append(Transform3D(Basis(), p))
	for id in _item_mm:
		var mm: MultiMesh = _item_mm[id].multimesh
		var list: Array = per_type.get(id, [])
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
