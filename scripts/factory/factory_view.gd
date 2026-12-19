class_name FactoryView
extends Node3D
## Draws machines (one node each) and belt items (one MultiMesh per item type).

## Machines get a collider so the build ray can aim at them. Solid ones sit on layer 1 so the
## player bumps into them; ribbons sit only on layer 2, which the ray sees but the player doesn't.
const COLLIDER_HEIGHT := {"gatherer": 1.85, "cauldron": 1.1, "chest": 1.25, "ribbon": 0.45}
const WALK_THROUGH := ["ribbon"]
## Machines that float a live "input → output" label above them.
const LABEL_HEIGHT := {"gatherer": 2.4, "cauldron": 1.6}
const IDLE_BREW := Color("8dffcf")

var _machine_nodes: Dictionary = {}  # Vector2i -> Node3D
var _labels: Dictionary = {}         # Vector2i -> Label3D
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


## Models come from tools/blender/make_machines.py. Imported materials are swapped for the
## shared toon ones so machines match the rest of the world.
static func build_machine_mesh(type: String) -> Node3D:
	var root: Node3D = load("res://assets/machines/%s.glb" % type).instantiate()
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if src:
				mi.set_surface_override_material(i, Palette.toon(src.albedo_color, 1.0, src.emission_enabled))
	return root


## One line about what a machine is doing right now: input → output and progress.
static func status_line(cell: Vector2i) -> String:
	var m: Dictionary = Factory.machines[cell]
	match m.type:
		"gatherer":
			var id: String = Factory.source_nodes.get(cell, "")
			var item_name: String = Factory.ITEMS[id].name if id != "" else "?"
			if m.output != "":
				return "%s ready, needs a ribbon out" % item_name
			return "Gathering %s  %d%%" % [item_name, int(m.timer / Factory.MACHINES.gatherer.interval * 100.0)]
		"cauldron":
			if m.input != "":
				return "%s → %s  %d%%" % [Factory.ITEMS[m.input].name, Factory.ITEMS[Factory.RECIPES.cauldron[m.input]].name,
					int(m.timer / Factory.MACHINES.cauldron.time * 100.0)]
			if m.output != "":
				return "%s ready, needs a ribbon out" % Factory.ITEMS[m.output].name
			return "Waiting for input"
		"ribbon":
			return "Carrying %s" % Factory.ITEMS[m.item].name if m.item != "" else "Empty"
		"chest":
			return "Sends everything to your stash"
	return ""


## What a machine takes and makes, for the aim readout.
static func recipe_line(cell: Vector2i) -> String:
	var m: Dictionary = Factory.machines[cell]
	match m.type:
		"gatherer":
			var id: String = Factory.source_nodes.get(cell, "")
			return "Makes: %s every %ds" % [Factory.ITEMS[id].name if id != "" else "?", int(Factory.MACHINES.gatherer.interval)]
		"cauldron":
			var parts := []
			for input in Factory.RECIPES.cauldron:
				parts.append("%s → %s" % [Factory.ITEMS[input].name, Factory.ITEMS[Factory.RECIPES.cauldron[input]].name])
			return "Recipes: " + "  ·  ".join(parts)
		"ribbon":
			return "Moves one item at a time the way it faces"
		"chest":
			return "Takes: anything"
	return ""


static func dir_to_yaw(dir: int) -> float:
	return -dir * PI / 2.0


func _on_added(cell: Vector2i) -> void:
	var m: Dictionary = Factory.machines[cell]
	var node := build_machine_mesh(m.type)
	node.position = Factory.cell_to_world(cell)
	node.rotation.y = dir_to_yaw(m.dir)
	if COLLIDER_HEIGHT.has(m.type):
		var body := StaticBody3D.new()
		body.set_meta("cell", cell)
		if m.type in WALK_THROUGH:
			body.collision_layer = 2
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(Factory.CELL * 0.85, COLLIDER_HEIGHT[m.type], Factory.CELL * 0.85)
		shape.shape = box
		shape.position.y = COLLIDER_HEIGHT[m.type] * 0.5
		body.add_child(shape)
		node.add_child(body)
	if LABEL_HEIGHT.has(m.type):
		var label := Label3D.new()
		label.position.y = LABEL_HEIGHT[m.type]
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.pixel_size = 0.004
		label.font_size = 40
		label.outline_size = 12
		label.modulate = Color("5a3d5c")
		label.outline_modulate = Color.WHITE
		label.visibility_range_end = 16.0
		node.add_child(label)
		_labels[cell] = label
	add_child(node)
	_machine_nodes[cell] = node


func _on_removed(cell: Vector2i) -> void:
	_labels.erase(cell)
	if _machine_nodes.has(cell):
		_machine_nodes[cell].queue_free()
		_machine_nodes.erase(cell)


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for cell in _labels:
		_labels[cell].text = status_line(cell)
		var m: Dictionary = Factory.machines[cell]
		var node: Node3D = _machine_nodes[cell]
		match m.type:
			"gatherer":
				if m.output == "":
					node.get_node("Sprout").rotate_y(delta * 2.0)
			"cauldron":
				var held: String = m.input if m.input != "" else m.output
				var brew_color: Color = Factory.ITEMS[held].color if held != "" else IDLE_BREW
				var brew_mat := Palette.toon(brew_color, 1.0, true)
				(node.get_node("Brew") as MeshInstance3D).material_override = brew_mat
				for mi in node.get_node("Bubbles").get_children():
					(mi as MeshInstance3D).material_override = brew_mat
				node.get_node("Bubbles").position.y = 0.04 * sin(t * 5.0) if m.input != "" else 0.0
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
